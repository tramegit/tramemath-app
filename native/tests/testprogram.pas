program TestProgram;
{$mode objfpc}{$H+}
uses Classes, SysUtils, Math, CalcCore, CalcProgram, CalcDoc;
var E:TCalcEngine; P:TCalcProgram; Code,Output:TStringList; Tests:Integer;
procedure Check(B:Boolean; const N:string);
begin Inc(Tests); if not B then raise Exception.Create('FALHOU: '+N) end;
procedure Value(const S:string; V:Double);
var Q:TQuantity;
begin Q:=E.Eval(S); Check(Abs(Q.V-V)<1e-8,S) end;
procedure Run(const S:string);
begin Code.Text:=StringReplace(S,'|',LineEnding,[rfReplaceAll]); Output.Free; Output:=nil; Output:=P.Execute(Code) end;
procedure Reject(const S,Expected:string);
var Failed:Boolean;
begin Failed:=False; try Run(S) except on Ex:Exception do Failed:=Pos(Expected,Ex.Message)>0 end; Check(Failed,'rejeita '+Expected) end;
begin
 E:=TCalcEngine.Create; P:=TCalcProgram.Create(E); Code:=TStringList.Create; Output:=nil;
 try
 Value('sind(30)',0.5); Value('cosd(60)',0.5); Value('tand(45)',1);
 Value('asind(0.5)',30); Value('acosd(0.5)',60); Value('atand(1)',45);
 Value('atan2d(1, -1)',135); Value('cotd(45)',1); Value('secd(60)',2); Value('cscd(30)',2);
 Value('acotd(1)',45); Value('asecd(2)',60); Value('acscd(2)',30);
 Value('rad2deg(pi)',180); Value('deg2rad(180)',Pi); Value('atan(1)',Pi/4);
 Value('1 < 2',1); Value('2 ~= 2',0); Value('2 >= 2',1); Value('1 || 0 && 0',1);
 Value('0 && (1/0)',0); Value('1 || unknown(1)',1); Value('~false',1);
 Run('x = 0;|if sind(30) > 0.4|x = 1;|elseif true|x = 2;|else|x = 3;|end|disp(x)');
 Value('x',1); Check(Output.Count=1,'ponto e vírgula suprime saída');
 Run('if false|x=0;|elseif 2m > 1m|x=2;|else|x=3;|end'); Value('x',2);
 Run('total=0;|for idx=1:2:5|total=total+idx;|end'); Value('total',9);
 Run('total=0;|for idx=3:-1:1|total=total+idx;|end'); Value('total',6);
 Run('counter=0;|total=0;|while counter < 5|counter=counter+1;|if counter == 2|continue|end|if counter == 4|break|end|total=total+counter;|end'); Value('total',4);
 Run('total=0;|for row=1:2|for col=1:3|total=total+1;|end|end'); Value('total',6);
 Run('function y = area(a, b)|y=a*b;|end|room=area(2m,3m) % m^2 %'); Value('room',6);
 Check(Pos('m^2',Output.Text)>0,'função preserva dimensões');
 Run('function y = fact(n)|if n <= 1|y=1;|return|end|y=n*fact(n-1);|end|fatorial=fact(5);'); Value('fatorial',120);
 Run('x=99;|function y = localtest(x)|x=x+1;|y=x;|end|z=localtest(2);'); Value('x',99); Value('z',3);
 Run('z=localtest(4);'); Value('z',5);
 Reject('while true|x=1;|end',IntToStr(MaxExecutionSteps));
 Reject('for idx=1:0:2|x=1;|end','zero');
 Reject('break','outside a loop'); Reject('return','outside a function');
 Reject('if true|x=1;','missing end');
 Reject('if 2m|x=1;|end','dimensionless');
 Reject('z=area(2m);','argument');
 Reject('function y = rec(n)|y=rec(n);|end|z=rec(1);','32 exceeded');
 Reject('function y = bad(a,a)|y=a;|end','Duplicate');
 Run('x=2;'); Value('x',2);
 WriteLn(Tests,' verificações de programação passaram');
 finally Output.Free; Code.Free; P.Free; E.Free end;
end.
