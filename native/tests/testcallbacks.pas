program TestCallbacks;
{$mode objfpc}{$H+}
uses Classes,SysUtils,Math,CalcCore,CalcProgram,CalcDoc;
var E:TCalcEngine; P:TCalcProgram; Lines,Output:TStringList; Tests:Integer; Text,DocumentSource,FunctionSource:string; Q:TQuantity;
procedure Check(OK:Boolean; const Message:string);
begin Inc(Tests); if not OK then raise Exception.Create('FAILED: '+Message) end;
procedure Run(const S:string);
begin Lines.Text:=StringReplace(S,'|',#10,[rfReplaceAll]); Output.Free; Output:=nil; Output:=P.Execute(Lines) end;
procedure Value(const S:string; Expected:Double);
var V:TQuantity;
begin V:=E.Eval(S); Check((V.FunctionRef=nil) and (Abs(V.V-Expected)<1e-10),S+' value') end;
procedure Reject(const S,Message:string);
var Failed:Boolean;
begin Failed:=False; try Run(S) except on Ex:Exception do Failed:=Pos(Message,Ex.Message)>0 end; Check(Failed,'reject '+Message) end;
begin
 E:=TCalcEngine.Create; P:=TCalcProgram.Create(E,False); Lines:=TStringList.Create; Output:=nil;
 try
 Run('result=twice(3);|function out=twice(x)|out=2*x|end'); Value('result',6);
 Run('f=@(x) x+1;|result=apply(f,4);|function out=apply(fn,x)|out=fn(x)|end'); Value('result',5);
 Run('alias=f;|f=@(x) 100+x;|result=apply(alias,4);'); Value('result',5); Value('f(4)',104);
 Run('f=@(x) x+1;|curve=@(x) f(x)*2;|f=@(x) x+100;|result=curve(3);'); Value('result',8);
 Run('function out=make_offset(offset)|local=@(x) x+offset;|out=local;|end|curve=make_offset(2);|hfun=make_offset(10);|result=curve(3)+hfun(3);'); Value('result',18);
 Run('function out=invoke(fn,x)|local=fn;|out=local(x);|end|result=invoke(curve,4);'); Value('result',6);
 Run('function out=piecewise(x)|if x>0|out=x^2;|else|out=-x;|end|end|alias=piecewise;|mapped=alias([-2 3]);'); Value('mapped(1)',2); Value('mapped(2)',9);
 Run('function out=with_local_h(x)|h=2;|out=h*x+1h/1s;|end|result=with_local_h(3);'); Value('result',3606);
 Run('function out=with_param_h(h)|out=h+1;|end|result=with_param_h(4);'); Value('result',5);
 Run('total=1m;|total += 20cm;|total -= 10cm;|total *= 2;|total /= 2;'); Value('total',1.1); Q:=E.Eval('total'); Check(Q.D[1]=1,'compound assignment preserves units');
 Run('A=[1 2;3 4];|A(2,1) += 5;|A(1,:) .*= [2 3];'); Value('A(2,1)',8); Value('A(1,1)',2); Value('A(1,2)',6);
 Run('value=2;|value ^= 3;'); Value('value',8);
 Reject('f=@(x) x;|result=f+1;','function reference'); Reject('result=f>0;','function reference');
 Reject('result=[f 1];','function reference'); Reject('printf(''%f'',f);','function reference');
 // Exact 10,000-subdivision script; function declaration is in the last block.
 Lines.LoadFromFile('native/tests/fixtures/simpson-callback.calc'); DocumentSource:=Lines.Text;
 Text:=BuildDocument(DocumentSource,ExpandFileName('native/examples/29-simpson-function-argument.calc'));
 Check(Pos('Resultado: 1.189782',Text)>0,'supplied cross-block script computes Simpson result');
 Check(Pos('integration',Text)=0,'internal unsuppressed assignments do not fill the report');
 FunctionSource:=Copy(DocumentSource,Pos('function simp',DocumentSource),MaxInt); FunctionSource:=Copy(FunctionSource,1,Pos('<<',FunctionSource)-1);
 Run(FunctionSource); Run('f=@(x) sin(x)+0.1*x^2;|result=simpson(f,1,2,10000);');
 Value('result',Cos(1)-Cos(2)+0.1*(8-1)/3);
 Run('f=@(x) x^2;|result=simpson(f,0m,1m,100);'); Value('result',1/3); Q:=E.Eval('result'); Check(Q.D[1]=3,'callback integration preserves physical dimensions');
 Run('f=@(x) x^3;|result=simpson(f,0,2,10);'); Value('result',4);
 Run('f=@(x) x;|result=simpson(f,2,0,10);'); Value('result',-2);
 Run('f=@(x) x;|result=simpson(f,1m,1m,10);'); Value('result',0);
 Check(Output.Count=0,'functions without semicolons do not consume output rows');
 // Library functions accept callbacks with the same local binding.
 Lines.Clear; Lines.Values['library_apply']:='function y=library_apply(fn,x)'+#10+'y=fn(x);'+#10+'end'; P.SetLibraryDeclarations(Lines);
 Run('f=@(x) x*3;|result=library_apply(f,2);'); Value('result',6);
 Run('function y=recursive(n)|if n<=1|y=1;|else|y=n*recursive(n-1);|end|end|result=recursive(6);'); Value('result',720);
 WriteLn(Tests,' callback, forward declaration, local unit names, compound assignment and Simpson checks passed.');
 finally Output.Free; Lines.Free; P.Free; E.Free end;
end.
