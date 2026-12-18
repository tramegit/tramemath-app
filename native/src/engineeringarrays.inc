// Real-valued dense LAPACK operations and Octave-shaped array functions.
function EngineeringBuiltin(const Name:string; const Args:TQuantities; Count:Integer; out Output:TQuantities):Boolean;
var A,B,V,X,Y,U,Q:TQuantity; D,F,L,H:TDoubles; P:TInts;
 R,C,N,I,J,K,T,Info,Dim,Groups,Terms,Offset,Start,Stride,SizeOut:Integer;
 Tol,S,Mean,Delta,Z,Prob,Posn:Double; Order:TIndexList; RA,RB,EV,EVectors:TRealArray; Mode:string;
 procedure Arity(Low,High:Integer);
 begin if (Length(Args)<Low) or (Length(Args)>High) then raise Exception.Create(Name+' received an invalid number of arguments') end;
 procedure Store(const Value:TQuantity);
 begin SetLength(Output,1); Output[0]:=Value end;
 procedure RealMatrix;
 begin A:=Args[0]; RequireReal(A); R:=Rows(A); C:=Cols(A); if (R=0) or (C=0) then raise Exception.Create(Name+' requires a nonempty matrix'); D:=ColumnData(A) end;
 procedure Square;
 begin RealMatrix; if R<>C then raise Exception.Create(Name+' requires a square matrix') end;
 procedure VectorOnly(const Value:TQuantity);
 begin if (Rows(Value)>1) and (Cols(Value)>1) then raise Exception.Create(Name+' requires a vector') end;
begin
 Result:=True; Output:=nil;
 if not AnsiMatchStr(Name,['min','max','det','rank','rcond','chol','lu','qr','reshape','find','diff','cumsum','trapz','cumtrapz','interp1','std','var','median','prctile','speye','sparse','full','spdiags','eigs']) then Exit(False);
 if (Count<>1) and not AnsiMatchStr(Name,['min','max','lu','qr','find','eigs']) then raise Exception.Create(Name+' does not support these outputs');
 for I:=0 to High(Args) do if not ((Name='eigs') and Args[I].IsText) then RequireNumeric(Args[I]);
 case Name of
 'min','max':begin
  Arity(1,3); A:=Args[0]; RequireReal(A); R:=Rows(A); C:=Cols(A);
  if (Length(Args)=2) and (EntryCount(Args[1])<>0) then begin
   if Count<>1 then raise Exception.Create('Elementwise min/max returns one output');
   B:=Args[1]; RequireReal(B);
   if ((R<>Rows(B)) and (R<>1) and (Rows(B)<>1)) or ((C<>Cols(B)) and (C<>1) and (Cols(B)<>1)) then raise Exception.Create('min/max array dimensions must agree');
   if R=1 then R:=Rows(B); if C=1 then C:=Cols(B); V:=ArrayValue(R,C);
   for I:=0 to R-1 do for J:=0 to C-1 do begin
    Q:=Element(A,(I mod Rows(A))*Cols(A)+J mod Cols(A)); U:=Element(B,(I mod Rows(B))*Cols(B)+J mod Cols(B)); AlignZeroDimensions(Q,U);
    if not Compatible(Q,U) then raise Exception.Create('min/max requires compatible dimensions');
    if ((Name='min') and (U.V<Q.V)) or ((Name='max') and (U.V>Q.V)) then Q:=U; V.Items[I*C+J]:=Q
   end;
   NormalizeArray(V); if (R=1) and (C=1) then V:=V.Items[0]; Store(V); Exit
  end;
  Dim:=1; if R=1 then Dim:=2;
  if Length(Args)=3 then begin if EntryCount(Args[1])<>0 then raise Exception.Create('Use min/max(A,[],dim)'); Dim:=IntegerArgument(Args[2],Name,1,2) end;
  if EntryCount(A)=0 then begin Store(A); if Count=2 then begin SetLength(Output,2); Output[1]:=A end; Exit end;
  if Dim=1 then begin Groups:=C; Terms:=R; Stride:=C; V:=ArrayValue(1,C) end else begin Groups:=R; Terms:=C; Stride:=1; V:=ArrayValue(R,1) end;
  X:=ArrayValue(Rows(V),Cols(V)); V.D:=A.D; V.IsLogical:=A.IsLogical;
  for I:=0 to Groups-1 do begin
   if Dim=1 then Start:=I else Start:=I*C;
   Q:=Element(A,Start); K:=1;
   for J:=1 to Terms-1 do begin U:=Element(A,Start+J*Stride); if ((Name='min') and (U.V<Q.V)) or ((Name='max') and (U.V>Q.V)) then begin Q:=U; K:=J+1 end end;
   V.Items[I]:=Q; X.Items[I]:=Scalar(K)
  end;
  if Groups=1 then begin V:=V.Items[0]; X:=X.Items[0] end; Store(V); if Count=2 then begin SetLength(Output,2); Output[1]:=X end
 end;
 'det':begin
  Arity(1,1); Square; FactorLU(D,R,C,P,Info); S:=1;
  for I:=0 to R-1 do begin S*=D[I*R+I]; if P[I]<>I+1 then S:=-S end;
  if Info>0 then S:=0; V:=Scalar(S); for I:=0 to High(V.D) do V.D[I]:=A.D[I]*R; Store(V)
 end;
 'rcond':begin Arity(1,1); Square; Store(Scalar(ReciprocalCondition(D,R))) end;
 'rank':begin
  Arity(1,2); RealMatrix; F:=SingularValues(D,R,C); Tol:=Max(R,C)*F[0]*2.220446049250313e-16;
  if Length(Args)=2 then begin RequireScalar(Args[1]); RequireReal(Args[1]); if Args[1].V<0 then raise Exception.Create('rank tolerance must be nonnegative'); Tol:=Args[1].V end;
  N:=0; for I:=0 to High(F) do if F[I]>Tol then Inc(N); Store(Scalar(N))
 end;
 'chol':begin
  Arity(1,1); Square; F:=Cholesky(D,R); U:=A; for I:=0 to High(U.D) do U.D[I]/=2; Store(FromColumns(F,R,C,U))
 end;
 'qr':begin
  Arity(1,1); RealMatrix;
  if Int64(R)*R>MaxArrayElements then raise Exception.Create('Full QR exceeds array size limit');
  QRFactor(D,R,C,F,H); if Count=1 then Store(FromColumns(H,R,C,A))
  else begin SetLength(Output,2); Output[0]:=FromColumns(F,R,R,Scalar(0)); Output[1]:=FromColumns(H,R,C,A) end
 end;
 'lu':begin
  Arity(1,1); RealMatrix; if Count<>2 then raise Exception.Create('Use [L,U] = lu(A)');
  FactorLU(D,R,C,P,Info); K:=Min(R,C); SetLength(L,R*K); SetLength(H,K*C);
  for J:=0 to K-1 do for I:=0 to R-1 do if I=J then L[J*R+I]:=1 else if I>J then L[J*R+I]:=D[J*R+I];
  for J:=0 to C-1 do for I:=0 to Min(J,K-1) do H[J*K+I]:=D[J*R+I];
  // Two-output Octave LU incorporates the inverse permutation in L.
  for T:=K-1 downto 0 do for J:=0 to K-1 do begin S:=L[J*R+T]; L[J*R+T]:=L[J*R+P[T]-1]; L[J*R+P[T]-1]:=S end;
  SetLength(Output,2); Output[0]:=FromColumns(L,R,K,Scalar(0)); Output[1]:=FromColumns(H,K,C,A)
 end;
 'reshape':begin
  Arity(2,3); A:=Args[0];
  if Length(Args)=2 then begin if EntryCount(Args[1])<>2 then raise Exception.Create('reshape size must contain two dimensions'); R:=IntegerArgument(ColumnEntry(Args[1],0),Name,0,MaxArrayElements); C:=IntegerArgument(ColumnEntry(Args[1],1),Name,0,MaxArrayElements) end
  else begin
   if EntryCount(Args[1])=0 then begin C:=IntegerArgument(Args[2],Name,1,MaxArrayElements); R:=EntryCount(A) div C end
   else begin R:=IntegerArgument(Args[1],Name,0,MaxArrayElements); if EntryCount(Args[2])=0 then begin if R=0 then raise Exception.Create('Ambiguous reshape dimension'); C:=EntryCount(A) div R end else C:=IntegerArgument(Args[2],Name,0,MaxArrayElements) end
  end;
  if Int64(R)*C<>EntryCount(A) then raise Exception.Create('reshape must preserve number of entries');
  V:=ArrayValue(R,C); V.D:=A.D; V.IsLogical:=A.IsLogical;
  for I:=0 to EntryCount(A)-1 do V.Items[(I mod R)*C+I div R]:=ColumnEntry(A,I); Store(V)
 end;
 'find':begin
  Arity(1,2); A:=Args[0]; N:=EntryCount(A); if Length(Args)=2 then N:=Min(N,IntegerArgument(Args[1],Name,0,MaxArrayElements));
  SetLength(P,N); K:=0;
  for I:=0 to EntryCount(A)-1 do begin if K=N then Break; Q:=ColumnEntry(A,I); if (Q.V<>0) or (Q.Im<>0) then begin P[K]:=I; Inc(K) end end;
  if (Rows(A)=1) and (Count=1) then V:=ArrayValue(1,K) else V:=ArrayValue(K,1);
  if Count=1 then begin for I:=0 to K-1 do V.Items[I]:=Scalar(P[I]+1); Store(V) end
  else begin X:=ArrayValue(K,1); for I:=0 to K-1 do begin V.Items[I]:=Scalar(P[I] mod Rows(A)+1); X.Items[I]:=Scalar(P[I] div Rows(A)+1) end; SetLength(Output,2); Output[0]:=V; Output[1]:=X end
 end;
 'diff','cumsum','std','var','median','prctile':begin
  A:=Args[0]; R:=Rows(A); C:=Cols(A); N:=1; Dim:=1; if R=1 then Dim:=2;
  if Name='diff' then begin Arity(1,3); if Length(Args)>=2 then N:=IntegerArgument(Args[1],Name,0,MaxArrayElements); if Length(Args)=3 then Dim:=IntegerArgument(Args[2],Name,1,2) end
  else if (Name='std') or (Name='var') then begin Arity(1,3); N:=0; if Length(Args)>=2 then N:=IntegerArgument(Args[1],Name,0,1); if Length(Args)=3 then Dim:=IntegerArgument(Args[2],Name,1,2) end
  else if Name='prctile' then begin Arity(2,3); RequireScalar(Args[1]); RequireReal(Args[1]); Prob:=Args[1].V; if (Prob<0) or (Prob>100) then raise Exception.Create('Percentile must be in [0,100]'); if Length(Args)=3 then Dim:=IntegerArgument(Args[2],Name,1,2) end
  else begin Arity(1,2); if Length(Args)=2 then Dim:=IntegerArgument(Args[1],Name,1,2) end;
  if Name='diff' then begin
   V:=A;
   for K:=1 to N do begin R:=Rows(V); C:=Cols(V); if Dim=1 then X:=ArrayValue(Max(0,R-1),C) else X:=ArrayValue(R,Max(0,C-1)); X.D:=A.D;
    for I:=0 to Rows(X)-1 do for J:=0 to Cols(X)-1 do begin Offset:=I*C+J; if Dim=1 then T:=Offset+C else T:=Offset+1; X.Items[I*Cols(X)+J]:=Arithmetic(Element(V,T),Element(V,Offset),'-') end;
    V:=X; if EntryCount(V)=0 then Break
   end; Store(V); Exit
  end;
  if Dim=1 then begin Groups:=C; Terms:=R; Stride:=C; V:=ArrayValue(1,C) end
  else begin Groups:=R; Terms:=C; Stride:=1; V:=ArrayValue(R,1) end;
  V.D:=A.D; if Name='var' then for I:=0 to High(V.D) do V.D[I]*=2;
  if Name='cumsum' then begin V:=ArrayValue(R,C); V.D:=A.D end;
  for I:=0 to Groups-1 do begin
   if Dim=1 then Start:=I else Start:=I*C;
   Q:=Scalar(0); Q.D:=V.D;
   if Name='cumsum' then begin
    for J:=0 to Terms-1 do begin U:=Element(A,Start+J*Stride); Q.V+=U.V; Q.Im+=U.Im; V.Items[Start+J*Stride]:=Q end; Continue
   end;
   if Terms=0 then raise Exception.Create(Name+' of empty dimension is undefined');
   if (Name='median') or (Name='prctile') then begin
    X:=ArrayValue(1,Terms); X.D:=A.D; for J:=0 to Terms-1 do X.Items[J]:=Element(A,Start+J*Stride);
    RequireReal(X); Order:=SortedOrder(X);
    if Name='median' then Q.V:=(X.Items[Order[(Terms-1) div 2]].V+X.Items[Order[Terms div 2]].V)/2
    else begin Posn:=EnsureRange(Prob/100*Terms-0.5,0.0,Terms-1.0); J:=Floor(Posn); K:=Min(J+1,Terms-1); Q.V:=X.Items[Order[J]].V+(Posn-J)*(X.Items[Order[K]].V-X.Items[Order[J]].V) end
   end else begin
    RequireReal(A); Mean:=0; S:=0;
    for J:=0 to Terms-1 do begin Z:=Element(A,Start+J*Stride).V; Delta:=Z-Mean; Mean+=Delta/(J+1); S+=Delta*(Z-Mean) end;
    Q.V:=S/Max(1,Terms-1+N); if Name='std' then begin if Q.V<0 then Q.V:=0; Q.V:=Sqrt(Q.V) end
   end; V.Items[I]:=Q
  end;
  if (Rows(V)=1) and (Cols(V)=1) then V:=V.Items[0]; Store(V)
 end;
 'trapz','cumtrapz':begin
  Arity(1,2); B:=Args[High(Args)]; VectorOnly(B); N:=EntryCount(B);
  if Length(Args)=2 then begin A:=Args[0]; VectorOnly(A); if EntryCount(A)<>N then raise Exception.Create('trapz x/y lengths disagree') end
  else begin A:=ArrayValue(1,N); for I:=0 to N-1 do A.Items[I]:=Scalar(I) end;
  Q:=Scalar(0); for I:=0 to High(Q.D) do Q.D[I]:=A.D[I]+B.D[I];
  V:=ArrayValue(Rows(B),Cols(B)); V.D:=Q.D;
  if N>0 then V.Items[0]:=Q;
  for I:=1 to N-1 do begin U:=Arithmetic(Arithmetic(ColumnEntry(A,I),ColumnEntry(A,I-1),'-'),Arithmetic(ColumnEntry(B,I),ColumnEntry(B,I-1),'+'),'*'); Q.V+=U.V/2; Q.Im+=U.Im/2; V.Items[I]:=Q end;
  if Name='trapz' then Store(Q) else Store(V)
 end;
 'interp1':begin
  Arity(3,3); A:=Args[0]; B:=Args[1]; X:=Args[2]; VectorOnly(A); VectorOnly(B); RequireReal(A); RequireReal(X);
  N:=EntryCount(A); if (N<2) or (EntryCount(B)<>N) then raise Exception.Create('interp1 requires equally sized x/y vectors of length >= 2');
  if not Compatible(A,X) then raise Exception.Create('interp1 query units must match x');
  Order:=SortedOrder(A);
  for I:=1 to N-1 do if ColumnEntry(A,Order[I]).V=ColumnEntry(A,Order[I-1]).V then raise Exception.Create('interp1 duplicate x values require explicit discontinuity handling');
  V:=ArrayValue(Rows(X),Cols(X)); V.D:=B.D;
  for I:=0 to EntryCount(X)-1 do begin Z:=Element(X,I).V;
   if (Z<ColumnEntry(A,Order[0]).V) or (Z>ColumnEntry(A,Order[N-1]).V) then raise Exception.Create('interp1 query outside data range');
   J:=1; while (J<N-1) and (Z>ColumnEntry(A,Order[J]).V) do Inc(J);
   S:=ColumnEntry(A,Order[J-1]).V; Tol:=(Z-S)/(ColumnEntry(A,Order[J]).V-S);
   Q:=ColumnEntry(B,Order[J-1]); U:=ColumnEntry(B,Order[J]); V.Items[I]:=Arithmetic(Q,Arithmetic(Arithmetic(U,Q,'-'),Scalar(Tol),'*'),'+')
  end; if not X.IsVector then V:=V.Items[0]; Store(V)
 end;
 'spdiags':begin
  Arity(4,4); A:=Args[0]; B:=Args[1]; R:=IntegerArgument(Args[2],Name,0,MaxArrayElements); C:=IntegerArgument(Args[3],Name,0,MaxArrayElements);
  if (Cols(A)<>EntryCount(B)) or (Rows(A)<>Min(R,C)) then raise Exception.Create('spdiags requires min(m,n) rows and one column per diagonal');
  V:=ArrayValue(R,C); V.D:=A.D; for I:=0 to High(V.Items) do V.Items[I].D:=A.D;
  for K:=0 to Cols(A)-1 do begin
   T:=IntegerArgument(ColumnEntry(B,K),Name,-MaxArrayElements,MaxArrayElements);
   for I:=Max(0,-T) to Min(R-1,C-1-T) do begin J:=I+T; if R<=C then Offset:=I else Offset:=J; V.Items[I*C+J]:=Element(A,Offset*Cols(A)+K) end
  end; Store(V)
 end;
 'eigs':begin
  Arity(2,4); A:=Args[0]; RequireReal(A); N:=Rows(A);
  if (N<>Cols(A)) or (N<1) or (N>MaxEigenOrder) then raise Exception.Create('eigs requires symmetric square matrix of order <= 256 (dense storage)');
  B:=Scalar(1); RB:=nil; Offset:=1;
  if Args[1].IsVector and (Rows(Args[1])=N) and (Cols(Args[1])=N) then begin
   B:=Args[1]; RequireReal(B); SetLength(RB,N*N); for I:=0 to N*N-1 do RB[I]:=Element(B,I).V; Offset:=2
  end;
  if Length(Args)<=Offset then raise Exception.Create('eigs requires eigenvalue count');
  K:=IntegerArgument(Args[Offset],Name,1,N); Mode:='lm';
  if Length(Args)=Offset+2 then begin if not Args[Offset+1].IsText then raise Exception.Create('eigs supports lm or sm'); Mode:=Args[Offset+1].TextValue end
  else if Length(Args)<>Offset+1 then raise Exception.Create('Invalid eigs arguments');
  if (Mode<>'lm') and (Mode<>'sm') then raise Exception.Create('eigs supports lm or sm');
  SetLength(RA,N*N); for I:=0 to N*N-1 do RA[I]:=Element(A,I).V;
  SolveSymmetricEigen(RA,RB,N,EV,EVectors);
  SetLength(P,N); for I:=0 to N-1 do P[I]:=I;
  for I:=0 to K-1 do begin
   T:=I; for J:=I+1 to N-1 do if ((Mode='lm') and (Abs(EV[P[J]])>Abs(EV[P[T]]))) or ((Mode='sm') and (Abs(EV[P[J]])<Abs(EV[P[T]]))) then T:=J;
   J:=P[I]; P[I]:=P[T]; P[T]:=J
  end;
  Q:=Scalar(0); for I:=0 to High(Q.D) do Q.D[I]:=A.D[I]-B.D[I];
  V:=ArrayValue(K,1); V.D:=Q.D; for I:=0 to K-1 do begin V.Items[I]:=Q; V.Items[I].V:=EV[P[I]] end; Store(V);
  if Count=2 then begin
   X:=ArrayValue(N,K); Y:=ArrayValue(K,K); Y.D:=Q.D;
   for I:=0 to High(Y.Items) do Y.Items[I]:=Q;
   for J:=0 to K-1 do begin Y.Items[J*K+J].V:=EV[P[J]]; for I:=0 to N-1 do X.Items[I*K+J]:=Scalar(EVectors[I*N+P[J]]) end;
   SetLength(Output,2); Output[0]:=X; Output[1]:=Y
  end
 end;
 'speye':begin
  Arity(1,2); R:=IntegerArgument(Args[0],Name,0,MaxArrayElements); C:=R; if Length(Args)=2 then C:=IntegerArgument(Args[1],Name,0,MaxArrayElements); V:=ArrayValue(R,C); for I:=0 to Min(R,C)-1 do V.Items[I*C+I]:=Scalar(1); Store(V)
 end;
 'full':begin Arity(1,1); Store(Args[0]) end;
 'sparse':begin
  Arity(1,5); if Length(Args)=1 then begin Store(Args[0]); Exit end;
  if not (Length(Args) in [3,5]) then raise Exception.Create('Use sparse(i,j,v[,m,n])');
  A:=Args[0]; B:=Args[1]; X:=Args[2]; N:=Max(EntryCount(A),Max(EntryCount(B),EntryCount(X)));
  if (N>0) and ((EntryCount(A)=0) or (EntryCount(B)=0) or (EntryCount(X)=0)) then raise Exception.Create('sparse triplet lengths disagree');
  if ((EntryCount(A)<>1) and (EntryCount(A)<>N)) or ((EntryCount(B)<>1) and (EntryCount(B)<>N)) or ((EntryCount(X)<>1) and (EntryCount(X)<>N)) then raise Exception.Create('sparse triplet lengths disagree');
  R:=0; C:=0; for I:=0 to N-1 do begin R:=Max(R,IntegerArgument(ColumnEntry(A,I mod EntryCount(A)),Name,1,MaxArrayElements)); C:=Max(C,IntegerArgument(ColumnEntry(B,I mod EntryCount(B)),Name,1,MaxArrayElements)) end;
  if Length(Args)=5 then begin R:=IntegerArgument(Args[3],Name,R,MaxArrayElements); C:=IntegerArgument(Args[4],Name,C,MaxArrayElements) end;
  V:=ArrayValue(R,C); V.D:=X.D; for I:=0 to High(V.Items) do V.Items[I].D:=X.D;
  for I:=0 to N-1 do begin J:=Trunc(ColumnEntry(A,I mod EntryCount(A)).V)-1; K:=Trunc(ColumnEntry(B,I mod EntryCount(B)).V)-1; Q:=ColumnEntry(X,I mod EntryCount(X)); V.Items[J*C+K]:=Arithmetic(V.Items[J*C+K],Q,'+') end; Store(V)
 end;
 else Result:=False
 end;
end;
