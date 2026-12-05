program TestSumMean;
{$mode objfpc}{$H+}
uses SysUtils, Math, CalcCore, CalcDoc, CalcMath;
var E:TCalcEngine; Tests:Integer; Q,Expected:TQuantity; S,D:string;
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
 Value('sum([1,2,3])','6'); Value('mean([1,2,3])','2'); Value('sum([1;2;3])','6'); Value('mean([-3,3])','0');
 Value('sum([])','0'); Reject('mean([])'); Reject('sum(1,2)'); Reject('mean(1)'); Reject('sum([1m,2s])');
 E.Statement('Vrd1=100 %kN%First'); E.Statement('Vrd2=80000 %N%Second');
 E.Statement('values=[Vrd1,Vrd2] %kN%Resistances');
 Value('sum(values)','180kN'); Value('mean(values)','90kN'); Value('sum([1m,50cm])','1.5m'); Value('mean([1m,50cm])','75cm');
 S:=E.Statement('total=sum(values) %kN%Soma'); Check(Pos('180 kN — Soma',S)>0,'sum unit and description');
 S:=E.Statement('average=mean(values) %kN%Média'); Check(Pos('90 kN — Média',S)>0,'mean unit and description');
 E.Statement('empty=[] %kN%Empty vector'); Value('sum(empty)','0N');
 E.Statement('d=30 %cm%Depth');
 Value('1.6 - (d / 100cm)','1.3'); Value('1.6 - (d / (100cm))','1.3'); Value('1.6 - d / 100 cm','1.3');
 Value('d/100cm','0.3'); Value('100cm / 2m','0.5'); Value('1/2m','0.5/m'); Value('(1/2)*m','0.5m');
 Value('2m^2','2*m^2'); Value('(2m)^2','4*m^2'); Value('2m/4s','0.5*m/s'); Value('sqrt(4m^2)','2m');
 Value('9.81m/s^2','9.81*m/s^2'); Value('1e2cm','1m'); Value('-100cm','-1m');
 Value('sum([2m,300cm])','5m'); Value('mean([100cm;3m])','2m'); Value('min(2m,300cm)','2m');
 Check(MathExpression('d/100cm')='frac(d, 100 thin upright("cm"))','display denominator groups numeric unit');
 Reject('1.6-d/100s');
 E.ShowSubstitution:=True; S:=E.Statement('k=1.6-(d/100cm) %Dimensionless factor'); Check(Pos('= 1.3 — Dimensionless factor',S)>0,'factor remains dimensionless with substitution');
 D:=BuildDocument('>>'+#10+'d=30 %cm%Depth'+#10+'k=1.6-(d/100cm) %Dimensionless factor'+#10+'loads=[100,80] %kN%Loads'+#10+'total=sum(loads) %kN%Soma'+#10+'average=mean(loads) %kN%Média'+#10+'<<',ExpandFileName('test.calc'),True);
 Check(Pos('frac(d, 100 thin upright("cm"))',D)>0,'document uses correct grouping');
 Check(Pos('Média',D)>0,'mean description retained in document');
 WriteLn(Tests,' sum/mean and literal-unit checks passed');
 finally E.Free end;
end.
