program TestMod;
{$mode objfpc}{$H+}
uses SysUtils,Classes,Math,CalcCore,CalcProgram,CalcDoc;
var E:TCalcEngine; P:TCalcProgram; L,O:TStringList; Tests:Integer; Q:TQuantity; S:string; Bits:QWord;
procedure Check(OK:Boolean; const Name:string);
begin Inc(Tests); if not OK then raise Exception.Create('FAILED: '+Name) end;
procedure Value(const X,Y:string);
var A,B:TQuantity; I:Integer;
begin
 A:=E.Eval(X); B:=E.Eval(Y); Check(A.IsVector=B.IsVector,X+' shape'); Check(Compatible(A,B),X+' units');
 if A.IsVector then begin
 Check((A.Rows=B.Rows) and (A.Cols=B.Cols),X+' dimensions');
 for I:=0 to High(A.Items) do Check(Abs(A.Items[I].V-B.Items[I].V)<1e-12,X+' item '+IntToStr(I));
 end else Check(Abs(A.V-B.V)<1e-12,X+' value');
end;
procedure Reject(const X:string);
var Failed:Boolean;
begin Failed:=False; try E.Eval(X) except Failed:=True end; Check(Failed,'reject '+X) end;
begin
 E:=TCalcEngine.Create; P:=TCalcProgram.Create(E,False); L:=TStringList.Create; O:=nil;
 try
 Value('mod(10,3)','1'); Value('mod(-1,3)','2'); Value('mod(1,-3)','-2'); Value('mod(-1,-3)','-1');
 Value('mod(5,0)','5'); Value('mod(-5,0)','-5'); Value('mod(0,3)','0'); Value('mod(6,3)','0');
 Value('mod(5.5,2)','1.5'); Value('mod(-5.5,2)','0.5'); Value('mod(5.5,-2)','-0.5');
 Q:=E.Eval('mod(0.3,0.1)'); Check(Q.V=0,'decimal exact multiple rounds to zero');
 Q:=E.Eval('mod(0.9999999999999998,1)'); Check(Q.V>0.99,'integer divisor boundary does not round up');
 Q:=E.Eval('mod(6,-3)'); Move(Q.V,Bits,SizeOf(Bits)); Check((Bits and QWord($8000000000000000))<>0,'zero follows negative divisor sign');
 Value('mod([1 2 3 4],2)','[1 0 1 0]'); Value('mod(10,[3 4 6])','[1 2 4]');
 Value('mod([1 2;3 4],[2 2;2 3])','[1 0;1 1]'); Value('mod([-1;0;1],3)','[2;0;1]');
 Value('mod([],2)','[]'); Value('mod([5 -5],[0 0])','[5 -5]');
 Value('mod(105cm,20cm)','5cm'); Value('mod(-105cm,20cm)','15cm'); Value('mod([5 8]*kN,3kN)','[2 2]*kN');
 Value('mod(3m,0)','3m'); Value('mod(0,2m)','0m');
 Reject('mod(1m,1s)'); Reject('mod(1m,2)'); Reject('mod([1 2],[1;2])'); Reject('mod(1)'); Reject('mod(1,2,3)');
 S:=E.Statement('remainder=mod(105cm,20cm) % cm % Remaining length'); Check(Pos('5 cm',S)>0,'requested unit'); Check(Pos('Remaining length',S)>0,'description');
 L.Text:='count=0;'+#10+'for index=1:10'+#10+'if mod(index,3)==0'+#10+'count=count+1;'+#10+'end'+#10+'end'; O:=P.Execute(L); Value('count','3');
 S:=BuildDocument('>>'+#10+'remainder=mod(105cm,20cm) % cm % Remaining length'+#10+'<<',ExpandFileName('/tmp/mod-test.calc'));
 Check(Pos('Remaining length',S)>0,'document renders description'); Check(Pos('mod',S)>0,'document renders formula');
 WriteLn(Tests,' modulo checks passed: signs, zero, decimals, arrays, units, descriptions and programming.');
 finally O.Free; L.Free; P.Free; E.Free end;
end.
