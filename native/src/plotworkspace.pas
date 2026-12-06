unit PlotWorkspace;
{$mode objfpc}{$H+}
interface
uses Classes,SysUtils,CalcCore,CalcProgram,Contnrs;
type
 TPlotVariable=class
  Name,Description,Units,Signature:string; IsFunction:Boolean; Scale:Double; Value:TQuantity;
 end;
 IPlotContext=interface
  function GetEngine:TCalcEngine;
  procedure BindFunctions(Target:TCalcEngine);
  property Engine:TCalcEngine read GetEngine;
 end;
 TPlotContext=class(TInterfacedObject,IPlotContext)
 private E:TCalcEngine; P:TCalcProgram;
  function GetEngine:TCalcEngine;
 public constructor Create(const Source,Prefix,FileName:string; Cancel:TThread);
  procedure BindFunctions(Target:TCalcEngine);
  destructor Destroy; override;
 end;
 TPlotEditorJob=class(TThread)
 public
  Source,Prefix,FileName,Script,Definitions,ErrorText,PNGPath,SVGText,Work,ContextKey:string;
  Context:IPlotContext; Variables:TObjectList;
  constructor Create;
  destructor Destroy; override;
  procedure Execute; override;
 end;
implementation
uses StrUtils,CalcDoc,CalcSyntax,CalcMetadata,CalcPlot,PreviewCompiler,PDFPreview,AppPaths,FileUtil,Math;
procedure EvaluatePrefix(const Source,FileName:string; E:TCalcEngine; P:TCalcProgram; Stack:TStrings; Cancel:TThread);
var Lines,Code,Answer:TStringList; I,J,K,LineOffset:Integer; S,T,Body,Header,Path:string; M:TDocumentMetadata; InBlock,Hidden:Boolean;
 procedure IncludeFile(const Directive:string);
 var N:string; L:TStringList;
 begin
 N:=Trim(Copy(Directive,9,MaxInt)); N:=StringArgument(N);
 if (ExtractFileName(N)<>N) or (LowerCase(ExtractFileExt(N))<>'.calc') then raise Exception.Create('include accepts a .calc filename in the same folder');
 Path:=ExpandFileName(ExtractFilePath(FileName)+N); if Stack.IndexOf(Path)>=0 then raise Exception.Create('Circular include: '+N); if Stack.Count>=16 then raise Exception.Create('Include depth limit exceeded');
 L:=TStringList.Create; try L.LoadFromFile(Path); EvaluatePrefix(L.Text,Path,E,P,Stack,Cancel) finally L.Free end;
 end;
 procedure Calculate(const Expr:string);
 begin if StartsStr('include ',Trim(Expr)) then IncludeFile(Trim(Expr)) else E.Statement(Expr) end;
 procedure RunCode;
 begin if Code.Count=0 then Exit; Answer:=P.Execute(Code); Answer.Free; Code.Clear end;
 begin
 Stack.Add(ExpandFileName(FileName)); Lines:=TStringList.Create; Code:=TStringList.Create; InBlock:=False;
 try
 ReadMetadata(Source,M,Body,Header); LineOffset:=0; for J:=1 to Length(Source)-Length(Body) do if Source[J]=#10 then Inc(LineOffset); Lines.Text:=Body; P.RegisterDocumentFunctions(Body);
 for I:=0 to Lines.Count-1 do begin
 if (Cancel<>nil) and Cancel.CheckTerminated then raise EAbort.Create('Plot evaluation cancelled');
 S:=Trim(Lines[I]);
 try
 if IsCalculationBlockStart(S,Hidden) then begin InBlock:=True; Continue end;
 if InBlock then begin if S='<<' then begin RunCode; InBlock:=False end else Code.Add(Lines[I]); Continue end;
 if StartsStr('%',S) then Continue;
 J:=Pos('>>',S);
 while J>0 do begin K:=PosEx('<<',S,J+2); if K=0 then raise Exception.Create('Unclosed inline calculation'); T:=Trim(Copy(S,J+2,K-J-2)); Calculate(T); Delete(S,1,K+1); J:=Pos('>>',S) end;
 except on Ex:EAbort do raise; on Ex:Exception do raise Exception.CreateFmt('%s:%d: %s',[ExtractFileName(FileName),I+LineOffset+1,Ex.Message]) end;
 end;
 // A plot within a block sees the complete statements preceding its first command.
 if InBlock then RunCode;
 finally Stack.Delete(Stack.Count-1); Code.Free; Lines.Free end;
end;
constructor TPlotContext.Create(const Source,Prefix,FileName:string; Cancel:TThread);
var Stack:TStringList;
begin inherited Create; E:=TCalcEngine.Create; P:=TCalcProgram.Create(E); P.SetCancellation(Cancel); P.RegisterDocumentFunctions(Source); Stack:=TStringList.Create;
 try EvaluatePrefix(Prefix,FileName,E,P,Stack,Cancel) finally P.SetCancellation(nil); Stack.Free end;
end;
destructor TPlotContext.Destroy;
begin P.Free; E.Free; inherited end;
function TPlotContext.GetEngine:TCalcEngine;
begin Result:=E end;
procedure TPlotContext.BindFunctions(Target:TCalcEngine);
var Names:TStringList; I:Integer; N:string;
begin
 // The context owns these functions for the entire job. Borrow their references
 // rather than reevaluating definitions and changing captured anonymous values.
 Names:=TStringList.Create;
 try
 P.ListFunctions(Names);
 for I:=0 to Names.Count-1 do begin
 N:=Copy(Names[I],1,Pos('(',Names[I])-1);
 if not Target.HasVariable(N) then Target.Define(N,E.Eval(N));
 end;
 finally Names.Free end;
end;
constructor TPlotEditorJob.Create;
begin inherited Create(True); FreeOnTerminate:=True; Variables:=TObjectList.Create(True) end;
destructor TPlotEditorJob.Destroy;
begin Variables.Free; Context:=nil; if Work<>'' then DeleteDirectory(Work,False); inherited end;
procedure TPlotEditorJob.Execute;
var E:TCalcEngine; P:TCalcProgram; Names,L,O:TStringList; V:TPlotVariable; I:Integer; Compiler:TPreviewCompiler; PDF:TPDFPreview; G:TGUID; Typst,Doc:string;
begin
 E:=nil; P:=nil; Names:=nil; L:=nil; O:=nil; Compiler:=nil; PDF:=nil;
 try
 try
 if Context=nil then Context:=TPlotContext.Create(Source,Prefix,FileName,Self);
 E:=TCalcEngine.Create; E.CopyContextFrom(Context.Engine); P:=TCalcProgram.Create(E); P.SetCancellation(Self); P.RegisterDocumentFunctions(Source); Context.BindFunctions(E);
 L:=TStringList.Create; L.Text:=Definitions; O:=P.Execute(L); FreeAndNil(O);
 Names:=TStringList.Create; E.ListVariables(Names);
 for I:=0 to Names.Count-1 do begin
 V:=TPlotVariable.Create; V.Name:=Names[I]; V.Value:=E.Eval(V.Name); V.Description:=E.VariableDescription(V.Name); V.IsFunction:=V.Value.FunctionRef<>nil; if V.IsFunction then begin V.Signature:=V.Name+'('+TProgramFunction(V.Value.FunctionRef).Args.CommaText+')'; V.Value.FunctionRef:=nil end; V.Scale:=E.PreferredScale(V.Name); V.Units:=E.VariableUnit(V.Name); Variables.Add(V);
 end;
 Names.Clear; P.ListFunctions(Names);
 for I:=0 to Names.Count-1 do begin
 if E.HasVariable(Copy(Names[I],1,Pos('(',Names[I])-1)) then Continue;
 V:=TPlotVariable.Create; V.Signature:=Names[I]; V.Name:=Copy(V.Signature,1,Pos('(',V.Signature)-1); V.Value:=Scalar(0); V.IsFunction:=True; Variables.Add(V);
 end;
 L.Text:=Script; O:=P.Execute(L);
 for I:=0 to O.Count-1 do if StartsStr(PlotOutputPrefix,O[I]) then SVGText:=Copy(O[I],Length(PlotOutputPrefix)+1,MaxInt);
 if SVGText='' then raise Exception.Create('The plot did not produce a graph');
 if CheckTerminated then Exit;
 CreateGUID(G); Work:=IncludeTrailingPathDelimiter(GetTempDir)+'tramemath-plot-'+GUIDToString(G)+'/'; ForceDirectories(Work);
 Typst:=ExtractFilePath(ExpandFileName(ParamStr(0)))+'typst'; Compiler:=TPreviewCompiler.Create;
 Doc:='#set page(width: 180mm, height: auto, margin: 0pt)'+#10+'#image(bytes('+Quote(SVGText)+'), format: "svg", width: 100%)';
 Compiler.Compile(Typst,Doc,Work+'preview.calc',Work,Self); if CheckTerminated then Exit;
 PDF:=TPDFPreview.Create(Work+'document.pdf'); PNGPath:=Work+'preview.png'; PDF.RenderPage(1,96,PNGPath);
 except on Ex:Exception do ErrorText:=Ex.Message end;
 finally PDF.Free; Compiler.Free; O.Free; L.Free; Names.Free; P.Free; E.Free end;
end;
end.
