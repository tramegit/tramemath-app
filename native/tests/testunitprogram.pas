program TestUnitProgram;
{$mode objfpc}{$H+}
uses Classes, SysUtils, Math, CalcCore, CalcProgram, CalcDoc;
var E:TCalcEngine; P:TCalcProgram; Code,Output:TStringList; Tests:Integer; D:string; Q,Expected:TQuantity;
procedure Check(B:Boolean; const Name:string);
begin Inc(Tests); if not B then raise Exception.Create('FAILED: '+Name) end;
procedure Run(const S:string);
begin Code.Text:=StringReplace(S,'|',LineEnding,[rfReplaceAll]); Output.Free; Output:=nil; Output:=P.Execute(Code) end;
procedure Quantity(const Name,Expression:string);
begin Q:=E.Eval(Name); Expected:=E.Eval(Expression); Check(Compatible(Q,Expected) and (Abs(Q.V-Expected.V)<=1e-10*Max(1,Abs(Expected.V))),Name+' preserves value and dimensions') end;
procedure Reject(const S,MessagePart:string);
var Failed:Boolean;
begin Failed:=False; try Run(S) except on Ex:Exception do Failed:=Pos(MessagePart,Ex.Message)>0 end; Check(Failed,'reject '+MessagePart) end;
begin
 E:=TCalcEngine.Create; P:=TCalcProgram.Create(E); Code:=TStringList.Create; Output:=nil;
 try
 Run('q=5 % kN/m % load|L=4 % m % length|E=200 % GPa % modulus|I=8e-6 % m^4 % inertia');
 Run('Momento = q*L^2/8 % kN*m % Momento fletor máximo|Flecha = 5*q*L^4/(384*E*I) % mm % Deslocamento máximo|Limite = L/250 % mm % Limite de serviço|if Flecha < Limite|disp(''Ok'')|endif');
 Quantity('Momento','10kN*m'); Quantity('Flecha','0.0104166666666667m'); Quantity('Limite','16mm');
 Check(Output[Output.Count-1]=TextOutputPrefix+'Ok','exact user example emits text');
 Run('if Flecha > Limite|disp(''Not OK'')|else|disp("Ok")|end'); Check(Output.Text=TextOutputPrefix+'Ok'+LineEnding,'double quotes and false branch');
 Run('disp(''It''''s 100% #safe [text] — literal'');'); Check(Output[0]=TextOutputPrefix+'It''s 100% #safe [text] — literal','apostrophe, percent and markup remain literal');
 Run('disp (''Spaced call'')'); Check(Output[0]=TextOutputPrefix+'Spaced call','space before parenthesis');
 Run('disp('''')'); Check(Output[0]=TextOutputPrefix,'empty text');
 Reject('disp(''unfinished)','Unclosed'); Reject('disp(''a''+''b'')','single quoted literal');
 Run('total=0;|load=2 % kN % force|for position=0m:25cm:1m|total=total+load*position;|end'); Quantity('total','5kN*m'); Quantity('position','1m');
 Run('count=0;|for position=1m:-25cm:0|count=count+1;|end'); Quantity('count','5'); Quantity('position','0m');
 Run('count=0;|for instant=0s:0.1s:0.3s|count=count+1;|end'); Quantity('count','4'); Quantity('instant','0.3s');
 Run('instant=0 % s % time|while instant < 1s|instant=instant+250mm/(1m/s);|end'); Quantity('instant','1s');
 Run('if load > 0|positive=load;|end'); Quantity('positive','2kN');
 Run('negative=0-load;|if negative < 0|signvalue=-1;|end'); Quantity('negative','-2kN'); Quantity('signvalue','-1');
 Run('function out = sumlength(x)|out=0;|for index=1:2|out=out+x;|end|if out > 0|return|end|end|result=sumlength(25cm);'); Quantity('result','50cm');
 Reject('total=1+2m;','Incompatible'); Reject('flag=2m>1;','compatible'); Reject('flag=0m==0s;','compatible');
 Reject('for position=0m:1m|count=1;|end','explicit step');
 Reject('for position=0m:1s:1m|count=1;|end','Range step');
 Reject('for position=0m:1m:1s|count=1;|end','Range endpoints');
 Reject('for position=0m:0m:1m|count=1;|end','zero');
 Code.Text:='>> include "dados.calc" <<'+LineEnding+'>>'+LineEnding+'Flecha = 5*q*L^4/(384*E*I) % mm % displacement'+LineEnding+'Limite = L/250 % mm % limit'+LineEnding+'if Flecha < Limite'+LineEnding+'disp(''Ok'')'+LineEnding+'endif'+LineEnding+'<<';
 D:=BuildDocument(Code.Text,ExpandFileName(ExtractFilePath(ParamStr(0))+'../examples/user-repro.calc'),True);
 Check(Pos('#text("Ok")',D)>0,'text rendered as text in full document'); Check(Pos(TextOutputPrefix,D)=0,'internal text marker does not leak');
 WriteLn(Tests,' unit-programming and text-output checks passed');
 finally Output.Free; Code.Free; P.Free; E.Free end;
end.
