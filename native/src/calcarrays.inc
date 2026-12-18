{ Array storage is row-major; public linear indices follow MATLAB column-major order. }
function BooleanValue(Value:Boolean):TQuantity;
begin Result:=Scalar(Ord(Value)); Result.IsLogical:=True end;
function Rows(const Q:TQuantity):Integer;
begin if Q.IsVector then Result:=Q.Rows else Result:=1 end;
function Cols(const Q:TQuantity):Integer;
begin if Q.IsVector then Result:=Q.Cols else Result:=1 end;
function ArrayValue(R,C:Integer):TQuantity;
begin
 if (R<0) or (C<0) or (Int64(R)*C>MaxArrayElements) then raise Exception.Create('Array size limit is '+IntToStr(MaxArrayElements)+' elements');
 Result:=Scalar(0); Result.IsVector:=True; Result.Rows:=R; Result.Cols:=C; SetLength(Result.Items,R*C);
end;
function Element(const Q:TQuantity; I:Integer):TQuantity;
begin if Q.IsVector then Result:=Q.Items[I] else Result:=Q end;
function Arithmetic(A,B:TQuantity; const Op:string):TQuantity; forward;
function Transposed(const A:TQuantity; Conjugate:Boolean=False):TQuantity;
var R,C:Integer;
begin
 RequireNumeric(A);
 if not A.IsVector then begin Result:=A; if Conjugate then Result.Im:=-Result.Im; Exit end;
 Result:=ArrayValue(A.Cols,A.Rows); Result.D:=A.D; Result.IsLogical:=A.IsLogical;
 for R:=0 to A.Rows-1 do for C:=0 to A.Cols-1 do begin Result.Items[C*A.Rows+R]:=A.Items[R*A.Cols+C]; if Conjugate then Result.Items[C*A.Rows+R].Im:=-Result.Items[C*A.Rows+R].Im end;
end;
function ColumnData(const A:TQuantity; Imaginary:Boolean=False):TDoubles;
var I,J:Integer; Q:TQuantity;
begin
 SetLength(Result,Rows(A)*Cols(A));
 for J:=0 to Cols(A)-1 do for I:=0 to Rows(A)-1 do begin Q:=Element(A,I*Cols(A)+J);
 if Imaginary then Result[J*Rows(A)+I]:=Q.Im else Result[J*Rows(A)+I]:=Q.V end
end;
function FromColumns(const D:TDoubles; R,C:Integer; const UnitValue:TQuantity):TQuantity;
var I,J:Integer;
begin
 Result:=ArrayValue(R,C); Result.D:=UnitValue.D;
 for I:=0 to R-1 do for J:=0 to C-1 do begin Result.Items[I*C+J]:=Scalar(D[J*R+I]); Result.Items[I*C+J].D:=Result.D end;
 if (R=1) and (C=1) then Result:=Result.Items[0]
end;
function LeftSolve(const A,B:TQuantity):TQuantity;
var X,Y:TDoubles; U:TQuantity; I,J:Integer;
begin
 if not A.IsVector then Exit(Arithmetic(B,A,'./'));
 RequireReal(A);
 if Rows(A)<>Rows(B) then raise EArrayScalarOperation.Create('Matrix solve: row dimensions must agree');
 if Int64(Cols(A))*Cols(B)>MaxArrayElements then raise Exception.Create('Solution exceeds array size limit');
 X:=SolveReal(ColumnData(A),ColumnData(B),Rows(A),Cols(A),Cols(B));
 U:=Scalar(0); for I:=0 to High(U.D) do U.D[I]:=B.D[I]-A.D[I];
 Result:=FromColumns(X,Cols(A),Cols(B),U);
 if HasImaginary(B) then begin
  Y:=SolveReal(ColumnData(A),ColumnData(B,True),Rows(A),Cols(A),Cols(B));
  if Result.IsVector then for I:=0 to Rows(Result)-1 do for J:=0 to Cols(Result)-1 do Result.Items[I*Cols(Result)+J].Im:=Y[J*Rows(Result)+I]
  else Result.Im:=Y[0]
 end
end;
function Inverse(const A:TQuantity):TQuantity;
var E:TQuantity; I:Integer;
begin
 if not A.IsVector then Exit(Arithmetic(Scalar(1),A,'./'));
 if (Rows(A)<>Cols(A)) or (Rows(A)=0) then raise Exception.Create('inv requires a non-empty square matrix');
 RequireReal(A);
 if ReciprocalCondition(ColumnData(A),Rows(A))=0 then raise Exception.Create('Singular matrix');
 E:=ArrayValue(Rows(A),Rows(A)); for I:=0 to Rows(A)-1 do E.Items[I*Rows(A)+I]:=Scalar(1);
 Result:=LeftSolve(A,E)
end;
function Arithmetic(A,B:TQuantity; const Op:string):TQuantity;
var I,J,K,R,C,AI,BI:Integer; T:TQuantity; ExponentValue:Int64; Z:TComplexValue; ComplexMatrix:Boolean;
begin
 RequireNumeric(A); RequireNumeric(B);
 if (Op='^') and A.IsVector then begin
 RequireScalar(B); RequireReal(B); if not Compatible(B,Scalar(0)) or (B.V<>Trunc(B.V)) or (Abs(B.V)>1000) then raise EArrayScalarOperation.Create('Matrix exponent must be an integer between -1000 and 1000');
 if A.Rows<>A.Cols then raise EArrayScalarOperation.Create('Matrix power requires a square matrix');
 ExponentValue:=Trunc(B.V); if ExponentValue<0 then begin A:=Inverse(A); ExponentValue:=-ExponentValue end;
 Result:=ArrayValue(A.Rows,A.Cols); for I:=0 to A.Rows-1 do Result.Items[I*A.Cols+I]:=Scalar(1);
 while ExponentValue>0 do begin if Odd(ExponentValue) then Result:=Arithmetic(Result,A,'*'); ExponentValue:=ExponentValue div 2; if ExponentValue>0 then A:=Arithmetic(A,A,'*') end; Exit;
 end;
 if Op='\' then Exit(LeftSolve(A,B));
 if (Op='/') and B.IsVector then Exit(Transposed(LeftSolve(Transposed(B,True),Transposed(A,True)),True));
 if (Op='*') and A.IsVector and B.IsVector then begin
 if A.Cols<>B.Rows then raise EArrayScalarOperation.Create('Inner matrix dimensions must agree; use .* for element-wise multiplication');
 Result:=ArrayValue(A.Rows,B.Cols); for K:=0 to 2 do Result.D[K]:=A.D[K]+B.D[K];
 ComplexMatrix:=HasImaginary(A) or HasImaginary(B);
 for I:=0 to A.Rows-1 do for J:=0 to B.Cols-1 do begin T:=Scalar(0); T.D:=Result.D;
 for K:=0 to A.Cols-1 do begin
 if ComplexMatrix then begin Z:=CMul(CV(A.Items[I*A.Cols+K].V,A.Items[I*A.Cols+K].Im),CV(B.Items[K*B.Cols+J].V,B.Items[K*B.Cols+J].Im)); T.V+=Z.Re; T.Im+=Z.Im end
 else T.V+=A.Items[I*A.Cols+K].V*B.Items[K*B.Cols+J].V;
 end;
 Result.Items[I*B.Cols+J]:=T end;
 if Length(Result.Items)=1 then Result:=Result.Items[0]; Exit;
 end;
 if A.IsVector or B.IsVector then begin
 if ((Rows(A)<>Rows(B)) and (Rows(A)<>1) and (Rows(B)<>1)) or
    ((Cols(A)<>Cols(B)) and (Cols(A)<>1) and (Cols(B)<>1)) then raise Exception.Create('Array dimensions must agree');
 R:=Rows(A); if R=1 then R:=Rows(B); C:=Cols(A); if C=1 then C:=Cols(B);
 Result:=ArrayValue(R,C);
 for I:=0 to R-1 do for J:=0 to C-1 do begin
  AI:=(I mod Rows(A))*Cols(A)+(J mod Cols(A)); BI:=(I mod Rows(B))*Cols(B)+(J mod Cols(B));
  Result.Items[I*C+J]:=Arithmetic(Element(A,AI),Element(B,BI),Op)
 end;
 if Length(Result.Items)>0 then begin Result.D:=Result.Items[0].D; for I:=1 to High(Result.Items) do if not Compatible(Result.Items[I],Result.Items[0]) then raise Exception.Create('Array results require compatible dimensions') end
 else begin if Op='+' then Result.D:=A.D else if Op='-' then Result.D:=A.D else for K:=0 to 2 do if (Op='/') or (Op='./') then Result.D[K]:=A.D[K]-B.D[K] else Result.D[K]:=A.D[K]+B.D[K] end;
 Exit;
 end;
 Result:=A; Result.IsLogical:=False;
 if (Op='+') or (Op='-') then begin AlignZeroDimensions(Result,B); if not Compatible(Result,B) then raise Exception.Create('Incompatible dimensions in addition/subtraction'); if Op='+' then begin Result.V+=B.V; Result.Im+=B.Im end else begin Result.V-=B.V; Result.Im-=B.Im end end
 else if (Op='*') or (Op='.*') then begin Z:=CMul(CV(A.V,A.Im),CV(B.V,B.Im)); Result.V:=Z.Re; Result.Im:=Z.Im; for K:=0 to 2 do Result.D[K]+=B.D[K] end
 else if (Op='/') or (Op='./') then begin Z:=CDiv(CV(A.V,A.Im),CV(B.V,B.Im)); Result.V:=Z.Re; Result.Im:=Z.Im; for K:=0 to 2 do Result.D[K]-=B.D[K] end
 else if (Op='^') or (Op='.^') then begin if not Compatible(B,Scalar(0)) then raise Exception.Create('Exponent must be dimensionless'); if (B.Im<>0) and not Compatible(A,Scalar(0)) then raise Exception.Create('Complex exponents require a dimensionless base'); if (A.Im<>0) or (B.Im<>0) or ((A.V<0) and (B.V<>Int(B.V))) then begin Z:=CPower(CV(A.V,A.Im),CV(B.V,B.Im)); Result.V:=Z.Re; Result.Im:=Z.Im end else Result.V:=Power(A.V,B.V); for K:=0 to 2 do Result.D[K]*=B.V end
 else raise Exception.Create('Unsupported operator: '+Op);
 if IsNan(Result.V) or IsInfinite(Result.V) or IsNan(Result.Im) or IsInfinite(Result.Im) then raise Exception.Create('Non-finite result');
end;
type
 TIndexList=array of Integer;
 TArraySelection=record Offsets:TIndexList; Rows,Cols:Integer; ScalarResult:Boolean end;
function EntryCount(const Q:TQuantity):Integer;
begin if Q.IsVector then Result:=Length(Q.Items) else Result:=1 end;
function ColumnEntry(const Q:TQuantity; I:Integer):TQuantity;
begin if Q.IsVector then Result:=Q.Items[(I mod Q.Rows)*Q.Cols+I div Q.Rows] else Result:=Q end;
function SelectorIndices(const S:TArraySelector; Limit:Integer):TIndexList;
var I,N,Used:Integer; Q:TQuantity;
begin
 Result:=nil;
 if S.All then begin SetLength(Result,Limit); for I:=0 to Limit-1 do Result[I]:=I; Exit end;
 RequireReal(S.Value); if not Compatible(S.Value,Scalar(0)) then raise Exception.Create('Indices must be dimensionless');
 N:=EntryCount(S.Value); SetLength(Result,N);
 if S.Value.IsLogical then begin
 Used:=0;
 for I:=0 to N-1 do begin
 Q:=ColumnEntry(S.Value,I); RequireScalar(Q);
 if not Compatible(Q,Scalar(0)) or ((Q.V<>0) and (Q.V<>1)) then raise Exception.Create('Invalid logical mask');
 if Q.V<>0 then begin if I>=Limit then raise Exception.Create('Logical mask selects beyond array bounds'); Result[Used]:=I; Inc(Used) end;
 end;
 SetLength(Result,Used); Exit;
 end;
 for I:=0 to N-1 do begin
 Q:=ColumnEntry(S.Value,I); RequireScalar(Q);
 if not Compatible(Q,Scalar(0)) or IsNan(Q.V) or IsInfinite(Q.V) or (Q.V<1) or (Q.V>MaxArrayElements) or (Q.V<>Trunc(Q.V)) then raise Exception.Create('Indices must be positive dimensionless integers');
 if Q.V>Limit then raise Exception.Create('Index exceeds array bounds'); Result[I]:=Trunc(Q.V)-1;
 end;
end;
function SelectArray(const A:TQuantity; const Selectors:TArraySelectors):TArraySelection;
var First,Second:TIndexList; I,R,C,N,V:Integer; SourceVector,IndexVector:Boolean;
begin
 Result:=Default(TArraySelection);
 if not (Length(Selectors) in [1,2]) then raise Exception.Create('Use A(indices) or A(rows, columns)');
 if Length(Selectors)=1 then begin
 First:=SelectorIndices(Selectors[0],EntryCount(A)); N:=Length(First);
 Result.ScalarResult:=not Selectors[0].All and not Selectors[0].Value.IsVector and not Selectors[0].Value.IsLogical;
 if Selectors[0].All then begin Result.Rows:=N; Result.Cols:=1 end
 else begin
 SourceVector:=A.IsVector and ((A.Rows=1) or (A.Cols=1));
 IndexVector:=not Selectors[0].Value.IsVector or (Selectors[0].Value.Rows=1) or (Selectors[0].Value.Cols=1);
 if SourceVector and IndexVector then begin
 if A.Rows=1 then begin Result.Rows:=1; Result.Cols:=N end else begin Result.Rows:=N; Result.Cols:=1 end;
 end else if Selectors[0].Value.IsLogical then begin Result.Rows:=N; Result.Cols:=1 end
 else begin Result.Rows:=Rows(Selectors[0].Value); Result.Cols:=Cols(Selectors[0].Value) end;
 end;
 SetLength(Result.Offsets,N);
 for R:=0 to Result.Rows-1 do for C:=0 to Result.Cols-1 do begin
 I:=C*Result.Rows+R; V:=First[I];
 Result.Offsets[R*Result.Cols+C]:=(V mod Rows(A))*Cols(A)+V div Rows(A);
 end;
 end else begin
 First:=SelectorIndices(Selectors[0],Rows(A)); Second:=SelectorIndices(Selectors[1],Cols(A));
 Result.Rows:=Length(First); Result.Cols:=Length(Second);
 if Int64(Result.Rows)*Result.Cols>MaxArrayElements then raise Exception.Create('Array size limit is '+IntToStr(MaxArrayElements)+' elements');
 Result.ScalarResult:=not Selectors[0].All and not Selectors[1].All and not Selectors[0].Value.IsVector and not Selectors[1].Value.IsVector and not Selectors[0].Value.IsLogical and not Selectors[1].Value.IsLogical;
 SetLength(Result.Offsets,Result.Rows*Result.Cols);
 for R:=0 to Result.Rows-1 do for C:=0 to Result.Cols-1 do Result.Offsets[R*Result.Cols+C]:=First[R]*Cols(A)+Second[C];
 end;
end;
function ArraySlice(const A:TQuantity; const Selectors:TArraySelectors):TQuantity;
var Selection:TArraySelection; I:Integer;
begin
 Selection:=SelectArray(A,Selectors);
 if Selection.ScalarResult then Exit(Element(A,Selection.Offsets[0]));
 Result:=ArrayValue(Selection.Rows,Selection.Cols); Result.D:=A.D; Result.IsLogical:=A.IsLogical;
 for I:=0 to High(Selection.Offsets) do Result.Items[I]:=Element(A,Selection.Offsets[I]);
end;
procedure AssignSlice(var A:TQuantity; const Selectors:TArraySelectors; var Value:TQuantity);
var Selection:TArraySelection; I,J,N,Count:Integer; Item:TQuantity;
begin
 Selection:=SelectArray(A,Selectors); N:=Length(Selection.Offsets); Count:=EntryCount(Value);
 if Count<>1 then begin
 if Count<>N then raise Exception.Create('Slice assignment sizes must agree; array deletion is not supported');
 if (N>0) and (Length(Selectors)=2) and ((Rows(Value)<>Selection.Rows) or (Cols(Value)<>Selection.Cols)) then raise Exception.Create('Slice assignment rows and columns must agree');
 end;
 AlignZeroDimensions(Value,A);
 if not Compatible(A,Value) then raise Exception.Create('Slice assignment requires compatible dimensions');
 { Validate everything before copying or writing; aliasing RHS arrays stay unchanged. }
 if A.IsVector then A.Items:=Copy(A.Items);
 for I:=0 to N-1 do begin
 J:=(I mod Selection.Rows)*Selection.Cols+I div Selection.Rows;
 if Count=1 then Item:=Element(Value,0) else Item:=ColumnEntry(Value,I);
 if A.IsLogical then Item:=BooleanValue(Item.V<>0) else Item.IsLogical:=False;
 if not A.IsVector then A:=Item else A.Items[Selection.Offsets[J]]:=Item;
 end;
end;
function UnitSuffix(const Q:TQuantity):string;
begin Result:=DimText(Q); if Result<>'' then Result:='*('+Result+')' end;
function ArgArray(const Args:TQuantities):TQuantity;
begin if Length(Args)=0 then raise Exception.Create('Missing array argument'); Result:=Args[0] end;
function QuantityLiteral(const Q:TQuantity):string;
var F:TFormatSettings;
begin F:=DefaultFormatSettings; F.DecimalSeparator:='.'; if Q.Im<>0 then Result:='complex('+FloatToStrF(Q.V,ffGeneral,17,0,F)+','+FloatToStrF(Q.Im,ffGeneral,17,0,F)+')'+UnitSuffix(Q) else Result:=FloatToStrF(Q.V,ffGeneral,17,0,F)+UnitSuffix(Q) end;
procedure NormalizeArray(var Q:TQuantity);
var I:Integer; Reference,Item:TQuantity; AllLogical:Boolean;
begin
 if Length(Q.Items)=0 then Exit;
 Reference:=Scalar(0); AllLogical:=True;
 for I:=0 to High(Q.Items) do begin
 Item:=Q.Items[I]; AllLogical:=AllLogical and Item.IsLogical; RequireScalar(Item); AlignZeroDimensions(Reference,Item);
 if not Compatible(Reference,Item) then raise Exception.Create('Array elements require compatible dimensions'); Reference:=Item;
 end;
 Q.D:=Reference.D; Q.IsLogical:=AllLogical;
 if not AllLogical then for I:=0 to High(Q.Items) do Q.Items[I].IsLogical:=False;
 for I:=0 to High(Q.Items) do if (Q.Items[I].V=0) and Compatible(Q.Items[I],Scalar(0)) then Q.Items[I].D:=Reference.D;
end;

function ElementwiseBuiltin(const N:string):Boolean;
begin
 case N of
 'logical','sqrt','abs','sin','cos','tan','cot','sec','csc','asin','acos','atan','acot','asec','acsc',
 'sind','cosd','tand','cotd','secd','cscd','asind','acosd','atand','acotd','asecd','acscd',
 'deg2rad','rad2deg','exp','ln','log','log10','floor','ceil','round':Result:=True;
 else Result:=False end;
end;

function Comparison(A,B:TQuantity; const Op:string):TQuantity;
var I:Integer; Yes:Boolean;
begin
 RequireNumeric(A); RequireNumeric(B);
 if not ((Op='==') or (Op='~=') or (Op='!=')) then begin RequireReal(A); RequireReal(B) end;
 AlignZeroDimensions(A,B);
 if not Compatible(A,B) then raise Exception.Create('Comparison requires compatible dimensions');
 if A.IsVector or B.IsVector then begin
 if A.IsVector and B.IsVector and ((A.Rows<>B.Rows) or (A.Cols<>B.Cols)) then raise Exception.Create('Comparison array dimensions must agree');
 if A.IsVector then Result:=ArrayValue(A.Rows,A.Cols) else Result:=ArrayValue(B.Rows,B.Cols);
 Result.IsLogical:=True; for I:=0 to High(Result.Items) do Result.Items[I]:=Comparison(Element(A,I),Element(B,I),Op); Exit;
 end;
 case Op of
 '==':Yes:=(A.V=B.V) and (A.Im=B.Im); '~=','!=':Yes:=(A.V<>B.V) or (A.Im<>B.Im);
 '<':Yes:=A.V<B.V; '>':Yes:=A.V>B.V; '<=':Yes:=A.V<=B.V; '>=':Yes:=A.V>=B.V;
 else raise Exception.Create('Unknown comparison operator') end;
 Result:=BooleanValue(Yes);
end;
function LogicalNot(const Q:TQuantity):TQuantity;
var I:Integer;
begin
 RequireReal(Q);
 if not Compatible(Q,Scalar(0)) then raise Exception.Create('Logical negation requires dimensionless values');
 if not Q.IsVector then Exit(BooleanValue(Q.V=0));
 Result:=ArrayValue(Q.Rows,Q.Cols); Result.IsLogical:=True;
 for I:=0 to High(Result.Items) do Result.Items[I]:=LogicalNot(Q.Items[I]);
end;
function LogicalBinary(const A,B:TQuantity; IsAnd:Boolean):TQuantity;
var I:Integer;
begin
 RequireReal(A); RequireReal(B);
 if not Compatible(A,Scalar(0)) or not Compatible(B,Scalar(0)) then raise Exception.Create('Logical operators require dimensionless values');
 if A.IsVector or B.IsVector then begin
 if A.IsVector and B.IsVector and ((A.Rows<>B.Rows) or (A.Cols<>B.Cols)) then raise Exception.Create('Logical array dimensions must agree');
 if A.IsVector then Result:=ArrayValue(A.Rows,A.Cols) else Result:=ArrayValue(B.Rows,B.Cols);
 Result.IsLogical:=True; for I:=0 to High(Result.Items) do Result.Items[I]:=LogicalBinary(Element(A,I),Element(B,I),IsAnd); Exit;
 end;
 if IsAnd then Result:=BooleanValue((A.V<>0) and (B.V<>0)) else Result:=BooleanValue((A.V<>0) or (B.V<>0));
end;
