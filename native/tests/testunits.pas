program TestUnits;
{$mode objfpc}{$H+}
uses Classes,SysUtils,Math,CalcCore,CalcUnits,CalcMath,CalcDoc,SMathImport;
var E:TCalcEngine; Q,R:TQuantity; U:TUnitDefinition; N:Integer; S,D:string;
procedure Check(OK:Boolean; const Name:string);
begin Inc(N); if not OK then raise Exception.Create(Name) end;
procedure Equal(const A,B:string);
begin Q:=E.Eval(A); R:=E.Eval(B); Check(Compatible(Q,R) and (Abs(Q.V-R.V)<=Max(1e-12,Abs(R.V)*1e-12)),A+' = '+B) end;
procedure Reject(const A:string);
var Failed:Boolean;
begin Failed:=False; try E.Eval(A) except Failed:=True end; Check(Failed,'reject '+A) end;
begin
 E:=TCalcEngine.Create;
 try
 Equal('1in','25.4mm'); Equal('1inch','1in'); Equal('1ft','12in'); Equal('1yd','3ft'); Equal('1mi','1609.344m');
 Equal('1mil','0.001in'); Equal('1thou','1mil'); Equal('1um','0.001mm');
 Equal('1lb','0.45359237kg'); Equal('1lbm','1lb'); Equal('16oz','1lb');
 Equal('1ton_us','2000lb'); Equal('1ton_uk','2240lb'); Equal('1tonne','1000kg'); Equal('1mg','0.001g');
 Equal('1kgf','9.80665N'); Equal('1gf','0.001kgf'); Equal('1tf','1000kgf'); Equal('1tonf','1tf');
 Equal('1lbf','4.4482216152605N'); Equal('1ozf','1lbf/16'); Equal('1kip','1000lbf'); Equal('1klbf','1kip');
 Equal('1slug*1ft/s^2','1lbf'); Equal('1utm*1m/s^2','1kgf'); Equal('1hyl','1utm');
 Equal('1MN','1000kN'); Equal('1daN','10N');
 Equal('1psi','1lbf/in^2'); Equal('1ksi','1000psi'); Equal('1psf','1lbf/ft^2'); Equal('1ksf','1kip/ft^2');
 Equal('1psi','6894.75729316836Pa'); Equal('1bar','100kPa'); Equal('1mbar','100Pa'); Equal('1atm','101325Pa');
 Equal('1kgf/cm^2','98066.5Pa'); Equal('1tf/m^2','9.80665kPa');
 Equal('1ftlbf','1ft*1lbf'); Equal('1inlbf','1in*1lbf'); Equal('1kJ','1000J'); Equal('1MJ','1000kJ');
 Equal('1hp','550ft*lbf/s'); Equal('1cv','75kgf*m/s'); Equal('1kW','1000W'); Equal('1MW','1000kW');
 Equal('1day','24h'); Equal('1hr','1h'); Equal('1sec','1s');
 Equal('1ft^3','1728in^3'); Equal('1lb/ft^3','16.0184633739601kg/m^3');
 Check(not Compatible(E.Eval('1lb'),E.Eval('1lbf')),'mass differs from force');
 Reject('1kg+1kgf'); Reject('1psi+1lb');
 E.Statement('span=12 %ft%Span'); E.Statement('width=8 %in%Width'); E.Statement('area=span*width %in^2%Area'); Equal('area','1152in^2');
 S:=E.Statement('span %m%Length'); Check(Pos('3.6576 m',S)>0,'unit conversion result');
 E.Statement('loads=[1,2,3] %kip%Loads'); Equal('sum(loads)','6000lbf');
 E.Statement('values=[1,2;3,4] %kgf%Forces'); Equal('values(2,1)','3kgf');
 Equal('1.6-4in/1ft','1.6-1/3');
 Check(FindUnit('psi',U) and IsUnitName('utm'),'shared registry'); Check(not IsUnitName('t') and not IsUnitName('L'),'existing variable names preserved');
 Check(MathExpression('10psi')='10 thin upright("psi")','imperial unit typesetting');
 Check(Pos('upright("kgf")',MathExpression('5kgf/cm^2'))>0,'MKS typesetting');
 D:=BuildDocument('>> force=2 %kip%Force <<'+#10+'Result >> force %kN% <<',ExpandFileName('test.calc'));
 Check(Pos('8.896443231',D)>0,'mixed units in document');
 S:=ConvertSMath('<worksheet><regions><region><math><input><e type="operand">force</e><e type="operand">2</e><e type="operand" style="unit">kip</e><e type="operator" args="2">*</e><e type="operator" args="2">:</e></input></math></region></regions></worksheet>','imperial.sm');
 Check(Pos('force = 2 % kip %',S)>0,'SMath uses expanded unit registry');
 WriteLn(N,' imperial and metric unit checks passed');
 finally E.Free end;
end.
