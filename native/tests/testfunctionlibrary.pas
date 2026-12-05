program TestFunctionLibrary;
{$mode objfpc}{$H+}
uses Classes,SysUtils,Math,FunctionLibrary,CalcCore,CalcProgram,CalcDoc;
var C:TFunctionCatalog; Lines,Output:TStringList; Entry:TFunctionEntry; LastLine,N:Integer; Root,FileName,Original,D:string; E:TCalcEngine; P:TCalcProgram; Failed:Boolean;
procedure Check(Value:Boolean; const Name:string);
begin Inc(N); if not Value then raise Exception.Create(Name) end;
procedure Save(const Name,Text:string);
begin Lines.Text:=Text; Lines.SaveToFile(Root+'/'+Name) end;
procedure Run(const Text:string);
begin Lines.Text:=Text; Output:=P.Execute(Lines); Output.Free end;
procedure Value(const Expression,Expected:string);
var A,B:TQuantity;
begin A:=E.Eval(Expression); B:=E.Eval(Expected); Check(Compatible(A,B) and (Abs(A.V-B.V)<1e-9),Expression) end;
procedure Reject(const Text:string);
begin Lines.Text:=Text; Failed:=False; try Entry:=ExtractFunctionAtLine(Lines,0,LastLine); Entry.Free except Failed:=True end; Check(Failed,'reject '+Text) end;
begin
 Root:=IncludeTrailingPathDelimiter(GetTempDir)+'tramemath-functions-'+IntToStr(GetProcessID); ForceDirectories(Root);
 C:=TFunctionCatalog.Create; Lines:=TStringList.Create; E:=TCalcEngine.Create; P:=TCalcProgram.Create(E);
 try
 C.Reload(SystemFunctionsDirectory,PersonalFunctionsDirectory);
 Check(C.Find('sin')<>nil,'radian functions'); Check(C.Find('atan2d')<>nil,'degree functions'); Check(C.Find('pi')<>nil,'pi constant'); Check(C.Find('sinh')=nil,'do not advertise unimplemented functions');
 Lines.Clear; Lines.Values['circle_area']:='circle_area = @(r) pi*r^2'; Lines.Values['clamp']:='clamp = @(x,lo,hi) min(max(x,lo),hi)'; Lines.Values['lerp']:='lerp = @(a,b,t) a+(b-a)*t'; P.SetLibraryDeclarations(Lines);
 Run('a=circle_area(2m)'); Value('a','4*pi*m^2');
 Run('b=clamp(12kN,0kN,10kN)'); Value('b','10kN'); Run('c=lerp(1ft,3ft,0.5)'); Value('c','2ft');
 D:=BuildDocument('>>'+#10+'circle_area = @(r) pi*r^2;'+#10+'result = circle_area(2m) %m^2% Area'+#10+'<<',Root+'/worksheet.calc'); Check(Pos('12.56637061',D)>0,'function callable in worksheet');
 Run('circle_area=@(x) x*2'+#10+'local_result=circle_area(3m)'); Value('local_result','6m');
 Lines.Text:='square_length = @(x) x^2 %m^2% Area;'; Entry:=ExtractFunctionAtLine(Lines,0,LastLine);
 try
 Check(Entry.Signature='square_length(x)','anonymous signature'); Check(Entry.Description='Area','existing description');
 FileName:=SaveLibraryFunction(Entry,Root,'Square of a length'); Check(FileExists(FileName),'save function'); Original:=Lines.Text;
 Failed:=False; try SaveLibraryFunction(Entry,Root,'Do not overwrite') except Failed:=True end; Check(Failed,'overwrite requires approval');
 SaveLibraryFunction(Entry,Root,'Updated description',True);
 finally Entry.Free end;
 Save('twice_named.calc','>> hidden'+#10+'% Description: Double a quantity'+#10+'function result = twice_named(x)'+#10+'result = 2*x;'+#10+'endfunction'+#10+'<<');
 Save('outer_named.calc','>>'+#10+'function result = outer_named(x)'+#10+'result = twice_named(x);'+#10+'endfunction'+#10+'<<');
 C.Reload(Root,''); Check(C.Errors.Count=0,'library parsed without errors'); Check(C.Find('square_length').Description='Updated description','description loaded'); Check(C.Find('outer_named').Signature='outer_named(x)','named signature');
 ForceDirectories(Root+'/Engineering/Geometry'); ForceDirectories(Root+'/Empty');
 Save('Engineering/Geometry/nested_length.calc','>>'+#10+'% Nested length helper'+#10+'nested_length = @(x) 3*x;'+#10+'<<');
 C.Reload(Root,''); Check(C.Errors.Count=0,'recursive library parsed');
 Check((C.Find('nested_length')<>nil) and (C.Find('nested_length').Category='User functions/Engineering/Geometry'),'folder hierarchy becomes subcategories');
 Check(C.Categories.IndexOf('User functions/Empty')>=0,'empty categories visible');
 P.Free; P:=TCalcProgram.Create(E,False);
 Lines.Clear;
 Lines.Values['twice_named']:=C.Find('twice_named').Definition; Lines.Values['outer_named']:=C.Find('outer_named').Definition; Lines.Values['square_length']:=C.Find('square_length').Definition;
 Lines.Values['nested_length']:=C.Find('nested_length').Definition;
 P.SetLibraryDeclarations(Lines);
 Run('named_result=outer_named(3kN)'); Value('named_result','6kN');
 Run('square_result=square_length(2m)'); Value('square_result','4m^2');
 Run('nested_result=nested_length(4kN)'); Value('nested_result','12kN');
 Save('bad.calc','>>'+#10+'temporary_good = @(x) x;'+#10+'arbitrary_script = 1'+#10+'<<'); C.Reload(Root,''); Check(C.Errors.Count=1,'bad library reported'); Check(C.Find('temporary_good')=nil,'invalid file is not partially loaded');
 Reject('x=2'); Reject('sin=@(x) x'); Reject('bad=@(x,x) x'); Reject('if=@(x) x'); Reject('function y=foo(x)'+#10+'y=x');
 Lines.Text:='function y = conditional(x)'+#10+'if x>0'+#10+' y=x;'+#10+'else'+#10+' y=-x;'+#10+'endif'+#10+'endfunction'; Entry:=ExtractFunctionAtLine(Lines,0,LastLine);
 try Check(LastLine=6,'captures complete named function with conditional'); Check(Pos('endif',Entry.Definition)>0,'nested conditional preserved'); Check(Pos(' y=x;',Entry.Definition)>0,'body indentation and semicolons preserved') finally Entry.Free end;
 Lines.Text:='>>'+#10+'% Minha função'+#10+'function ans = minhafuncao(a,b)'+#10+'ans=a+b'+#10+'endfunction'+#10+'<<';
 Entry:=ExtractFunctionAtLine(Lines,2,LastLine);
 try Check(Entry.Description='Minha função','plain preceding comment description'); Check(Entry.Signature='minhafuncao(a, b)','user example signature') finally Entry.Free end;
 WriteLn(N,' function catalog/library checks passed');
 finally
 P.Free; E.Free; C.Free; Lines.Free;
 DeleteFile(Root+'/square_length.calc'); DeleteFile(Root+'/twice_named.calc'); DeleteFile(Root+'/outer_named.calc'); DeleteFile(Root+'/bad.calc'); RemoveDir(Root);
 DeleteFile(Root+'/Engineering/Geometry/nested_length.calc'); RemoveDir(Root+'/Engineering/Geometry'); RemoveDir(Root+'/Engineering'); RemoveDir(Root+'/Empty'); RemoveDir(Root);
 end;
end.
