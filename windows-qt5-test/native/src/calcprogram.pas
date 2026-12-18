unit CalcProgram;
{$mode objfpc}{$H+}
interface
uses Classes, SysUtils, StrUtils, Math, Contnrs,CalcCore, CalcPlot;
const TextOutputPrefix=#1+'text:';
      ParallelOutputPrefix=#1+'parallel:';
      MaxExecutionSteps=1000000;
      MaxFunctionDefinitions=4096;
type
 TProgramFunction=class
   Args:TStringList; Body:TStringList; OutputName:string; Captured:TCalcEngine;
   constructor Create; destructor Destroy; override;
 end;
 TExecutionBudget=class Steps,Depth:Integer; Cancel:TThread end;
 TCalcProgram=class
 private
   Engine:TCalcEngine; Functions,LibrarySources:TStringList; Budget:TExecutionBudget;
   FunctionOwners:TObjectList;
   Plot:TCalcPlot; PlotIndex:Integer; ActiveOutput:TStrings;
   PendingText:string;
   OwnContext,LibraryRegistration,SuppressResults:Boolean; Flow:Integer; LoopDepth:Integer;
   function AnonymousFunction(const Params,Body:string):TQuantity;
   function ReferenceFunction(const Name:string):TQuantity;
   procedure KeepFunction(const Name:string; F:TProgramFunction);
   procedure EnsureLibraryFunction(const Name:string);
   procedure Step;
   procedure FlushText(Output:TStrings);
   function CallFunction(const Name:string; const Args:TQuantities):TQuantity;
   function Truth(const S:string):Boolean;
   procedure Run(Lines:TStrings; First,Last:Integer; Output:TStrings);
 public
   OutputHints:TStringList;
   procedure SetCancellation(Cancel:TThread);
   procedure ListFunctions(List:TStrings);
   constructor Create(AEngine:TCalcEngine; LoadLibrary:Boolean=True);
   destructor Destroy; override;
   procedure SetLibraryDeclarations(Declarations:TStrings);
   procedure RegisterDeclarations(Lines:TStrings);
   procedure RegisterDocumentFunctions(const Source:string; const FileName:string=''; Offset:Integer=0);
   function Execute(Lines:TStrings):TStringList;
 end;
function BlockErrorLine(const Diagnostic:string; Count:Integer):Integer;
implementation
uses FunctionLibrary,ProgramLines,CalcConsole,CalcSyntax;
procedure TCalcProgram.SetCancellation(Cancel:TThread);
begin Budget.Cancel:=Cancel end;
procedure TCalcProgram.ListFunctions(List:TStrings);
var I:Integer; F:TProgramFunction;
begin for I:=0 to Functions.Count-1 do begin F:=TProgramFunction(Functions.Objects[I]); List.Add(Functions[I]+'('+F.Args.CommaText+')') end end;
constructor TProgramFunction.Create;
begin Args:=TStringList.Create; Args.CaseSensitive:=True; Body:=TStringList.Create end;
destructor TProgramFunction.Destroy;
begin Captured.Free; Args.Free; Body.Free; inherited end;
constructor TCalcProgram.Create(AEngine:TCalcEngine; LoadLibrary:Boolean);
begin OutputHints:=TStringList.Create; Plot:=TCalcPlot.Create; PlotIndex:=-1; Engine:=AEngine; Functions:=TStringList.Create; Functions.CaseSensitive:=True; FunctionOwners:=TObjectList.Create(True);
 if LoadLibrary then LibrarySources:=LibraryDeclarations else LibrarySources:=TStringList.Create;
 Budget:=TExecutionBudget.Create; OwnContext:=True; Engine.OnFunction:=@CallFunction; Engine.OnFunctionReference:=@ReferenceFunction; Engine.OnAnonymous:=@AnonymousFunction end;
destructor TCalcProgram.Destroy;
begin
 OutputHints.Free; Plot.Free; Engine.OnFunction:=nil; Engine.OnFunctionReference:=nil; Engine.OnAnonymous:=nil; Functions.Free;
 if OwnContext then begin FunctionOwners.Free; Budget.Free; LibrarySources.Free end;
 inherited end;
function Clean(const S:string):string;
begin Result:=Trim(S); if (Result<>'') and (Result[Length(Result)]=';') then Result:=Trim(Copy(Result,1,Length(Result)-1)) end;
function WordOf(const S:string):string;
var I:Integer;
begin I:=1; while (I<=Length(S)) and (S[I] in ['a'..'z','A'..'Z','_']) do Inc(I); Result:=Copy(S,1,I-1) end;
procedure TCalcProgram.EnsureLibraryFunction(const Name:string);
var I:Integer; Lines,Prepared,Ignored:TStringList; WasRegistering:Boolean;
begin
 if Functions.IndexOf(Name)>=0 then Exit;
 I:=LibrarySources.IndexOfName(Name); if I<0 then Exit;
 Lines:=TStringList.Create; Ignored:=TStringList.Create; Prepared:=nil;
 WasRegistering:=LibraryRegistration; LibraryRegistration:=True;
 try Lines.Text:=LibrarySources.ValueFromIndex[I]; Prepared:=PrepareProgramLines(Lines); Run(Prepared,0,Prepared.Count-1,Ignored)
 finally LibraryRegistration:=WasRegistering; Prepared.Free; Ignored.Free; Lines.Free end;
end;
procedure TCalcProgram.Step;
begin if (Budget.Cancel<>nil) and Budget.Cancel.CheckTerminated then raise EAbort.Create('Plot evaluation cancelled'); Inc(Budget.Steps); if Budget.Steps>MaxExecutionSteps then raise Exception.Create('Execution limit of '+IntToStr(MaxExecutionSteps)+' steps exceeded') end;
procedure TCalcProgram.KeepFunction(const Name:string; F:TProgramFunction);
var I:Integer;
begin
 if FunctionOwners.Count>=MaxFunctionDefinitions then raise Exception.Create('Function definition limit of '+IntToStr(MaxFunctionDefinitions)+' exceeded.');
 FunctionOwners.Add(F); I:=Functions.IndexOf(Name); if I<0 then Functions.AddObject(Name,F) else Functions.Objects[I]:=F;
end;
function TCalcProgram.AnonymousFunction(const Params,Body:string):TQuantity;
var F:TProgramFunction; I:Integer; Q:TQuantity; Name:string; Validator:TCalcEngine;
begin
 if Trim(Body)='' then raise Exception.Create('Missing anonymous function expression');
 F:=TProgramFunction.Create;
 try
  F.Args.StrictDelimiter:=True; F.Args.Delimiter:=','; F.Args.DelimitedText:=Params;
  F.OutputName:='__anonymous_result'; F.Captured:=TCalcEngine.Create; F.Captured.CopyContextFrom(Engine);
  for I:=0 to Functions.Count-1 do if not F.Captured.HasVariable(Functions[I]) then begin Q:=Scalar(0); Q.FunctionRef:=Functions.Objects[I]; Q.FunctionName:=Functions[I]; F.Captured.Define(Functions[I],Q) end;
  Validator:=TCalcEngine.Create;
  try Validator.AllowUnitVariables:=True; for I:=0 to F.Args.Count-1 do begin F.Args[I]:=Trim(F.Args[I]); Validator.Define(F.Args[I],Scalar(0)); if F.Args.IndexOf(F.Args[I])<>I then raise Exception.Create('Duplicate parameter') end finally Validator.Free end;
  F.Body.Add(F.OutputName+' = '+Body); Name:='__inline_anon_'+IntToStr(FunctionOwners.Count); KeepFunction(Name,F);
 except F.Free; raise end;
 Result:=Scalar(0); Result.FunctionRef:=F; Result.FunctionName:=Name
end;
function TCalcProgram.ReferenceFunction(const Name:string):TQuantity;
var I:Integer;
begin
 Result:=Scalar(0); Result.FunctionRef:=Engine.FunctionObject(Name);
 if Engine.HasVariable(Name) then begin if Result.FunctionRef<>nil then Result.FunctionName:=Name; Exit end;
 if Result.FunctionRef=nil then begin EnsureLibraryFunction(Name); I:=Functions.IndexOf(Name); if I>=0 then Result.FunctionRef:=Functions.Objects[I] end;
 if Result.FunctionRef<>nil then Result.FunctionName:=Name;
end;
procedure TCalcProgram.FlushText(Output:TStrings);
begin
 if SuppressResults then begin PendingText:=''; Exit end;
 if PendingText='' then Exit;
 if Output.Count>=2000 then raise Exception.Create('Output limit of 2000 results exceeded');
 Output.Add(TextOutputPrefix+PendingText); PendingText:='';
 if Output=ActiveOutput then while OutputHints.Count<Output.Count do OutputHints.Add('');
end;
function TCalcProgram.Truth(const S:string):Boolean;
var Q:TQuantity;
begin Q:=Engine.Eval(S); RequireScalar(Q); RequireReal(Q); if not Compatible(Q,Scalar(0)) then raise Exception.Create('Condition must be dimensionless'); Result:=Q.V<>0 end;
function TCalcProgram.CallFunction(const Name:string; const Args:TQuantities):TQuantity;
var J:Integer; F:TProgramFunction; E:TCalcEngine; Child:TCalcProgram; Ignored:TStringList; Reference:TQuantity;
begin
 Reference:=ReferenceFunction(Name); if Reference.FunctionRef=nil then raise Exception.Create('Unknown function: '+Name);
 F:=TProgramFunction(Reference.FunctionRef);
 if Length(Args)<>F.Args.Count then raise Exception.CreateFmt('%s requires %d argument(s)',[Name,F.Args.Count]);
 if Budget.Depth>=32 then raise Exception.Create('Function call limit of 32 exceeded');
 Inc(Budget.Depth); E:=TCalcEngine.Create; Child:=TCalcProgram.Create(E,False); Ignored:=TStringList.Create;
 try
 Child.Functions.Assign(Functions); Child.Budget.Free; Child.LibrarySources.Free; Child.FunctionOwners.Free;
 Child.LibrarySources:=LibrarySources; Child.OwnContext:=False; Child.FunctionOwners:=FunctionOwners; Child.Budget:=Budget; Child.SuppressResults:=True;
 if F.Captured<>nil then E.CopyContextFrom(F.Captured); E.OnConversion:=Engine.OnConversion; E.DecimalPlaces:=Engine.DecimalPlaces; E.SMathZeroCompatibility:=Engine.SMathZeroCompatibility;
 E.AllowUnitVariables:=True;
 for J:=0 to High(Args) do E.Define(F.Args[J],Args[J]);
 Child.Run(F.Body,0,F.Body.Count-1,Ignored);
 Result:=E.Eval(F.OutputName);
 finally Ignored.Free; Child.Free; E.Free; Dec(Budget.Depth) end;
end;
function DecodeDisplayText(const S:string; out Text:string):Boolean;
var I:Integer; QuoteChar:Char;
begin
 Result:=False; Text:=''; if (S='') or not (S[1] in ['"','''']) then Exit;
 Result:=True; QuoteChar:=S[1]; I:=2;
 while I<=Length(S) do begin
 if S[I]=QuoteChar then begin
 if (I<Length(S)) and (S[I+1]=QuoteChar) then begin Text+=QuoteChar; Inc(I,2); Continue end;
 if I<>Length(S) then raise Exception.Create('disp text must be a single quoted literal');
 Exit;
 end;
 Text+=S[I]; Inc(I);
 end;
 raise Exception.Create('Unclosed text literal in disp');
end;
procedure TCalcProgram.Run(Lines:TStrings; First,Last:Integer; Output:TStrings);
var I,J,K,Depth,EndLine,BranchStart,EqualPos,OpenPos,ClosePos,Part:Integer;
 S,W,Condition,Name,Header,Answer,DisplayValue,DisplayText:string; Branches:TStringList; F:TProgramFunction;
 Validator:TCalcEngine; PlotArgs,Meta,Multiple:TStringList; PlotSource,ExpressionText,Declaration:string; OptionsStart:Integer; Sample:TQuantity;
 Bounds:array[0..2] of TQuantity; Q,Initial,StepValue,FinalValue:TQuantity; Current,StopValue,Stride,Tolerance:Double; Iteration:Int64; Taken,Silent,JoinNext:Boolean;
 procedure Emit(const Text:string);
 var Hint:string;
 begin
 if SuppressResults then Exit;
 FlushText(Output);
 if Output.Count>=2000 then raise Exception.Create('Output limit of 2000 results exceeded');
 if JoinNext then Output.Add(ParallelOutputPrefix+Text) else Output.Add(Text);
 if Output=ActiveOutput then begin
 Hint:=S; if W='disp' then Hint:=DisplayValue;
 if Pos('%',Hint)>0 then Hint:=Trim(Copy(Hint,1,Pos('%',Hint)-1));
 while OutputHints.Count<Output.Count do OutputHints.Add('');
 OutputHints[Output.Count-1]:=Hint;
 end;
 end;
 procedure RunLoopBody;
 begin Inc(LoopDepth); try Run(Lines,I+1,EndLine-1,Output) finally Dec(LoopDepth) end end;
begin
 I:=First;
 while I<=Last do begin
 try
 Step; S:=Trim(Lines[I]); if (S='') or StartsStr('%',S) then begin Inc(I); Continue end;
 JoinNext:=EndsStr('|',S) and not EndsStr('||',S);
 if JoinNext then S:=Trim(Copy(S,1,Length(S)-1));
 Silent:=EndsStr(';',S); S:=Clean(S); W:=WordOf(S);
 if JoinNext and (Silent or AnsiMatchStr(W,['if','elseif','else','for','while','function','end','endif','endfor','endwhile','endfunction','switch','case','otherwise','endswitch','try','catch','end_try_catch','assert','break','continue','return','printf','fprintf','polyout','figure','plot','fill','line','grid','hold','title','xlabel','ylabel'])) then
 raise Exception.Create('A trailing | requires a visible calculation or disp result.');
 if Pos('=@(',StringReplace(S,' ','',[rfReplaceAll]))>0 then begin
 EqualPos:=Pos('=',S); Name:=Trim(Copy(S,1,EqualPos-1)); Header:=Trim(Copy(S,EqualPos+1,MaxInt));
 if Copy(Header,1,2)<>'@(' then raise Exception.Create('Use name = @(arguments) expression');
 ClosePos:=Pos(')',Header); if ClosePos<3 then raise Exception.Create('Anonymous function requires parameters');
 F:=TProgramFunction.Create;
 try
 F.Args.StrictDelimiter:=True; F.Args.Delimiter:=','; F.Args.DelimitedText:=Copy(Header,3,ClosePos-3);
 F.OutputName:='__anonymous_result'; F.Captured:=TCalcEngine.Create; F.Captured.CopyContextFrom(Engine);
 for K:=0 to Functions.Count-1 do if not F.Captured.HasVariable(Functions[K]) then begin Q:=Scalar(0); Q.FunctionRef:=Functions.Objects[K]; Q.FunctionName:=Functions[K]; F.Captured.Define(Functions[K],Q) end;
 Validator:=TCalcEngine.Create;
 try Validator.AllowUnitVariables:=Engine.AllowUnitVariables; Validator.Define(Name,Scalar(0)); Validator.AllowUnitVariables:=True; for K:=0 to F.Args.Count-1 do begin F.Args[K]:=Trim(F.Args[K]); Validator.Define(F.Args[K],Scalar(0)); if F.Args.IndexOf(F.Args[K])<>K then raise Exception.Create('Duplicate parameter') end finally Validator.Free end;
 ExpressionText:=Trim(Copy(Header,ClosePos+1,MaxInt)); if ExpressionText='' then raise Exception.Create('Missing function expression');
 F.Body.Add(F.OutputName+' = '+ExpressionText);
 Engine.Undefine(Name);
 KeepFunction(Name,F);
 except F.Free; raise end;
 Meta:=TStringList.Create;
 try
 Meta.StrictDelimiter:=True; Meta.Delimiter:='%'; Meta.QuoteChar:=#0; Meta.DelimitedText:=ExpressionText;
 if Meta.Count>3 then raise Exception.Create('Use expression % unit % description');
 Answer:=Name+'('+F.Args.CommaText+') = '+Trim(Meta[0]); Header:='';
 if Meta.Count=2 then Header:=Trim(Meta[1]);
 if Meta.Count=3 then begin Header:=Trim(Meta[2]); if Trim(Meta[1])<>'' then Header+=' ['+Trim(Meta[1])+']' end;
 if Header<>'' then Answer+=' — '+Trim(Header);
 if not Silent then Emit(Answer);
 finally Meta.Free end;
 Inc(I); Continue;
 end;
 if (W='printf') or (W='fprintf') then begin
 DisplayText:=ConsoleFormat(S,Engine);
 if Length(PendingText)+Length(DisplayText)>65536 then raise Exception.Create('Formatted output exceeds 65536 characters.');
 PendingText+=DisplayText; Inc(I); Continue;
 end;
 if W='polyout' then begin
 OpenPos:=Pos('(',S); if (OpenPos=0) or not EndsStr(')',S) then raise Exception.Create('Use polyout(coefficients, "x").');
 PlotArgs:=SplitArguments(Copy(S,OpenPos+1,Length(S)-OpenPos-1));
 try
 if not (PlotArgs.Count in [1,2]) then raise Exception.Create('polyout requires coefficients and an optional variable name.');
 Name:='x'; if PlotArgs.Count=2 then Name:=StringArgument(PlotArgs[1]); Sample:=Engine.Eval(PlotArgs[0]);
 Emit('y = '+PolynomialFormula(Sample,Name,Engine.DecimalPlaces));
 finally PlotArgs.Free end;
 Inc(I); Continue;
 end;
 PlotSource:=S;
 if Plot.Command(PlotSource,Engine) then begin
 FlushText(Output);
 if Plot.NewFigure and not Plot.HasCurves then PlotIndex:=-1;
 if Plot.HasCurves then begin
 if Plot.NewFigure or (PlotIndex<0) then begin Emit(PlotOutputPrefix+Plot.SVG); PlotIndex:=Output.Count-1 end else Output[PlotIndex]:=PlotOutputPrefix+Plot.SVG;
 end;
 Inc(I); Continue;
 end;

 if AnsiMatchStr(W,['if','for','while','function','switch','try']) then begin
 Depth:=0; EndLine:=-1;
 for J:=I+1 to Last do begin
 Header:=WordOf(Clean(Lines[J]));
 if AnsiMatchStr(Header,['if','for','while','function','switch','try']) then Inc(Depth)
 else if AnsiMatchStr(Header,['end','endif','endfor','endwhile','endfunction','endswitch','end_try_catch']) then begin
 if Depth=0 then begin EndLine:=J; Break end; Dec(Depth) end;
 end;
 if EndLine<0 then raise Exception.Create('Block '+W+' is missing end');
 if W='function' then begin
 Header:=Trim(Copy(S,9,MaxInt)); EqualPos:=Pos('=',Header); OpenPos:=Pos('(',Header); ClosePos:=Pos(')',Header);
 if (EqualPos<2) or (OpenPos<=EqualPos+1) or (ClosePos<=OpenPos) or (ClosePos<>Length(Header)) then raise Exception.Create('Use function output = name(arg1, arg2)');
 Name:=Trim(Copy(Header,EqualPos+1,OpenPos-EqualPos-1));
 if (Budget.Depth>0) and not LibraryRegistration then raise Exception.Create('Nested functions are not supported');
 F:=TProgramFunction.Create;
 try
 F.OutputName:=Trim(Copy(Header,1,EqualPos-1));
 F.Args.StrictDelimiter:=True; F.Args.Delimiter:=','; F.Args.DelimitedText:=Copy(Header,OpenPos+1,ClosePos-OpenPos-1);
 for K:=0 to F.Args.Count-1 do F.Args[K]:=Trim(F.Args[K]);
 for K:=I+1 to EndLine-1 do F.Body.Add(Lines[K]);
 { Validate names using the same rules as variables. }
 Validator:=TCalcEngine.Create;
 try
 Validator.AllowUnitVariables:=Engine.AllowUnitVariables; Validator.Define(Name,Scalar(0)); Validator.AllowUnitVariables:=True; Validator.Define(F.OutputName,Scalar(0));
 for K:=0 to F.Args.Count-1 do begin
 Validator.Define(F.Args[K],Scalar(0));
 if F.Args.IndexOf(F.Args[K])<>K then raise Exception.Create('Duplicate parameter');
 end;
 finally Validator.Free end;
 KeepFunction(Name,F);
 except F.Free; raise end;
 end else if W='if' then begin
 Branches:=TStringList.Create;
 try
 BranchStart:=I+1; Condition:=Trim(Copy(S,3,MaxInt)); Depth:=0; Taken:=False;
 for J:=I+1 to EndLine do begin
 Header:=Clean(Lines[J]); Name:=WordOf(Header);
 if (Depth=0) and ((Name='elseif') or (Name='else') or (J=EndLine)) then begin
 if not Taken then if (Condition='') or Truth(Condition) then begin
 Taken:=True; Run(Lines,BranchStart,J-1,Output); if Flow<>0 then Break end;
 BranchStart:=J+1;
 if Name='elseif' then Condition:=Trim(Copy(Header,7,MaxInt)) else Condition:='';
 end;
 if AnsiMatchStr(Name,['if','for','while','function','switch','try']) then Inc(Depth)
 else if AnsiMatchStr(Name,['end','endif','endfor','endwhile','endfunction','endswitch','end_try_catch']) then Dec(Depth);
 end;
 finally Branches.Free end;
 end else if W='switch' then begin
  Initial:=Engine.Eval(Trim(Copy(S,7,MaxInt))); RequireScalar(Initial); RequireReal(Initial);
  BranchStart:=-1; Depth:=0; Taken:=False; Condition:='';
  for J:=I+1 to EndLine do begin
   Header:=Clean(Lines[J]); Name:=WordOf(Header);
   if (Depth=0) and ((Name='case') or (Name='otherwise') or (J=EndLine)) then begin
    if (BranchStart>=0) and not Taken then begin
     if Condition='' then Taken:=True else begin
      Q:=Engine.Eval(Condition); RequireScalar(Q); RequireReal(Q); AlignZeroDimensions(Q,Initial);
      Taken:=Compatible(Q,Initial) and (Q.V=Initial.V)
     end;
     if Taken then begin Run(Lines,BranchStart,J-1,Output); Break end
    end;
    BranchStart:=J+1; if Name='case' then Condition:=Trim(Copy(Header,5,MaxInt)) else Condition:='';
   end;
   if AnsiMatchStr(Name,['if','for','while','function','switch','try']) then Inc(Depth)
   else if AnsiMatchStr(Name,['end','endif','endfor','endwhile','endfunction','endswitch','end_try_catch']) then Dec(Depth);
  end;
 end else if W='try' then begin
  Depth:=0; BranchStart:=-1;
  for J:=I+1 to EndLine-1 do begin
   Header:=Clean(Lines[J]); Name:=WordOf(Header);
   if (Depth=0) and (Name='catch') then begin
    if Header<>'catch' then raise Exception.Create('Only catch without an exception variable is supported');
    BranchStart:=J; Break
   end;
   if AnsiMatchStr(Name,['if','for','while','function','switch','try']) then Inc(Depth)
   else if AnsiMatchStr(Name,['end','endif','endfor','endwhile','endfunction','endswitch','end_try_catch']) then Dec(Depth)
  end;
  if BranchStart<0 then raise Exception.Create('try requires catch');
  try Run(Lines,I+1,BranchStart-1,Output)
  except
   on E:EAbort do raise;
   on E:Exception do begin
    if (Budget.Steps>=MaxExecutionSteps) or (Budget.Depth>=32) then raise;
    Run(Lines,BranchStart+1,EndLine-1,Output)
   end
  end;
 end else if W='while' then begin
 Condition:=Trim(Copy(S,6,MaxInt));
 while Truth(Condition) do begin Step; RunLoopBody; if Flow=3 then Exit; if Flow=1 then begin Flow:=0; Break end; Flow:=0 end;
 end else begin
 Header:=Trim(Copy(S,4,MaxInt)); EqualPos:=Pos('=',Header);
 if EqualPos<2 then raise Exception.Create('Use for index = start:step:stop');
 Name:=Trim(Copy(Header,1,EqualPos-1)); Header:=Trim(Copy(Header,EqualPos+1,MaxInt));
 Branches:=TStringList.Create;
 try
 Branches.StrictDelimiter:=True; Branches.Delimiter:=':'; Branches.DelimitedText:=Header;
 if not (Branches.Count in [2,3]) then raise Exception.Create('Range requires start:stop or start:step:stop');
 for Part:=0 to Branches.Count-1 do begin Bounds[Part]:=Engine.Eval(Branches[Part]); RequireScalar(Bounds[Part]); RequireReal(Bounds[Part]) end;
 Initial:=Bounds[0]; FinalValue:=Bounds[Branches.Count-1]; AlignZeroDimensions(Initial,FinalValue);
 if not Compatible(Initial,FinalValue) then raise Exception.Create('Range endpoints require compatible dimensions');
 if Branches.Count=3 then begin
 StepValue:=Bounds[1]; AlignZeroDimensions(Initial,StepValue); AlignZeroDimensions(Initial,FinalValue);
 if not Compatible(Initial,StepValue) or not Compatible(Initial,FinalValue) then raise Exception.Create('Range step requires dimensions compatible with its endpoints');
 end else begin
 if not Compatible(Initial,Scalar(0)) then raise Exception.Create('Dimensional ranges require an explicit step: start:step:stop');
 StepValue:=Scalar(1);
 end;
 Current:=Initial.V; Stride:=StepValue.V; StopValue:=FinalValue.V; Iteration:=0;
 Tolerance:=8*2.220446049250313e-16*Max(Abs(Initial.V),Abs(StopValue));
 if Stride=0 then raise Exception.Create('For-loop step cannot be zero');
 while ((Stride>0) and (Current<=StopValue+Tolerance)) or ((Stride<0) and (Current>=StopValue-Tolerance)) do begin
 Step; Q:=Initial; Q.IsLogical:=False; Q.V:=Current; Engine.Define(Name,Q); RunLoopBody;
 if Flow=3 then Exit; if Flow=1 then begin Flow:=0; Break end; Flow:=0; Inc(Iteration); Current:=Initial.V+Iteration*Stride;
 end;
 finally Branches.Free end;
 end;
 I:=EndLine+1; if Flow<>0 then Exit; Continue;
 end;
 case W of
 'assert':begin
  if not StartsStr('(',Trim(Copy(S,7,MaxInt))) or not EndsStr(')',S) then raise Exception.Create('Use assert(condition)');
  Header:=Trim(Copy(S,7,MaxInt)); Header:=Copy(Header,2,Length(Header)-2);
  Q:=Engine.Eval(Header); RequireReal(Q); RequireNumeric(Q);
  if not Compatible(Q,Scalar(0)) then raise Exception.Create('Assertion requires dimensionless condition');
  if Q.IsVector then begin for K:=0 to High(Q.Items) do if Q.Items[K].V=0 then raise Exception.Create('Assertion failed: '+Header) end
  else if Q.V=0 then raise Exception.Create('Assertion failed: '+Header)
 end;
 'break':begin if LoopDepth=0 then raise Exception.Create('break outside a loop'); Flow:=1; Exit end;
 'continue':begin if LoopDepth=0 then raise Exception.Create('continue outside a loop'); Flow:=2; Exit end;
 'return':begin if Budget.Depth=0 then raise Exception.Create('return outside a function'); Flow:=3; Exit end;
 'else','elseif','case','otherwise','catch','end','endif','endfor','endwhile','endfunction','endswitch','end_try_catch':raise Exception.Create('Unexpected block command: '+W);
 else begin
 if (W='disp') and StartsStr('(',Trim(Copy(S,5,MaxInt))) and EndsStr(')',S) then begin
 DisplayValue:=Trim(Copy(S,5,MaxInt)); DisplayValue:=Trim(Copy(DisplayValue,2,Length(DisplayValue)-2));
 if DecodeDisplayText(DisplayValue,DisplayText) then Emit(TextOutputPrefix+DisplayText) else Emit(Engine.Statement(DisplayValue));
 end
 else begin
 ClosePos:=Pos(']',S); EqualPos:=ClosePos+1; while (EqualPos<=Length(S)) and (S[EqualPos] in [' ',#9]) do Inc(EqualPos);
 if (S<>'') and (S[1]='[') and (ClosePos>0) and (EqualPos<=Length(S)) and (S[EqualPos]='=') and (Copy(S,EqualPos,2)<>'==') then begin
 Multiple:=Engine.MultipleStatement(S);
 try if not Silent then for K:=0 to Multiple.Count-1 do Emit(Multiple[K]) finally Multiple.Free end;
 end else begin Answer:=Engine.Statement(S); if not Silent then Emit(Answer) end;
 end;
 end end;
 Inc(I);
 except on E:Exception do begin if E is EAbort then raise; if E is EArrayScalarOperation then raise EArrayScalarOperation.CreateFmt('calculation line %d: %s',[I+1,E.Message]); raise Exception.CreateFmt('calculation line %d: %s',[I+1,E.Message]) end end;
 end;
end;
procedure TCalcProgram.SetLibraryDeclarations(Declarations:TStrings);
begin LibrarySources.Assign(Declarations); LibrarySources.CaseSensitive:=True end;
procedure TCalcProgram.RegisterDeclarations(Lines:TStrings);
var Prepared,Ignored:TStringList; I,J,Depth,Inner:Integer; W:string;
begin
 Prepared:=PrepareProgramLines(Lines); Ignored:=TStringList.Create;
 try
 I:=0; Depth:=0;
 while I<Prepared.Count do begin
 W:=WordOf(Clean(Trim(Prepared[I])));
 if (W='function') and (Depth=0) then begin
 J:=I+1; Inner:=0;
 while J<Prepared.Count do begin
 W:=WordOf(Clean(Trim(Prepared[J])));
 if AnsiMatchStr(W,['if','for','while','function','switch','try']) then Inc(Inner)
 else if AnsiMatchStr(W,['end','endif','endfor','endwhile','endfunction','endswitch','end_try_catch']) then begin if Inner=0 then Break; Dec(Inner) end;
 Inc(J);
 end;
 if J>=Prepared.Count then raise Exception.CreateFmt('calculation line %d: Block function is missing end',[I+1]);
 Run(Prepared,I,J,Ignored); I:=J+1; Continue;
 end;
 if AnsiMatchStr(W,['if','for','while','function','switch','try']) then Inc(Depth)
 else if AnsiMatchStr(W,['end','endif','endfor','endwhile','endfunction','endswitch','end_try_catch']) and (Depth>0) then Dec(Depth);
 Inc(I);
 end;
 finally Ignored.Free; Prepared.Free end;
end;
function BlockErrorLine(const Diagnostic:string; Count:Integer):Integer;
const Prefix='calculation line ';
begin
 Result:=0;
 if not StartsStr(Prefix,Diagnostic) then Exit;
 Result:=StrToIntDef(Copy(Diagnostic,Length(Prefix)+1,Pos(':',Diagnostic)-Length(Prefix)-1),0);
 if (Result<1) or (Result>Count) then Result:=0;
end;

procedure TCalcProgram.RegisterDocumentFunctions(const Source:string; const FileName:string=''; Offset:Integer=0);
var Lines,Code:TStringList; I:Integer; S:string; InBlock,Hidden,Listing:Boolean;
begin
 Lines:=TStringList.Create; Code:=TStringList.Create;
 try
 Lines.Text:=Source; InBlock:=False; Listing:=False;
 for I:=0 to Lines.Count-1 do begin
 S:=Trim(Lines[I]);
 if Listing then begin if S='<<' then Listing:=False; Continue end;
 if not InBlock then begin
 if S='>> source' then begin Listing:=True; Continue end;
 if IsCalculationBlockStart(S,Hidden) then begin InBlock:=True; Code.Clear end;
 end else if S='<<' then begin
  try RegisterDeclarations(Code)
  except on E:Exception do begin
   if FileName='' then raise;
   raise Exception.CreateFmt('%s:%d: %s',[ExtractFileName(FileName),Offset+I-Code.Count+BlockErrorLine(E.Message,Code.Count),E.Message]);
  end end;
  Code.Clear; InBlock:=False
 end
 else Code.Add(Lines[I]);
 end;
 finally Code.Free; Lines.Free end;
end;
function TCalcProgram.Execute(Lines:TStrings):TStringList;
var Prepared:TStringList;
begin
 Budget.Steps:=0; Flow:=0; Plot.Free; Plot:=TCalcPlot.Create; Plot.Cancel:=Budget.Cancel; PlotIndex:=-1; Result:=TStringList.Create;
 OutputHints.Clear; ActiveOutput:=Result; PendingText:=''; Prepared:=nil;
 try
 try Prepared:=PrepareProgramLines(Lines); RegisterDeclarations(Prepared); Run(Prepared,0,Prepared.Count-1,Result); FlushText(Result) except Result.Free; raise end;
 finally Prepared.Free; ActiveOutput:=nil end;
end;
end.
