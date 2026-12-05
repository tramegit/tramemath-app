unit SymmetricEigen;
{$mode objfpc}{$H+}
interface
type TRealArray=array of Double;
const MaxEigenOrder=256;
// Row-major real symmetric A*x=lambda*B*x. Empty B means identity.
// No matrix inversion or external numerical runtime is used.
// Generalized symmetric-definite reduction:
// https://netlib.org/lapack/lug/node54.html (original Pascal implementation).
procedure SolveSymmetricEigen(const A,B:TRealArray; N:Integer;
  out Values,Vectors:TRealArray);
implementation
uses SysUtils,Math;
procedure SolveSymmetricEigen(const A,B:TRealArray; N:Integer;
  out Values,Vectors:TRealArray);
const Eps=2.220446049250313e-16;
var L,C,T,Q,Scale:TRealArray; I,J,K,P,R,Sweep,Pick:Integer;
    Sum,Norm,Off,Threshold,AP,AR,Cosine,Sine,Tangent,Tau,Delta,Temp:Double;
    Done:Boolean;
 procedure CheckSymmetric(const M:TRealArray; const Name:string);
 var X,Y:Integer; Magnitude:Double;
 begin
 if Length(M)<>N*N then raise Exception.Create('Invalid '+Name+' matrix size');
 Magnitude:=0;
 for X:=0 to High(M) do begin
 if IsNan(M[X]) or IsInfinite(M[X]) then raise Exception.Create('eig requires finite matrices');
 Magnitude:=Max(Magnitude,Abs(M[X]));
 end;
 for X:=0 to N-1 do for Y:=X+1 to N-1 do
 if (Magnitude>0) and (Abs(M[X*N+Y]/Magnitude-M[Y*N+X]/Magnitude)>64*Eps*N) then
 raise Exception.Create('eig supports real symmetric matrices only ('+Name+').');
 end;
begin
 if (N<1) or (N>MaxEigenOrder) then raise Exception.Create('eig supports square matrices of order 1 to '+IntToStr(MaxEigenOrder)+'.');
 CheckSymmetric(A,'A'); if Length(B)>0 then CheckSymmetric(B,'B');
 SetLength(Scale,N); SetLength(L,N*N); SetLength(T,N*N); SetLength(C,N*N); SetLength(Q,N*N);
 for I:=0 to N-1 do begin
 if Length(B)=0 then Scale[I]:=1 else begin
 if B[I*N+I]<=0 then raise Exception.Create('eig requires B to be positive definite.');
 Scale[I]:=Sqrt(B[I*N+I]);
 end;
 end;
 // Diagonal equilibration followed by Cholesky B=S*L*L^T*S.
 for I:=0 to N-1 do for J:=0 to I do begin
 if Length(B)=0 then begin if I=J then Sum:=1 else Sum:=0 end
 else Sum:=B[I*N+J]/Scale[I]/Scale[J];
 for K:=0 to J-1 do Sum-=L[I*N+K]*L[J*N+K];
 if I=J then begin
 if Sum<=64*Eps then raise Exception.Create('eig requires a numerically positive definite B.');
 L[I*N+J]:=Sqrt(Sum);
 end else L[I*N+J]:=Sum/L[J*N+J];
 end;
 // Triangular solves form C=L^-1*S^-1*A*S^-1*L^-T.
 for I:=0 to N-1 do for J:=0 to N-1 do begin
 Sum:=A[I*N+J]/Scale[I]/Scale[J];
 for K:=0 to I-1 do Sum-=L[I*N+K]*T[K*N+J];
 T[I*N+J]:=Sum/L[I*N+I];
 end;
 for I:=0 to N-1 do for J:=0 to N-1 do begin
 Sum:=T[I*N+J]; for K:=0 to J-1 do Sum-=C[I*N+K]*L[J*N+K];
 C[I*N+J]:=Sum/L[J*N+J];
 end;
 Norm:=0;
 for I:=0 to N-1 do begin Q[I*N+I]:=1; for J:=I to N-1 do begin
 Temp:=0.5*C[I*N+J]+0.5*C[J*N+I]; C[I*N+J]:=Temp; C[J*N+I]:=Temp;
 if IsNan(Temp) or IsInfinite(Temp) then raise Exception.Create('eig matrix scaling overflow.');
 Norm:=Max(Norm,Abs(Temp)); end end;
 if Norm>0 then for I:=0 to High(C) do C[I]/=Norm;
 // Cyclic Jacobi rotations preserve symmetry and orthogonal eigenvectors.
 Done:=False;
 for Sweep:=0 to 79 do begin
 Off:=0; for P:=0 to N-1 do for R:=P+1 to N-1 do Off:=Max(Off,Abs(C[P*N+R]));
 if Off<=8*Eps then begin Done:=True; Break end;
 if Sweep<4 then Threshold:=Off*0.1 else Threshold:=Eps;
 for P:=0 to N-1 do for R:=P+1 to N-1 do begin
 Temp:=C[P*N+R]; if Abs(Temp)<=Threshold then Continue;
 Delta:=C[R*N+R]-C[P*N+P]; Tau:=Delta/(2*Temp);
 if Abs(Tau)>1e150 then Tangent:=Temp/Delta
 else begin Tangent:=1/(Abs(Tau)+Sqrt(1+Sqr(Tau))); if Tau<0 then Tangent:=-Tangent end;
 Cosine:=1/Sqrt(1+Sqr(Tangent)); Sine:=Tangent*Cosine;
 C[P*N+P]-=Tangent*Temp; C[R*N+R]+=Tangent*Temp; C[P*N+R]:=0; C[R*N+P]:=0;
 for K:=0 to N-1 do if (K<>P) and (K<>R) then begin
 AP:=C[K*N+P]; AR:=C[K*N+R]; C[K*N+P]:=Cosine*AP-Sine*AR; C[P*N+K]:=C[K*N+P];
 C[K*N+R]:=Sine*AP+Cosine*AR; C[R*N+K]:=C[K*N+R];
 end;
 for K:=0 to N-1 do begin AP:=Q[K*N+P]; AR:=Q[K*N+R]; Q[K*N+P]:=Cosine*AP-Sine*AR; Q[K*N+R]:=Sine*AP+Cosine*AR end;
 end;
 end;
 if not Done then raise Exception.Create('eig did not converge within 80 sweeps.');
 SetLength(Values,N); SetLength(Vectors,N*N);
 for J:=0 to N-1 do begin
 Values[J]:=C[J*N+J]*Norm;
 for I:=N-1 downto 0 do begin
 Sum:=Q[I*N+J]; for K:=I+1 to N-1 do Sum-=L[K*N+I]*Vectors[K*N+J];
 Vectors[I*N+J]:=Sum/L[I*N+I];
 end;
 for I:=0 to N-1 do Vectors[I*N+J]/=Scale[I];
 end;
 // Ascending eigenpairs; eigenvectors always move with their eigenvalues.
 for I:=0 to N-2 do begin Pick:=I; for J:=I+1 to N-1 do if Values[J]<Values[Pick] then Pick:=J;
 if Pick<>I then begin Temp:=Values[I]; Values[I]:=Values[Pick]; Values[Pick]:=Temp;
 for K:=0 to N-1 do begin Temp:=Vectors[K*N+I]; Vectors[K*N+I]:=Vectors[K*N+Pick]; Vectors[K*N+Pick]:=Temp end end;
 end;
 for J:=0 to N-1 do begin Pick:=0; for I:=1 to N-1 do if Abs(Vectors[I*N+J])>Abs(Vectors[Pick*N+J]) then Pick:=I;
 if Vectors[Pick*N+J]<0 then for I:=0 to N-1 do Vectors[I*N+J]:=-Vectors[I*N+J];
 end;
end;
end.
