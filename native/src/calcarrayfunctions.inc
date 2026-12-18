function IntegerArgument(const Q:TQuantity; const Name:string; Low,High:Integer):Integer;
begin
 RequireScalar(Q); RequireReal(Q);
 if not Compatible(Q,Scalar(0)) or IsNan(Q.V) or IsInfinite(Q.V) or (Q.V<Low) or (Q.V>High) or (Q.V<>Trunc(Q.V)) then
 raise Exception.Create(Name+' requires an integer between '+IntToStr(Low)+' and '+IntToStr(High)+'.');
 Result:=Trunc(Q.V);
end;
function SortedOrder(const Q:TQuantity):TIndexList;
var Work:TIndexList; Width,Start,Middle,Finish,L,R,K,N,I:Integer;
begin
 Result:=nil; N:=EntryCount(Q); SetLength(Result,N); SetLength(Work,N);
 for I:=0 to N-1 do Result[I]:=I;
 Width:=1;
 while Width<N do begin
 Start:=0;
 while Start<N do begin
 Middle:=Min(Start+Width,N); Finish:=Min(Start+2*Width,N); L:=Start; R:=Middle;
 for K:=Start to Finish-1 do begin
 if (L<Middle) and ((R>=Finish) or (ColumnEntry(Q,Result[L]).V<=ColumnEntry(Q,Result[R]).V)) then begin Work[K]:=Result[L]; Inc(L) end
 else begin Work[K]:=Result[R]; Inc(R) end;
 end;
 Start:=Finish;
 end;
 Result:=Copy(Work); Width*=2;
 end;
end;
function QuantityModulo(A,B:TQuantity):TQuantity;
const Eps=2.220446049250313e-16;
var I:Integer; Quotient,Whole,Nearest,Remainder:Extended; SignBits,Bits:QWord;
begin
 AlignZeroDimensions(A,B);
 if not Compatible(A,B) then raise Exception.Create('mod requires compatible physical dimensions.');
 if A.IsVector or B.IsVector then begin
 if A.IsVector and B.IsVector and ((A.Rows<>B.Rows) or (A.Cols<>B.Cols)) then raise Exception.Create('mod array dimensions must agree, or one argument must be a scalar.');
 if A.IsVector then Result:=ArrayValue(A.Rows,A.Cols) else Result:=ArrayValue(B.Rows,B.Cols);
 Result.D:=A.D;
 for I:=0 to High(Result.Items) do Result.Items[I]:=QuantityModulo(Element(A,I),Element(B,I));
 Exit;
 end;
 Result:=A; Result.IsLogical:=False;
 // Octave convention: mod(x,0)=x; otherwise the remainder follows y's sign.
 if B.V=0 then Exit;
 Quotient:=Extended(A.V)/Extended(B.V); Whole:=Int(Quotient);
 if Quotient<Whole then Whole-=1;
 // Avoid decimal round-off at an integer quotient, e.g. mod(0.3,0.1).
 // Integer divisors keep the exact floor convention near integer boundaries.
 Nearest:=Int(Quotient+0.5); if Quotient<0 then Nearest:=-Int(-Quotient+0.5);
 if (Int(B.V)<>B.V) and (Nearest<>0) and (Abs((Quotient-Nearest)/Nearest)<=Eps) then Remainder:=0
 else Remainder:=Extended(A.V)-Extended(B.V)*Whole;
 Result.V:=Remainder;
 if Result.V=0 then begin
 Move(B.V,SignBits,SizeOf(SignBits)); Move(Result.V,Bits,SizeOf(Bits));
 Bits:=(Bits and QWord($7FFFFFFFFFFFFFFF)) or (SignBits and QWord($8000000000000000)); Move(Bits,Result.V,SizeOf(Bits));
 end;
end;
// Reduce along the first non-singleton dimension unless one is specified.
// Row-major storage makes a column traversal stride by the number of columns.
function ReduceArray(const Name:string; const Args:TQuantities):TQuantity;
var A,Total,Term:TQuantity; R,C,Dim,Groups,Terms,Stride,Start,I,J:Integer;
    LogicalResult,AllMode,Nonzero:Boolean;
begin
 A:=Args[0]; R:=Rows(A); C:=Cols(A);
 AllMode:=Name='all'; LogicalResult:=AllMode or (Name='any');
 if LogicalResult and not Compatible(A,Scalar(0)) then
  raise Exception.Create(Name+' requires dimensionless values');
 if Length(Args)=2 then Dim:=IntegerArgument(Args[1],Name+' dimension',1,High(Integer))
 else if R=1 then Dim:=2 else Dim:=1;
 // Octave treats dimensions beyond the stored axes as singletons.
 if Dim>2 then begin
  Groups:=R*C; Terms:=1; Stride:=1; Result:=ArrayValue(R,C)
 end else if Dim=1 then begin
  Groups:=C; Terms:=R; Stride:=C; Result:=ArrayValue(1,C)
 end else begin
  Groups:=R; Terms:=C; Stride:=1; Result:=ArrayValue(R,1)
 end;
 if (R=0) and (C=0) and (Length(Args)=1) then begin
  Groups:=1; Terms:=0; Result:=ArrayValue(1,1)
 end;
 Result.D:=A.D; Result.IsLogical:=LogicalResult;
 if (Name='mean') and (Terms=0) and (Groups>0) then
  raise Exception.Create('mean of an empty dimension is undefined');
 for I:=0 to Groups-1 do begin
  if Dim=2 then Start:=I*C else Start:=I;
  if LogicalResult then Total:=BooleanValue(AllMode)
  else begin Total:=Scalar(0); Total.D:=A.D end;
  for J:=0 to Terms-1 do begin
   Term:=Element(A,Start+J*Stride);
   if LogicalResult then begin
    Nonzero:=(Term.V<>0) or (Term.Im<>0);
    if Nonzero<>AllMode then begin Total:=BooleanValue(Nonzero); Break end
   end else begin
    Total.V+=Term.V; Total.Im+=Term.Im
   end
  end;
  if Name='mean' then begin Total.V/=Terms; Total.Im/=Terms end;
  Result.Items[I]:=Total
 end;
 if Groups=1 then Result:=Result.Items[0]
end;

{$I engineeringarrays.inc}
function ArrayBuiltin(const Name:string; const Args:TQuantities; Count:Integer; out Output:TQuantities):Boolean;
var A,B,Q,Value,Indices,Part:TQuantity; Order,Other:TIndexList; RawA,RawB,Eigenvalues,Vectors:TRealArray;
    R,C,N,I,K,Offset,Used,Lo,Hi,Mid:Integer; Found:Boolean;
 procedure Arity(Minimum,Maximum:Integer);
 begin if (Length(Args)<Minimum) or (Length(Args)>Maximum) then raise Exception.Create(Name+' received an invalid number of arguments.'); end;
 procedure Store(const V:TQuantity);
 begin SetLength(Output,Count); Output[0]:=V end;
begin
 if EngineeringBuiltin(Name,Args,Count,Output) then Exit(True);
 Result:=True; Output:=nil;
 for I:=0 to High(Args) do RequireNumeric(Args[I]);
 if AnsiMatchStr(Name,['zeros','ones','eye','sort','setdiff','eig','mod']) then for I:=0 to High(Args) do RequireReal(Args[I]);
 if (Name<>'sort') and (Name<>'eig') and (Name<>'setdiff') and (Count<>1) then
 begin Result:=False; Exit end;
 case Name of
 'sum','mean','any','all':begin Arity(1,2); Store(ReduceArray(Name,Args)) end;
 'mod':begin Arity(2,2); Store(QuantityModulo(Args[0],Args[1])) end;
 'zeros','ones','eye':begin
 Arity(1,2);
 if (Length(Args)=1) and Args[0].IsVector then begin
 if Length(Args[0].Items)<>2 then raise Exception.Create(Name+' size vector must contain [rows columns].');
 R:=IntegerArgument(ColumnEntry(Args[0],0),Name,0,MaxArrayElements); C:=IntegerArgument(ColumnEntry(Args[0],1),Name,0,MaxArrayElements);
 end else begin R:=IntegerArgument(Args[0],Name,0,MaxArrayElements); C:=R; if Length(Args)=2 then C:=IntegerArgument(Args[1],Name,0,MaxArrayElements) end;
 Value:=ArrayValue(R,C);
 if Name='ones' then for I:=0 to High(Value.Items) do Value.Items[I]:=Scalar(1);
 if Name='eye' then for I:=0 to Min(R,C)-1 do Value.Items[I*C+I]:=Scalar(1);
 Store(Value);
 end;
 'real':begin Arity(1,1); Value:=Args[0]; Value.IsLogical:=False; if Value.IsVector then begin Value.Items:=Copy(Value.Items); for I:=0 to High(Value.Items) do Value.Items[I].IsLogical:=False end; Store(Value) end;
 'diag':begin
 Arity(1,2); A:=Args[0]; Offset:=0; if Length(Args)=2 then Offset:=IntegerArgument(Args[1],Name,-MaxArrayElements,MaxArrayElements);
 if not A.IsVector or (A.Rows=1) or (A.Cols=1) then begin
 N:=EntryCount(A); R:=N+Abs(Offset); Value:=ArrayValue(R,R); Value.D:=A.D; Value.IsLogical:=A.IsLogical;
 for I:=0 to High(Value.Items) do begin Value.Items[I].D:=A.D; Value.Items[I].IsLogical:=A.IsLogical end;
 for I:=0 to N-1 do Value.Items[(I+Max(0,-Offset))*R+I+Max(0,Offset)]:=ColumnEntry(A,I);
 end else begin
 R:=Max(0,-Offset); C:=Max(0,Offset); N:=Max(0,Min(A.Rows-R,A.Cols-C)); Value:=ArrayValue(N,1); Value.D:=A.D; Value.IsLogical:=A.IsLogical;
 for I:=0 to N-1 do Value.Items[I]:=A.Items[(I+R)*A.Cols+I+C];
 end;
 Store(Value);
 end;
 'sort':begin
 Arity(1,1); if not (Count in [1,2]) then raise Exception.Create('sort returns values and optionally indices.');
 A:=Args[0]; Value:=A; Value.Items:=Copy(A.Items); Indices:=ArrayValue(Rows(A),Cols(A));
 if not A.IsVector then begin Value:=A; Indices:=Scalar(1) end
 else if (A.Rows=1) or (A.Cols=1) then begin
 Order:=SortedOrder(A); for I:=0 to High(Order) do begin Value.Items[I]:=ColumnEntry(A,Order[I]); Indices.Items[I]:=Scalar(Order[I]+1) end;
 end else begin
 for C:=0 to A.Cols-1 do begin Part:=ArrayValue(A.Rows,1); for R:=0 to A.Rows-1 do Part.Items[R]:=A.Items[R*A.Cols+C];
 Order:=SortedOrder(Part); for R:=0 to A.Rows-1 do begin Value.Items[R*A.Cols+C]:=Part.Items[Order[R]]; Indices.Items[R*A.Cols+C]:=Scalar(Order[R]+1) end;
 end;
 end;
 Store(Value); if Count=2 then Output[1]:=Indices;
 end;
 'setdiff':begin
 Arity(2,2); if not (Count in [1,2]) then raise Exception.Create('setdiff returns values and optionally indices.');
 A:=Args[0]; B:=Args[1]; if ((Rows(A)>1) and (Cols(A)>1)) or ((Rows(B)>1) and (Cols(B)>1)) then raise Exception.Create('setdiff currently requires vectors.');
 AlignZeroDimensions(A,B); if (EntryCount(A)>0) and (EntryCount(B)>0) and not Compatible(A,B) then raise Exception.Create('setdiff requires compatible dimensions.');
 Order:=SortedOrder(A); Other:=SortedOrder(B); N:=Length(Order); Value:=ArrayValue(N,1); Value.D:=A.D; Value.IsLogical:=A.IsLogical; Indices:=ArrayValue(N,1); Used:=0;
 for I:=0 to N-1 do begin
 Q:=ColumnEntry(A,Order[I]); if (Used>0) and (Value.Items[Used-1].V=Q.V) then Continue;
 Lo:=0; Hi:=Length(Other)-1; Found:=False;
 while Lo<=Hi do begin Mid:=Lo+(Hi-Lo) div 2; Value.V:=ColumnEntry(B,Other[Mid]).V;
 if Value.V=Q.V then begin Found:=True; Break end;
 if Value.V<Q.V then Lo:=Mid+1 else Hi:=Mid-1;
 end;
 if not Found then begin Value.Items[Used]:=Q; Indices.Items[Used]:=Scalar(Order[I]+1); Inc(Used) end;
 end;
 Value.V:=0; SetLength(Value.Items,Used); SetLength(Indices.Items,Used);
 Value.Rows:=Used; Indices.Rows:=Used;
 if Rows(A)=1 then begin Value.Rows:=1; Value.Cols:=Used; Indices.Rows:=1; Indices.Cols:=Used end;
 Store(Value); if Count=2 then Output[1]:=Indices;
 end;
 'eig':begin
 Arity(1,2); if not (Count in [1,2]) then raise Exception.Create('eig returns eigenvalues, or [vectors, diagonal].');
 A:=Args[0]; N:=Rows(A); if (N<>Cols(A)) or (N<1) or (N>MaxEigenOrder) then raise Exception.Create('eig requires a non-empty square matrix of order at most '+IntToStr(MaxEigenOrder)+'.');
 B:=Scalar(1); RawB:=nil;
 if Length(Args)=2 then begin B:=Args[1]; if (Rows(B)<>N) or (Cols(B)<>N) then raise Exception.Create('eig matrices must have equal square dimensions.'); SetLength(RawB,N*N); for I:=0 to High(RawB) do RawB[I]:=Element(B,I).V end;
 SetLength(RawA,N*N); for I:=0 to High(RawA) do RawA[I]:=Element(A,I).V;
 SolveSymmetricEigen(RawA,RawB,N,Eigenvalues,Vectors);
 Q:=Scalar(0); for K:=0 to 2 do Q.D[K]:=A.D[K]-B.D[K];
 Value:=ArrayValue(N,1); Value.D:=Q.D; for I:=0 to N-1 do begin Value.Items[I]:=Q; Value.Items[I].V:=Eigenvalues[I] end;
 Store(Value);
 if Count=2 then begin
 Output[0]:=ArrayValue(N,N); Output[1]:=ArrayValue(N,N); Output[1].D:=Q.D;
 for I:=0 to N*N-1 do begin Output[0].Items[I]:=Scalar(Vectors[I]); Output[1].Items[I]:=Q end;
 for I:=0 to N-1 do Output[1].Items[I*N+I].V:=Eigenvalues[I];
 end;
 end;
 else Result:=False;
 end;
end;
