program TestPolynomials;
{$mode objfpc}{$H+}
uses Classes,SysUtils,Math,CalcCore,CalcProgram,CalcDoc;
var E:TCalcEngine; P:TCalcProgram; L,O:TStringList; Q,R:TQuantity; I,J,Tests:Integer; S:string;
procedure Check(B:Boolean; const Name:string);
begin Inc(Tests); if not B then raise Exception.Create('FAILED: '+Name) end;
procedure Value(const X,Y:string; Tolerance:Double=1e-9);
var A,B:TQuantity; K:Integer;
begin
 A:=E.Eval(X); B:=E.Eval(Y); Check(A.IsVector=B.IsVector,X+' shape'); Check(Compatible(A,B),X+' units');
 if A.IsVector then begin Check((A.Rows=B.Rows) and (A.Cols=B.Cols),X+' dimensions'); for K:=0 to High(A.Items) do Check(Hypot(A.Items[K].V-B.Items[K].V,A.Items[K].Im-B.Items[K].Im)<=Tolerance*Max(1,Hypot(B.Items[K].V,B.Items[K].Im)),X+' element '+IntToStr(K)) end
 else Check(Hypot(A.V-B.V,A.Im-B.Im)<=Tolerance*Max(1,Hypot(B.V,B.Im)),X+' value');
end;
procedure Reject(const X:string);
var Failed:Boolean;
begin Failed:=False; try E.Eval(X) except Failed:=True end; Check(Failed,'reject '+X) end;
procedure Run(const Source:string);
begin L.Text:=StringReplace(Source,'|',#10,[rfReplaceAll]); O.Free; O:=nil; O:=P.Execute(L) end;
procedure RootResidual(const Coeff:string; Count:Integer; Limit:Double=1e-8);
begin E.Statement('coeffs='+Coeff); E.Statement('rr=roots(coeffs)'); Q:=E.Eval('rr'); Check((Q.Rows=Count) and (Q.Cols=1),'root count '+Coeff); Q:=E.Eval('norm(polyval(coeffs,rr))'); Check(Q.V<Limit,'root residual '+Coeff) end;
begin
 E:=TCalcEngine.Create; P:=TCalcProgram.Create(E,False); L:=TStringList.Create; O:=nil;
 try
 Value('complex(1,2)','1+2i'); Value('(1+2i)*(1-2i)','5'); Value('(1+2i)/(1-2i)','-0.6+0.8i'); Value('sqrt(-1)','1i');
 Value('real([1+2i 3-4i])','[1 3]'); Value('imag([1+2i 3-4i])','[2 -4]'); Value('abs(3+4i)','5'); Value('conj(1+2i)','1-2i');
 E.Statement('i=17'); Value('2i','complex(0,2)'); Value('i','17');
 Value('[1+2i 3-4i]''','[1-2i;3+4i]'); Value('[1+2i 3-4i].''','[1+2i;3-4i]');
 Value('polyval([1 -3 2],[0 1 2 3])','[2 0 0 2]'); Value('polyval([1 0 1],[1i;-1i])','[0;0]');
 Value('polyval([1 2]*kN,2)','4kN'); Value('polyval([1 2],[1 2;3 4])','[3 4;5 6]'); Value('polyvalm([1 0 1],[1 2;0 1])','[2 4;0 2]');
 Value('polyval([],3)','0'); Value('polyval([2],[])','[]'); Reject('polyval([1 2],1m)'); Reject('polyval([1 2;3 4],2)');
 Value('polyder([1 2 3])','[2 2]'); Value('polyder([2])','[0]'); Value('polyint([2 2],3)','[1 2 3]');
 Value('conv([1 -1],[1 1])','[1 0 -1]'); Value('poly([1 -1])','[1 0 -1]'); Value('poly([1i -1i])','[1 0 1]');
 Value('compan([1 -3 2])','[3 -2;1 0]'); Reject('compan([0 1])'); Reject('deconv([1 2],[0 1])');
 Run('[quotient,remainder]=deconv([1 0 -1],[1 -1]);'); Value('quotient','[1 1]'); Value('remainder','[0 0 0]');
 Run('[quotient,remainder]=deconv([1 2],[1 0 1]);'); Value('quotient','[0]'); Value('remainder','[1 2]');
 Value('norm([3 4])','5'); Value('norm([3i 4])','5'); Value('norm([3 4],1)','7'); Value('norm([3 0;0 4])','4');
 Value('norm([3 4]*kN)','5kN'); Value('norm([])','0');
 E.Statement('xx=[0 1 2 3 4 5]'); E.Statement('yy=[1 2.2 2.8 3.6 5.1 7.9]');
 // Independent coefficients/residuals checked against GNU Octave 8.4.0.
 Value('polyfit(xx,yy,1)','[1.257142857142857 0.6238095238095244]');
 Value('polyfit(xx,yy,2)','[0.2071428571428575 0.2214285714285698 1.314285714285716]');
 E.Statement('fit=polyfit(xx,yy,2)'); Value('norm(yy-polyval(fit,xx))','0.8211490207542815');
 Value('polyfit(xx'',yy'',2)','fit'); Value('polyfit(xx,yy*kN,2)','fit*kN');
 E.Statement('fit5=polyfit(xx,yy,5)');
 Value('fit5','[0.003333333333333187 -0.0458333333333309 0.3249999999999859 -1.004166666666631 1.921666666666628 1.000000000000012]');
 Q:=E.Eval('norm(yy-polyval(fit5,xx))'); Check(Q.V<1e-10,'degree-five interpolation residual');
 Reject('polyfit(xx,yy,6)'); Reject('polyfit(xx,yy(1:4),2)'); Reject('polyfit([1 1 1],[1 2 3],1)'); Reject('polyfit(xx*m,yy,2)');
 RootResidual('[1 -6 11 -6]',3); E.Statement('rr=sort(real(rr))'); Value('rr','[1;2;3]');
 RootResidual('[1 0 1]',2); Value('poly(rr)','[1 0 1]');
 RootResidual('[0 0 1 -3 2 0 0]',4); Value('poly(rr)','[1 -3 2 0 0]');
 RootResidual('[1 -4 6 -4 1]',4,1e-7);
 RootResidual('[1 0 0 0 0 0 0 0 0 0 0 0 -1]',12);
 RootResidual('fit5',5,1e-7);
 // Match all fitted-polynomial roots to an independent Octave spectrum.
 E.Statement('expected=complex([5.0804580621296 5.0804580621296 2.002881715214121 2.002881715214121 -0.4166795546875762],[4.663959549583979 -4.663959549583979 3.335510685290973 -3.335510685290973 0])');
 Q:=E.Eval('rr'); R:=E.Eval('expected');
 for I:=0 to High(Q.Items) do begin J:=0; while (J<Length(R.Items)) and (Hypot(Q.Items[I].V-R.Items[J].V,Q.Items[I].Im-R.Items[J].Im)>1e-7) do Inc(J); Check(J<Length(R.Items),'root matches Octave '+IntToStr(I)) end;
 Q:=E.Eval('roots([1 0 1e-24])'); Check((Abs(Q.Items[0].V)<1e-25) and (Abs(Abs(Q.Items[0].Im)/1e-12-1)<1e-12),'small complex roots retain imaginary part');
 Q:=E.Eval('roots([1 0 -1e24])'); Check(Abs(Abs(Q.Items[0].V)/1e12-1)<1e-12,'large root scaling');
 RootResidual('[1 -1i]',1); Value('rr','[1i]');
 Value('roots([2])','zeros(0,1)'); Value('roots([0 0])','zeros(0,1)'); Reject('roots(zeros(2))');
 Reject('1i>0'); Reject('1i&&1'); Reject('1i||0'); Reject('1&&1i'); Reject('linspace(1i,2,3)'); Reject('atan2(1i,1)'); Reject('sin(1i)'); Reject('sort([1i 2])'); Reject('eig([1i 0;0 1])'); Reject('norm([1i 0;0 1])');
 E.DecimalPlaces:=3; S:=E.Statement('value=complex(1.23456,2.34567) % m % Complex quantity'); Check(Pos('1.235 + 2.346*i',S)>0,'complex decimal formatting'); Check(Pos('Complex quantity',S)>0,'complex descriptions');
 Run('polyout([1.23456 2.34567],"x");'); Check(Pos('y = 1.235*x + 2.346',O.Text)>0,'polynomial formula follows document decimals');
 E.DecimalPlaces:=-1;
 Run('pp=[1 -2 1];|polyout(pp,"x");'); Check(Pos('y = 1*x^2 - 2*x + 1',O.Text)>0,'editable polynomial formula command');
 S:=BuildDocument('>>'+#10+'r=roots([1 0 1]) % Complex roots'+#10+'polyout([1 0 1],"x");'+#10+'<<',ExpandFileName('/tmp/poly-test.calc'));
 Check(Pos('Complex roots',S)>0,'complex roots render with description');
 WriteLn(Tests,' polynomial, complex-root, QR-fit, unit and rendering checks passed.');
 finally O.Free; L.Free; P.Free; E.Free end;
end.
