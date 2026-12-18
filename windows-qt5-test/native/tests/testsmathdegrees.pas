program TestSMathDegrees;
{$mode objfpc}{$H+}
uses Classes, SysUtils, Math, SMathImport, CalcCore, CalcProgram;
var S,L,O:TStringList; E:TCalcEngine; P:TCalcProgram; I:Integer; Inside:Boolean; Source:string;
procedure V(const Expr:string; Expected:Double);
var Q:TQuantity;
begin Q:=E.Eval(Expr); if Abs(Q.V-Expected)>1e-10 then raise Exception.Create(Expr+' actual='+FloatToStr(Q.V)+' expected='+FloatToStr(Expected)) end;
begin
 Source:=ConvertSMathFile('tests/fixtures/angles-degrees.sm');
 if (Pos('theta = 30',Source)=0) or (Pos('sind(theta)',Source)=0) or (Pos('cosd(60)',Source)=0) or (Pos('tand(',Source)=0) or (Pos('atand(1)',Source)=0) or (Pos('asind(0.5)',Source)=0) or (Pos('°',Source)>0) then raise Exception.Create('Incorrect angle import: '+Source);
 S:=TStringList.Create; L:=TStringList.Create; E:=TCalcEngine.Create; P:=TCalcProgram.Create(E);
 try
 S.Text:=Source; Inside:=False;
 for I:=0 to S.Count-1 do begin
  if Trim(S[I])='>>' then begin Inside:=True; Continue end;
  if Trim(S[I])='<<' then begin O:=P.Execute(L); O.Free; L.Clear; Inside:=False; Continue end;
  if Inside then L.Add(S[I]);
 end;
 V('theta',30); V('s1',0.5); V('c1',0.5); V('t1',1); V('rad_result',1); V('invangle',45); V('inv2',30); V('s2',sqrt(0.5)); V('ratio',2); V('mixed',sqrt(3)/2);
 WriteLn('PASS: 10 SMath degree/radian numerical checks');
 finally P.Free; E.Free; L.Free; S.Free end;
end.
