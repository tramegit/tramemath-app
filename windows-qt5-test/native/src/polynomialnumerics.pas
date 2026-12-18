unit PolynomialNumerics;
{$mode objfpc}{$H+}
interface
uses ComplexValues,SymmetricEigen;
const MaxPolynomialDegree=64;
function PolynomialFit(const X,Y:TRealArray; Degree:Integer):TRealArray;
function PolynomialValue(const P:TComplexArray; const X:TComplexValue):TComplexValue;
function PolynomialRoots(const P:TComplexArray):TComplexArray;
implementation
uses Math,SysUtils;
function PolynomialValue(const P:TComplexArray; const X:TComplexValue):TComplexValue;
var I:Integer;
begin Result:=CV(0); for I:=0 to High(P) do Result:=CAdd(CMul(Result,X),P[I]) end;
function PolynomialFit(const X,Y:TRealArray; Degree:Integer):TRealArray;
var A,B,C:TRealArray; N,M,I,J,K,R:Integer; Center,Scale,Norm,Alpha,Dot,Tau,Total,PowerX:Double;
begin
 N:=Length(X); M:=Degree+1;
 if (Length(Y)<>N) or (N=0) or (Degree<0) or (Degree>MaxPolynomialDegree) then raise Exception.Create('polyfit requires equal non-empty vectors and degree 0 to 64.');
 if Degree>=N then raise Exception.Create('polyfit degree must be smaller than the number of samples.');
 if N*M>1048576 then raise Exception.Create('polyfit design matrix is too large.');
 Center:=X[0]; for I:=1 to N-1 do Center+= (X[I]-Center)/(I+1);
 Scale:=0; for I:=0 to N-1 do Scale:=Max(Scale,Abs(X[I]-Center)); if Scale=0 then Scale:=1;
 SetLength(A,N*M); B:=Copy(Y); SetLength(C,M);
 for I:=0 to N-1 do begin PowerX:=1; for J:=M-1 downto 0 do begin A[I*M+J]:=PowerX; PowerX*=((X[I]-Center)/Scale) end end;
 // Householder QR of a centred/scaled Vandermonde matrix (no normal equations).
 for K:=0 to M-1 do begin
 Norm:=0; for I:=K to N-1 do Norm:=Hypot(Norm,A[I*M+K]);
 if Norm<=64*2.220446049250313e-16*N then raise Exception.Create('polyfit is rank deficient or ill-conditioned. Reduce the degree or use distinct x values.');
 Alpha:=-Norm; if A[K*M+K]<0 then Alpha:=Norm;
 A[K*M+K]-=Alpha; Total:=0; for I:=K to N-1 do Total+=Sqr(A[I*M+K]); Tau:=2/Total;
 for J:=K+1 to M-1 do begin Dot:=0; for I:=K to N-1 do Dot+=A[I*M+K]*A[I*M+J]; Dot*=Tau; for I:=K to N-1 do A[I*M+J]-=Dot*A[I*M+K] end;
 Dot:=0; for I:=K to N-1 do Dot+=A[I*M+K]*B[I]; Dot*=Tau; for I:=K to N-1 do B[I]-=Dot*A[I*M+K];
 A[K*M+K]:=Alpha;
 end;
 for I:=M-1 downto 0 do begin Dot:=B[I]; for J:=I+1 to M-1 do Dot-=A[I*M+J]*C[J]; C[I]:=Dot/A[I*M+I] end;
 // Compose with (x-Center)/Scale to return coefficients in the original x.
 Result:=nil; SetLength(Result,1); Result[0]:=C[0];
 for K:=1 to Degree do begin
 B:=Copy(Result); SetLength(Result,Length(B)+1); for I:=0 to High(Result) do Result[I]:=0;
 for R:=0 to High(B) do begin Result[R]+=B[R]/Scale; Result[R+1]-=B[R]*Center/Scale end;
 Result[High(Result)]+=C[K];
 end;
end;
function PolynomialRoots(const P:TComplexArray):TComplexArray;
var Coeff,Roots,Next,Recovered:TComplexArray; First,Last,N,I,J,K,Iteration,Pass,Used,ZeroCount:Integer;
    LogScale,Scale,Lead,Term,Radius,Bound,Residual,MaxError:Double; Z,F,D,Correction,Sum,Delta,T:TComplexValue; Done,AllReal:Boolean;
begin
 Result:=nil; First:=0; Last:=High(P);
 while (First<=Last) and (CAbs(P[First])=0) do Inc(First);
 if First>Last then Exit;
 ZeroCount:=0; while (Last>First) and (CAbs(P[Last])=0) do begin Dec(Last); Inc(ZeroCount) end;
 N:=Last-First; if N>MaxPolynomialDegree then raise Exception.Create('roots degree limit is 64.');
 if N=0 then begin SetLength(Result,ZeroCount); Exit end;
 Lead:=CAbs(P[First]); LogScale:=-Infinity;
 for I:=1 to N do if CAbs(P[First+I])>0 then LogScale:=Max(LogScale,(Ln(CAbs(P[First+I]))-Ln(Lead))/I);
 if IsInfinite(LogScale) then LogScale:=0; Scale:=Exp(LogScale);
 if IsNan(Scale) or IsInfinite(Scale) or (Scale=0) then raise Exception.Create('roots coefficient scaling exceeds floating-point range.');
 SetLength(Coeff,N+1); Coeff[0]:=CV(1); AllReal:=True;
 for I:=0 to High(P) do AllReal:=AllReal and (P[I].Im=0);
 for I:=1 to N do begin
 Term:=CAbs(P[First+I]); if Term=0 then Coeff[I]:=CV(0)
 else begin Term:=Exp(Ln(Term)-Ln(Lead)-I*LogScale); T:=CDiv(CDiv(P[First+I],CV(CAbs(P[First+I]))),CDiv(P[First],CV(Lead))); Coeff[I]:=CMul(T,CV(Term)) end;
 end;
 if N=1 then begin SetLength(Result,1+ZeroCount); Result[0]:=CMul(Coeff[1],CV(-Scale)); Exit end;
 if N=2 then begin
 Delta:=CSqrt(CSub(CMul(Coeff[1],Coeff[1]),CMul(CV(4),Coeff[2])));
 T:=CAdd(Coeff[1],Delta); if CAbs(CSub(Coeff[1],Delta))>CAbs(T) then T:=CSub(Coeff[1],Delta);
 T:=CMul(T,CV(-0.5)); SetLength(Result,2+ZeroCount);
 Result[0]:=CMul(T,CV(Scale)); if CAbs(T)=0 then Result[1]:=CV(0) else Result[1]:=CMul(CDiv(Coeff[2],T),CV(Scale)); Exit;
 end;
 // Simultaneous Aberth corrections keep distinct roots apart; verify Vieta
 // reconstruction as well as residuals before accepting the result.
 SetLength(Roots,N); SetLength(Next,N); Done:=False;
 for Pass:=0 to 3 do begin
 Radius:=1.2+Pass*0.25;
 for I:=0 to N-1 do begin Term:=2*Pi*(I+0.37+Pass*0.13)/N; Roots[I]:=CV(Radius*Cos(Term),Radius*Sin(Term)) end;
 for Iteration:=0 to 1999 do begin
 Done:=True;
 for I:=0 to N-1 do begin
 Z:=Roots[I]; F:=Coeff[0]; D:=CV(0); Bound:=CAbs(F);
 for J:=1 to N do begin D:=CAdd(CMul(D,Z),F); F:=CAdd(CMul(F,Z),Coeff[J]); Bound:=Bound*CAbs(Z)+CAbs(Coeff[J]) end;
 Residual:=CAbs(F)/Max(Bound,1e-300);
 if Residual<2e-14 then begin Next[I]:=Z; Continue end;
 Done:=False;
 if CAbs(D)<1e-280 then begin Next[I]:=CAdd(Z,CV(1e-8*(I+1),1e-8)); Continue end;
 Correction:=CDiv(F,D); Sum:=CV(0);
 for J:=0 to N-1 do if I<>J then begin Delta:=CSub(Z,Roots[J]); if CAbs(Delta)<1e-280 then Delta:=CV(1e-15,1e-15); Sum:=CAdd(Sum,CDiv(CV(1),Delta)) end;
 Delta:=CSub(CV(1),CMul(Correction,Sum)); if CAbs(Delta)>1e-280 then Correction:=CDiv(Correction,Delta);
 Next[I]:=CSub(Z,Correction);
 end;
 Roots:=Copy(Next);
 if Done then Break;
 end;
 if Done then begin
 SetLength(Recovered,1); Recovered[0]:=CV(1);
 for I:=0 to N-1 do begin Used:=Length(Recovered); SetLength(Recovered,Used+1); for J:=Used downto 1 do Recovered[J]:=CSub(Recovered[J],CMul(Roots[I],Recovered[J-1])) end;
 MaxError:=0; for I:=0 to N do MaxError:=Max(MaxError,CAbs(CSub(Recovered[I],Coeff[I])));
 Done:=MaxError<1e-7;
 end;
 if Done then Break;
 end;
 if not Done then raise Exception.Create('roots did not converge reliably. Scale the polynomial or reduce its degree.');
 SetLength(Result,N+ZeroCount);
 for I:=0 to N-1 do begin Result[I]:=CMul(Roots[I],CV(Scale));
 if AllReal and (Abs(Result[I].Im)<1e-11*Abs(Result[I].Re)) then Result[I].Im:=0;
 end;
 for I:=0 to High(Result)-1 do for K:=I+1 to High(Result) do
 if (Result[K].Re<Result[I].Re) or ((Result[K].Re=Result[I].Re) and (Result[K].Im<Result[I].Im)) then begin T:=Result[I]; Result[I]:=Result[K]; Result[K]:=T end;
end;
end.
