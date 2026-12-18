program TestMinMax;
{$mode objfpc}{$H+}
uses SysUtils, Math, CalcCore, CalcDoc;
var E:TCalcEngine; Tests:Integer; S,D:string; Q,Expected:TQuantity;
procedure Check(B:Boolean; const Name:string);
begin Inc(Tests); if not B then raise Exception.Create('FAILED: '+Name) end;
procedure Value(const Expression,ExpectedExpression:string);
begin Q:=E.Eval(Expression); Expected:=E.Eval(ExpectedExpression); Check(not Q.IsVector and Compatible(Q,Expected) and (Abs(Q.V-Expected.V)<1e-9),Expression) end;
procedure Reject(const Expression:string);
var Failed:Boolean;
begin Failed:=False; try E.Eval(Expression) except Failed:=True end; Check(Failed,'reject '+Expression) end;
begin
 E:=TCalcEngine.Create;
 try
 Value('min(4, 2)','2'); Value('max([-4,-2,-7])','-2'); Value('min(3)','3');
 Value('min([3,1,2])','1'); Value('max([3;1;2])','3'); Value('min(min([2,1],3))','1');
 E.Statement('Vrd1=100 %kN%First'); E.Statement('Vrd2=80000 %N%Second');
 S:=E.Statement('Vrd = min(Vrd1, Vrd2) %kN%Cortante');
 Check(S='Vrd = min(Vrd1, Vrd2) = 80 kN — Cortante','requested syntax with units and description'); Value('Vrd','80kN');
 E.Statement('values=[Vrd1,Vrd2] %kN%Resistances'); Value('min(values)','80kN'); Value('max(values)','100kN');
 E.ShowSubstitution:=True; S:=E.Statement('greatest=max(values) %kN%Maximum');
 Check(Pos('([100, 80] kN)',S)>0,'vector substitution uses declared units'); Value('greatest','100kN');
 E.Statement('plain=[1,2]'); E.Statement('scaled=plain %kN%Loads'); Value('max(scaled)','2kN'); Value('max(plain)','2');
 Value('min([1m,0])','0m'); Value('max(0,-1m)','0m');
 Reject('min()'); Check(E.Eval('max([])').IsVector,'empty max'); Reject('min(1m,2s)'); Reject('[1m,2s]'); Reject('min([1m,2m],1s)');
 Value('sum([1,2]+1)','5'); Value('sum([1,2]*2)','6'); Check(E.Eval('1/[1;2]').IsVector,'scalar divided by column matrix'); Value('sum([1,2]>0)','2'); Value('sum([[1,2],3])','6'); Value('sum(sum([1,2;3,4]))','10'); Value('min([Vrd1 Vrd2])','80kN');
 D:=BuildDocument('>>'+#10+'Vrd1=100 %kN%First'+#10+'Vrd2=80 %kN%Second'+#10+'Vrd=min(Vrd1,Vrd2) %kN%Cortante'+#10+'values=[Vrd1,Vrd2] %kN%Values'+#10+'greatest=max(values) %kN%Maximum'+#10+'<<',ExpandFileName('test.calc'),True);
 Check(Pos('Cortante',D)>0,'description retained in document'); Check(Pos('#tm-vector(',D)>0,'vectors typeset mathematically with automatic wrapping');
 WriteLn(Tests,' min/max and vector checks passed');
 finally E.Free end;
end.
