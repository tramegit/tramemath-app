unit EngineeringLinear;
{$mode objfpc}{$H+}
interface
uses SysUtils,Math;
type TDoubles=array of Double; TInts=array of LongInt;
procedure FactorLU(var A:TDoubles; M,N:LongInt; out P:TInts; out Info:LongInt);
function SolveReal(const A,B:TDoubles; M,N,NRhs:LongInt):TDoubles;
function ReciprocalCondition(const A:TDoubles; N:LongInt):Double;
function SingularValues(const A:TDoubles; M,N:LongInt):TDoubles;
function Cholesky(const A:TDoubles; N:LongInt):TDoubles;
procedure QRFactor(const A:TDoubles; M,N:LongInt; out Q,R:TDoubles);
implementation
// LAPACK column-major arrays, LP64 Fortran ABI.
procedure dgetrf_(var M,N:LongInt; A:PDouble; var LDA:LongInt; P:PLongInt; var Info:LongInt); cdecl; external 'libopenblas.dll' name 'dgetrf_';
procedure dgetrs_(Trans:PChar; var N,NRhs:LongInt; A:PDouble; var LDA:LongInt; P:PLongInt; B:PDouble; var LDB,Info:LongInt); cdecl; external 'libopenblas.dll' name 'dgetrs_';
procedure dgecon_(Norm:PChar; var N:LongInt; A:PDouble; var LDA:LongInt; var ANorm,RCond:Double; Work:PDouble; IWork:PLongInt; var Info:LongInt); cdecl; external 'libopenblas.dll' name 'dgecon_';
procedure dgelss_(var M,N,NRhs:LongInt; A:PDouble; var LDA:LongInt; B:PDouble; var LDB:LongInt; S:PDouble; var RCond:Double; var Rank:LongInt; Work:PDouble; var LWork,Info:LongInt); cdecl; external 'libopenblas.dll' name 'dgelss_';
procedure dgesvd_(JobU,JobVT:PChar; var M,N:LongInt; A:PDouble; var LDA:LongInt; S,U:PDouble; var LDU:LongInt; VT:PDouble; var LDVT:LongInt; Work:PDouble; var LWork,Info:LongInt); cdecl; external 'libopenblas.dll' name 'dgesvd_';
procedure dpotrf_(Uplo:PChar; var N:LongInt; A:PDouble; var LDA,Info:LongInt); cdecl; external 'libopenblas.dll' name 'dpotrf_';
procedure dgeqrf_(var M,N:LongInt; A:PDouble; var LDA:LongInt; Tau,Work:PDouble; var LWork,Info:LongInt); cdecl; external 'libopenblas.dll' name 'dgeqrf_';
procedure dorgqr_(var M,N,K:LongInt; A:PDouble; var LDA:LongInt; Tau,Work:PDouble; var LWork,Info:LongInt); cdecl; external 'libopenblas.dll' name 'dorgqr_';
procedure Check(Info:LongInt; const Op:string);
begin if Info<>0 then raise Exception.CreateFmt('%s failed (LAPACK info=%d)',[Op,Info]) end;
procedure FactorLU(var A:TDoubles; M,N:LongInt; out P:TInts; out Info:LongInt);
begin SetLength(P,Min(M,N)); dgetrf_(M,N,@A[0],M,@P[0],Info); if Info<0 then Check(Info,'LU') end;
function ReciprocalCondition(const A:TDoubles; N:LongInt):Double;
var C,W:TDoubles; P,IW:TInts; Info,I,J:LongInt; S,Norm:Double;
begin
 C:=Copy(A); Norm:=0;
 for J:=0 to N-1 do begin S:=0; for I:=0 to N-1 do S+=Abs(A[J*N+I]); Norm:=Max(Norm,S) end;
 FactorLU(C,N,N,P,Info); if Info>0 then Exit(0);
 SetLength(W,4*N); SetLength(IW,N);
 dgecon_('1',N,@C[0],N,Norm,Result,@W[0],@IW[0],Info); Check(Info,'rcond')
end;
function SolveReal(const A,B:TDoubles; M,N,NRhs:LongInt):TDoubles;
var C,D,S,W:TDoubles; P:TInts; Info,LDB,LW,Rank,I,J:LongInt; Query,RC:Double;
begin
 if (M=0) or (N=0) or (NRhs=0) then raise Exception.Create('Empty linear system');
 C:=Copy(A);
 if M=N then begin
  FactorLU(C,N,N,P,Info);
  if (Info=0) and (ReciprocalCondition(A,N)>2.220446049250313e-16) then begin
   Result:=Copy(B); dgetrs_('N',N,NRhs,@C[0],N,@P[0],@Result[0],N,Info); Check(Info,'solve'); Exit
  end
 end;
 // SVD least-squares/minimum-norm solution for rectangular/rank-deficient systems.
 C:=Copy(A); LDB:=Max(M,N); SetLength(D,LDB*NRhs);
 for J:=0 to NRhs-1 do for I:=0 to M-1 do D[J*LDB+I]:=B[J*M+I];
 SetLength(S,Min(M,N)); RC:=-1; LW:=-1;
 dgelss_(M,N,NRhs,@C[0],M,@D[0],LDB,@S[0],RC,Rank,@Query,LW,Info); Check(Info,'least squares workspace');
 LW:=Max(1,Ceil(Query)); SetLength(W,LW);
 dgelss_(M,N,NRhs,@C[0],M,@D[0],LDB,@S[0],RC,Rank,@W[0],LW,Info); Check(Info,'least squares');
 SetLength(Result,N*NRhs); for J:=0 to NRhs-1 do for I:=0 to N-1 do Result[J*N+I]:=D[J*LDB+I]
end;
function SingularValues(const A:TDoubles; M,N:LongInt):TDoubles;
var C,W:TDoubles; One,LW,Info:LongInt; Query,Dummy:Double;
begin
 C:=Copy(A); SetLength(Result,Min(M,N)); One:=1; LW:=-1;
 dgesvd_('N','N',M,N,@C[0],M,@Result[0],@Dummy,One,@Dummy,One,@Query,LW,Info); Check(Info,'SVD workspace');
 LW:=Max(1,Ceil(Query)); SetLength(W,LW);
 dgesvd_('N','N',M,N,@C[0],M,@Result[0],@Dummy,One,@Dummy,One,@W[0],LW,Info); Check(Info,'SVD')
end;
function Cholesky(const A:TDoubles; N:LongInt):TDoubles;
var I,J,Info:LongInt;
begin Result:=Copy(A); dpotrf_('U',N,@Result[0],N,Info); Check(Info,'Cholesky (positive definite matrix required)');
 for J:=0 to N-1 do for I:=J+1 to N-1 do Result[J*N+I]:=0 end;
procedure QRFactor(const A:TDoubles; M,N:LongInt; out Q,R:TDoubles);
var C,Tau,W:TDoubles; K,LW,Info,I,J:LongInt; Query:Double;
begin
 K:=Min(M,N); C:=Copy(A); SetLength(Tau,K); LW:=-1;
 dgeqrf_(M,N,@C[0],M,@Tau[0],@Query,LW,Info); Check(Info,'QR workspace');
 LW:=Max(1,Ceil(Query)); SetLength(W,LW);
 dgeqrf_(M,N,@C[0],M,@Tau[0],@W[0],LW,Info); Check(Info,'QR');
 SetLength(R,M*N); for J:=0 to N-1 do for I:=0 to Min(J,K-1) do R[J*M+I]:=C[J*M+I];
 SetLength(Q,M*M); for J:=0 to K-1 do for I:=0 to M-1 do Q[J*M+I]:=C[J*M+I];
 LW:=-1; dorgqr_(M,M,K,@Q[0],M,@Tau[0],@Query,LW,Info); Check(Info,'Q workspace');
 LW:=Max(1,Ceil(Query)); SetLength(W,LW);
 dorgqr_(M,M,K,@Q[0],M,@Tau[0],@W[0],LW,Info); Check(Info,'Q')
end;
end.
