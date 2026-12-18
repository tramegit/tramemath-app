unit CalcUnits;
{$mode objfpc}{$H+}
interface
type TUnitDefinition=record Scale:Double; D:array[0..2] of Double end;
function FindUnit(const Name:string; out U:TUnitDefinition):Boolean;
function IsUnitName(const Name:string):Boolean;
implementation
function FindUnit(const Name:string; out U:TUnitDefinition):Boolean;
const Inch=0.0254; Foot=0.3048; Pound=0.45359237; Gravity=9.80665;
 PoundForce=Pound*Gravity;
 procedure SetUnit(Scale,Mass,Length,Time:Double);
 begin U.Scale:=Scale; U.D[0]:=Mass; U.D[1]:=Length; U.D[2]:=Time end;
begin
 U:=Default(TUnitDefinition); Result:=True;
 case Name of
 'kg':SetUnit(1,1,0,0); 'g':SetUnit(1e-3,1,0,0); 'mg':SetUnit(1e-6,1,0,0);
 'tonne':SetUnit(1000,1,0,0);
 'lb','lbm':SetUnit(Pound,1,0,0); 'oz':SetUnit(Pound/16,1,0,0);
 'slug':SetUnit(PoundForce/Foot,1,0,0);
 'ton_us':SetUnit(2000*Pound,1,0,0); 'ton_uk':SetUnit(2240*Pound,1,0,0);
 'utm','hyl':SetUnit(Gravity,1,0,0);
 'm':SetUnit(1,0,1,0); 'cm':SetUnit(0.01,0,1,0); 'mm':SetUnit(0.001,0,1,0);
 'km':SetUnit(1000,0,1,0); 'um':SetUnit(1e-6,0,1,0);
 'in','inch':SetUnit(Inch,0,1,0); 'ft':SetUnit(Foot,0,1,0);
 'yd':SetUnit(3*Foot,0,1,0); 'mi':SetUnit(5280*Foot,0,1,0);
 'mil','thou':SetUnit(Inch/1000,0,1,0);
 's','sec':SetUnit(1,0,0,1); 'min':SetUnit(60,0,0,1);
 'h','hr':SetUnit(3600,0,0,1); 'day':SetUnit(86400,0,0,1);
 'N':SetUnit(1,1,1,-2); 'kN':SetUnit(1e3,1,1,-2); 'MN':SetUnit(1e6,1,1,-2);
 'daN':SetUnit(10,1,1,-2); 'gf':SetUnit(Gravity/1000,1,1,-2);
 'kgf':SetUnit(Gravity,1,1,-2); 'tf','tonf':SetUnit(1000*Gravity,1,1,-2);
 'lbf':SetUnit(PoundForce,1,1,-2); 'ozf':SetUnit(PoundForce/16,1,1,-2);
 'kip','klbf':SetUnit(1000*PoundForce,1,1,-2);
 'Pa':SetUnit(1,1,-1,-2); 'kPa':SetUnit(1e3,1,-1,-2);
 'MPa':SetUnit(1e6,1,-1,-2); 'GPa':SetUnit(1e9,1,-1,-2);
 'bar':SetUnit(1e5,1,-1,-2); 'mbar':SetUnit(100,1,-1,-2); 'atm':SetUnit(101325,1,-1,-2);
 'psi':SetUnit(PoundForce/(Inch*Inch),1,-1,-2);
 'ksi':SetUnit(1000*PoundForce/(Inch*Inch),1,-1,-2);
 'psf':SetUnit(PoundForce/(Foot*Foot),1,-1,-2);
 'ksf':SetUnit(1000*PoundForce/(Foot*Foot),1,-1,-2);
 'J':SetUnit(1,1,2,-2); 'kJ':SetUnit(1e3,1,2,-2); 'MJ':SetUnit(1e6,1,2,-2);
 'ftlbf':SetUnit(Foot*PoundForce,1,2,-2); 'inlbf':SetUnit(Inch*PoundForce,1,2,-2);
 'W':SetUnit(1,1,2,-3); 'kW':SetUnit(1e3,1,2,-3); 'MW':SetUnit(1e6,1,2,-3);
 'hp':SetUnit(550*Foot*PoundForce,1,2,-3); 'cv':SetUnit(75*Gravity,1,2,-3);
 'Hz':SetUnit(1,0,0,-1); 'rad':SetUnit(1,0,0,0);
 else Result:=False;
 end;
end;
function IsUnitName(const Name:string):Boolean;
var U:TUnitDefinition;
begin Result:=FindUnit(Name,U) end;
end.
