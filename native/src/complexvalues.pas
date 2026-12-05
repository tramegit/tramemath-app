unit ComplexValues;
{$mode objfpc}{$H+}
interface
type TComplexValue=record Re,Im:Double end;
     TComplexArray=array of TComplexValue;
function CV(Re:Double; Im:Double=0):TComplexValue;
function CAdd(const A,B:TComplexValue):TComplexValue;
function CSub(const A,B:TComplexValue):TComplexValue;
function CMul(const A,B:TComplexValue):TComplexValue;
function CDiv(const A,B:TComplexValue):TComplexValue;
function CAbs(const A:TComplexValue):Double;
function CSqrt(const A:TComplexValue):TComplexValue;
function CPower(const A,B:TComplexValue):TComplexValue;
implementation
uses Math,SysUtils;
function CV(Re:Double; Im:Double):TComplexValue;
begin Result.Re:=Re; Result.Im:=Im end;
function CAdd(const A,B:TComplexValue):TComplexValue;
begin Result:=CV(A.Re+B.Re,A.Im+B.Im) end;
function CSub(const A,B:TComplexValue):TComplexValue;
begin Result:=CV(A.Re-B.Re,A.Im-B.Im) end;
function CMul(const A,B:TComplexValue):TComplexValue;
begin Result:=CV(A.Re*B.Re-A.Im*B.Im,A.Re*B.Im+A.Im*B.Re) end;
function CDiv(const A,B:TComplexValue):TComplexValue;
var R,D:Double;
begin
 if (B.Re=0) and (B.Im=0) then raise Exception.Create('Division by zero');
 if Abs(B.Re)>=Abs(B.Im) then begin R:=B.Im/B.Re; D:=B.Re+B.Im*R; Result:=CV((A.Re+A.Im*R)/D,(A.Im-A.Re*R)/D) end
 else begin R:=B.Re/B.Im; D:=B.Im+B.Re*R; Result:=CV((A.Re*R+A.Im)/D,(A.Im*R-A.Re)/D) end;
end;
function CAbs(const A:TComplexValue):Double;
begin Result:=Hypot(A.Re,A.Im) end;
function CSqrt(const A:TComplexValue):TComplexValue;
var R,T:Double;
begin
 R:=CAbs(A); if R=0 then Exit(CV(0)); T:=Sqrt(0.5*R+0.5*Abs(A.Re));
 if A.Re>=0 then Result:=CV(T,A.Im/(2*T)) else begin R:=T; if A.Im<0 then R:=-R; Result:=CV(A.Im/(2*R),R) end;
end;
function CPower(const A,B:TComplexValue):TComplexValue;
var R,Theta,Size,Angle:Double;
begin
 R:=CAbs(A); if R=0 then begin if (B.Im=0) and (B.Re=0) then Exit(CV(1)); if (B.Im=0) and (B.Re>0) then Exit(CV(0)); raise Exception.Create('Undefined complex power of zero') end;
 Theta:=ArcTan2(A.Im,A.Re); Size:=Exp(B.Re*Ln(R)-B.Im*Theta); Angle:=B.Im*Ln(R)+B.Re*Theta;
 Result:=CV(Size*Cos(Angle),Size*Sin(Angle));
end;
end.
