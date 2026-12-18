function PolynomialFormula(const Coefficients:TQuantity; const VariableName:string; DecimalPlaces:Integer):string;
var I,N:Integer; Q:TQuantity; Part,Units:string; Negative:Boolean;
begin
 RequireNumeric(Coefficients);
 if Coefficients.IsVector and (Coefficients.Rows>1) and (Coefficients.Cols>1) then raise Exception.Create('polyout requires a coefficient vector.');
 if (VariableName='') or not (VariableName[1] in ['A'..'Z','a'..'z','_']) then raise Exception.Create('Invalid polynomial variable name.');
 for I:=1 to Length(VariableName) do if not (VariableName[I] in ['A'..'Z','a'..'z','_','0'..'9']) then raise Exception.Create('Invalid polynomial variable name.');
 Result:=''; N:=EntryCount(Coefficients);
 for I:=0 to N-1 do begin
 Q:=ColumnEntry(Coefficients,I); if (Q.V=0) and (Q.Im=0) then Continue;
 Negative:=(Q.Im=0) and (Q.V<0); if Negative then Q.V:=-Q.V;
 Part:=DisplayQuantityText(Q,1,DecimalPlaces); if Q.Im<>0 then Part:='('+Part+')';
 if I<N-1 then begin Part+='*'+VariableName; if I<N-2 then Part+='^'+IntToStr(N-I-1) end;
 if Result<>'' then begin if Negative then Result+=' - ' else Result+=' + ' end else if Negative then Result:='-';
 Result+=Part;
 end;
 if Result='' then Result:='0'; Units:=DimText(Coefficients); if Units<>'' then Result:='('+Result+')*('+Units+')';
end;
function PolynomialBuiltin(const Name:string; const Args:TQuantities; Count:Integer; out Output:TQuantities):Boolean;
var A,B,Q,Coefficients,Value,Rest:TQuantity; P,R,S:TComplexArray; X,Y,Fit,Gram,EV,Vectors:TRealArray;
 I,J,K,N,M,Degree,Offset:Integer; Z,Total:TComplexValue; Scale,Sum,PowerValue,Maximum:Double;
 procedure Arity(Low,High:Integer);
 begin if (Length(Args)<Low) or (Length(Args)>High) then raise Exception.Create(Name+' received an invalid number of arguments.'); end;
 function CoefficientsOf(const V:TQuantity):TComplexArray;
 var L:Integer;
 begin
 RequireNumeric(V); if V.IsVector and (V.Rows>1) and (V.Cols>1) then raise Exception.Create(Name+' requires a coefficient vector.');
 Result:=nil; SetLength(Result,EntryCount(V)); for L:=0 to High(Result) do begin Q:=ColumnEntry(V,L); Result[L]:=CV(Q.V,Q.Im) end;
 end;
 function CoeffQuantity(const Values:TComplexArray; const Units:TQuantity; Column:Boolean=False):TQuantity;
 var L:Integer;
 begin
 if Column then Result:=ArrayValue(Length(Values),1) else Result:=ArrayValue(1,Length(Values)); Result.D:=Units.D;
 for L:=0 to High(Values) do begin Result.Items[L]:=ComplexQuantity(Values[L].Re,Values[L].Im); Result.Items[L].D:=Units.D end;
 end;
 procedure Store(const V:TQuantity);
 begin SetLength(Output,Count); Output[0]:=V end;
begin
 Output:=nil; Result:=True;
 if not AnsiMatchStr(Name,['polyval','polyvalm','polyfit','roots','poly','polyder','polyint','conv','deconv','compan','norm','complex','real','imag','conj']) then Exit(False);
 if (Count<>1) and not ((Name='deconv') and (Count=2)) then raise Exception.Create(Name+' does not support the requested number of outputs.');
 for I:=0 to High(Args) do if not ((Name='norm') and (I=1) and Args[I].IsText) then RequireNumeric(Args[I]);
 case Name of
 'complex':begin
 Arity(1,2); A:=Args[0]; RequireReal(A); B:=Scalar(0); if Length(Args)=2 then begin B:=Args[1]; RequireReal(B) end;
 AlignZeroDimensions(A,B); if not Compatible(A,B) then raise Exception.Create('complex requires compatible physical dimensions.');
 if A.IsVector and B.IsVector and ((A.Rows<>B.Rows) or (A.Cols<>B.Cols)) then raise Exception.Create('complex array dimensions must agree.');
 if A.IsVector or B.IsVector then begin if A.IsVector then Value:=ArrayValue(A.Rows,A.Cols) else Value:=ArrayValue(B.Rows,B.Cols); Value.D:=A.D; for I:=0 to High(Value.Items) do begin Q:=Element(A,I); Q.Im:=Element(B,I).V; Value.Items[I]:=Q end end
 else begin Value:=A; Value.Im:=B.V end; Store(Value);
 end;
 'real','imag','conj':begin
 Arity(1,1); Value:=Args[0]; Value.IsLogical:=False;
 if Value.IsVector then begin Value.Items:=Copy(Value.Items); for I:=0 to High(Value.Items) do begin Value.Items[I].IsLogical:=False; case Name of
 'real':Value.Items[I].Im:=0; 'imag':begin Value.Items[I].V:=Value.Items[I].Im; Value.Items[I].Im:=0 end; 'conj':Value.Items[I].Im:=-Value.Items[I].Im end end end
 else case Name of 'real':Value.Im:=0; 'imag':begin Value.V:=Value.Im; Value.Im:=0 end; 'conj':Value.Im:=-Value.Im end;
 Store(Value);
 end;
 'polyfit':begin
 Arity(3,3); RequireReal(Args[0]); RequireReal(Args[1]);
 if not Compatible(Args[0],Scalar(0)) then raise Exception.Create('polyfit requires dimensionless x. Normalize physical coordinates, for example x/1m.');
 P:=CoefficientsOf(Args[0]); R:=CoefficientsOf(Args[1]); if Length(P)<>Length(R) then raise Exception.Create('polyfit x and y must have the same number of samples.');
 Degree:=IntegerArgument(Args[2],'polyfit degree',0,MaxPolynomialDegree); SetLength(X,Length(P)); SetLength(Y,Length(R));
 for I:=0 to High(X) do begin X[I]:=P[I].Re; Y[I]:=R[I].Re end;
 Fit:=PolynomialFit(X,Y,Degree); SetLength(S,Length(Fit)); for I:=0 to High(Fit) do S[I]:=CV(Fit[I]); Store(CoeffQuantity(S,Args[1]));
 end;
 'polyval':begin
 Arity(2,2); P:=CoefficientsOf(Args[0]); A:=Args[1]; if not Compatible(A,Scalar(0)) then raise Exception.Create('polyval requires dimensionless x; normalize physical coordinates first.');
 if A.IsVector then begin Value:=ArrayValue(A.Rows,A.Cols); Value.D:=Args[0].D; for I:=0 to High(Value.Items) do begin Z:=PolynomialValue(P,CV(A.Items[I].V,A.Items[I].Im)); Value.Items[I]:=ComplexQuantity(Z.Re,Z.Im); Value.Items[I].D:=Value.D end end
 else begin Z:=PolynomialValue(P,CV(A.V,A.Im)); Value:=ComplexQuantity(Z.Re,Z.Im); Value.D:=Args[0].D end; Store(Value);
 end;
 'polyvalm':begin
 Arity(2,2); P:=CoefficientsOf(Args[0]); A:=Args[1]; if not Compatible(A,Scalar(0)) then raise Exception.Create('polyvalm requires a dimensionless square matrix.');
 if Rows(A)<>Cols(A) then raise Exception.Create('polyvalm requires a square matrix.');
 N:=Rows(A); Value:=ArrayValue(N,N); Coefficients:=ArrayValue(N,N); for I:=0 to N-1 do Coefficients.Items[I*N+I]:=Scalar(1);
 for I:=0 to High(P) do begin Value:=Arithmetic(Value,A,'*'); B:=Arithmetic(Coefficients,ComplexQuantity(P[I].Re,P[I].Im),'*'); Value:=Arithmetic(Value,B,'+') end;
 Value.D:=Args[0].D; for I:=0 to High(Value.Items) do Value.Items[I].D:=Value.D; Store(Value);
 end;
 'roots':begin Arity(1,1); P:=CoefficientsOf(Args[0]); R:=PolynomialRoots(P); Store(CoeffQuantity(R,Scalar(0),True)) end;
 'poly':begin
 Arity(1,1); if not Compatible(Args[0],Scalar(0)) then raise Exception.Create('poly requires dimensionless roots.'); P:=CoefficientsOf(Args[0]); SetLength(R,1); R[0]:=CV(1);
 for I:=0 to High(P) do begin N:=Length(R); SetLength(R,N+1); for J:=N downto 1 do R[J]:=CSub(R[J],CMul(P[I],R[J-1])) end;
 Scale:=0; for I:=0 to High(R) do Scale:=Max(Scale,CAbs(R[I]));
 for I:=0 to High(R) do if Abs(R[I].Im)<1e-12*Scale then R[I].Im:=0;
 Store(CoeffQuantity(R,Scalar(0)));
 end;
 'polyder':begin
 Arity(1,1); P:=CoefficientsOf(Args[0]); N:=Max(1,Length(P)-1); SetLength(R,N);
 for I:=0 to Length(P)-2 do R[I]:=CMul(P[I],CV(Length(P)-1-I)); Store(CoeffQuantity(R,Args[0]));
 end;
 'polyint':begin
 Arity(1,2); P:=CoefficientsOf(Args[0]); SetLength(R,Length(P)+1); for I:=0 to High(P) do R[I]:=CDiv(P[I],CV(Length(P)-I));
 if Length(Args)=2 then begin B:=Args[1]; RequireScalar(B); A:=Args[0]; AlignZeroDimensions(B,A); if not Compatible(B,A) then raise Exception.Create('polyint constant must have coefficient units.'); R[High(R)]:=CV(B.V,B.Im) end;
 Store(CoeffQuantity(R,Args[0]));
 end;
 'conv':begin
 Arity(2,2); P:=CoefficientsOf(Args[0]); R:=CoefficientsOf(Args[1]); N:=0; if (Length(P)>0) and (Length(R)>0) then N:=Length(P)+Length(R)-1; if N>MaxArrayElements then raise Exception.Create('Convolution is too large.'); SetLength(S,N);
 for I:=0 to High(P) do for J:=0 to High(R) do S[I+J]:=CAdd(S[I+J],CMul(P[I],R[J])); Q:=Scalar(0); for K:=0 to 2 do Q.D[K]:=Args[0].D[K]+Args[1].D[K]; Store(CoeffQuantity(S,Q));
 end;
 'deconv':begin
 Arity(2,2); P:=CoefficientsOf(Args[0]); R:=CoefficientsOf(Args[1]); if (Length(R)=0) or (CAbs(R[0])=0) then raise Exception.Create('deconv requires a nonzero leading divisor coefficient.');
 N:=Max(1,Length(P)-Length(R)+1); SetLength(S,N);
 for I:=0 to Length(P)-Length(R) do begin Z:=CDiv(P[I],R[0]); S[I]:=Z; for J:=0 to High(R) do P[I+J]:=CSub(P[I+J],CMul(Z,R[J])) end;
 Q:=Scalar(0); for K:=0 to 2 do Q.D[K]:=Args[0].D[K]-Args[1].D[K]; Store(CoeffQuantity(S,Q)); if Count=2 then Output[1]:=CoeffQuantity(P,Args[0]);
 end;
 'compan':begin
 Arity(1,1); P:=CoefficientsOf(Args[0]); N:=Length(P)-1; if (N<0) or (CAbs(P[0])=0) then raise Exception.Create('compan requires a nonzero leading coefficient.'); Value:=ArrayValue(N,N);
 for I:=0 to N-1 do begin Z:=CDiv(CMul(P[I+1],CV(-1)),P[0]); Value.Items[I]:=ComplexQuantity(Z.Re,Z.Im); if I>0 then Value.Items[I*N+I-1]:=Scalar(1) end; Store(Value);
 end;
 'norm':begin
 Arity(1,2); A:=Args[0]; PowerValue:=2; if Length(Args)=2 then begin if Args[1].IsText then begin if Args[1].TextValue<>'fro' then raise Exception.Create('Unsupported norm option'); PowerValue:=-2 end else begin RequireScalar(Args[1]); RequireReal(Args[1]); if not Compatible(Args[1],Scalar(0)) then raise Exception.Create('norm order must be dimensionless.'); PowerValue:=Args[1].V end end;
 if (PowerValue<1) and (PowerValue<>-2) then raise Exception.Create('norm currently supports orders >=1.');
 Scale:=0; for I:=0 to EntryCount(A)-1 do begin Q:=ColumnEntry(A,I); Scale:=Max(Scale,Hypot(Q.V,Q.Im)) end;
 Maximum:=0;
 if (Rows(A)>1) and (Cols(A)>1) and (PowerValue=2) and (Scale>0) then begin
 RequireReal(A); N:=A.Cols; if N>MaxEigenOrder then raise Exception.Create('Matrix 2-norm order limit is 256.'); SetLength(Gram,N*N);
 for I:=0 to N-1 do for J:=0 to N-1 do for K:=0 to A.Rows-1 do Gram[I*N+J]+=A.Items[K*N+I].V/Scale*(A.Items[K*N+J].V/Scale);
 X:=nil; SolveSymmetricEigen(Gram,X,N,EV,Vectors); Maximum:=Sqrt(Max(0,EV[High(EV)]))*Scale;
 end else if (Rows(A)>1) and (Cols(A)>1) and (PowerValue=1) then begin
 for I:=0 to A.Cols-1 do begin Sum:=0; for J:=0 to A.Rows-1 do Sum+=Hypot(A.Items[J*A.Cols+I].V,A.Items[J*A.Cols+I].Im); Maximum:=Max(Maximum,Sum) end;
 end else begin
 if (Rows(A)>1) and (Cols(A)>1) and (PowerValue<>-2) then raise Exception.Create('Matrix norm supports orders 1, 2 and fro.');
 if PowerValue=-2 then PowerValue:=2;
 Sum:=0; if Scale>0 then for I:=0 to EntryCount(A)-1 do begin Q:=ColumnEntry(A,I); Sum+=Power(Hypot(Q.V,Q.Im)/Scale,PowerValue) end;
 if Scale>0 then Maximum:=Scale*Power(Sum,1/PowerValue);
 end;
 Q:=Scalar(Maximum); Q.D:=A.D; Store(Q);
 end;
 end;
end;
