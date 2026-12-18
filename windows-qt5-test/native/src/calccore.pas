unit CalcCore;
{$mode objfpc}{$H+}
interface
uses Classes, SysUtils, Math;
const MaxArrayElements=262144;
type
  EArrayScalarOperation = class(Exception);
  TQuantity = record V,Im: Double; D: array[0..2] of Double; IsVector,IsLogical:Boolean; Rows,Cols:Integer; Items:array of TQuantity; FunctionRef:TObject; FunctionName,TextValue:string; IsText:Boolean end;
  TQuantities = array of TQuantity;
  TArraySelector = record All:Boolean; Value:TQuantity end;
  TArraySelectors = array of TArraySelector;
  TFunctionCall = function(const Name:string; const Args:TQuantities):TQuantity of object;
  TAnonymousReference = function(const Params,Body:string):TQuantity of object;
  TFunctionReference = function(const Name:string):TQuantity of object;
  TCalcEngine = class
  private
    Names,PreferredUnits,VariableNotes: TStringList;
    Values: array of TQuantity;
    Expr: string; P,SkipEval,VectorContextDepth,IndexSize,UnitContextDepth: Integer; InIndex:Boolean;
    function EvalUnitExpression(const S:string):TQuantity;
    function Peek: Char;
    function Logic: TQuantity;
    function LogicalAnd: TQuantity;
    function ElementOr: TQuantity;
    function ElementAnd: TQuantity;
    function Compare: TQuantity;
    function Range: TQuantity;
    function Sum: TQuantity;
    function Product: TQuantity;
    function Unary: TQuantity;
    function Exponent: TQuantity;
    function Atom: TQuantity;
    function Lookup(const N: string): TQuantity;
    function Substituted(const S:string):string;
    function ReadSelectors(const Container:TQuantity; Indexing:Boolean):TArraySelectors;
    function EvalSelectors(const S:string; const Container:TQuantity):TArraySelectors;
  public
    ShowSubstitution,SMathZeroCompatibility,AllowUnitVariables:Boolean;
    DecimalPlaces:Integer; { -1: automatic; display only, never arithmetic }
    OnConversion:procedure(const Statement,Units:string; Factor:Double; ApplyScale:Boolean) of object;
    OnFunction:TFunctionCall;
    OnFunctionReference:TFunctionReference;
    OnAnonymous:TAnonymousReference;
    constructor Create;
    destructor Destroy; override;
    function Eval(const S: string): TQuantity;
    function PreferredScale(const S:string):Double;
    procedure CopyContextFrom(Source:TCalcEngine);
    procedure ListVariables(List:TStrings);
    function VariableUnit(const Name:string):string;
    function VariableDescription(const Name:string):string;
    procedure Undefine(const N:string);
    function HasVariable(const N:string):Boolean;
    function FunctionObject(const N:string):TObject;
    procedure Define(const N: string; Q: TQuantity);
    function Statement(const S: string): string;
    function EvalOutputs(const S:string; Count:Integer):TQuantities;
    function MultipleStatement(const S:string):TStringList;
  end;
function ArrayValue(R,C:Integer):TQuantity;
function Scalar(V: Double): TQuantity;
function Compatible(A,B: TQuantity): Boolean;
procedure AlignZeroDimensions(var A,B:TQuantity);
function Num(V: Double): string;
function DisplayQuantityText(const Q:TQuantity; Scale:Double; DecimalPlaces:Integer):string;
function DimText(Q: TQuantity): string;
function QuantityText(const Q:TQuantity; Scale:Double=1):string;
procedure RequireScalar(const Q:TQuantity);
procedure RequireNumeric(const Q:TQuantity);
procedure RequireReal(const Q:TQuantity);
function ComplexQuantity(Re,Im:Double):TQuantity;
function HasImaginary(const Q:TQuantity):Boolean;
function PolynomialFormula(const Coefficients:TQuantity; const VariableName:string='x'; DecimalPlaces:Integer=-1):string;
implementation
uses EngineeringLinear,CalcUnits,SymmetricEigen,ComplexValues,PolynomialNumerics,StrUtils;
{$I calcarrays.inc}
{$I calcarrayfunctions.inc}
{$I calcpolynomials.inc}
{$I engineeringiterative.inc}
function Scalar(V: Double): TQuantity;
begin Result:=Default(TQuantity); Result.V:=V end;
function ComplexQuantity(Re,Im:Double):TQuantity;
begin Result:=Scalar(Re); Result.Im:=Im end;
function HasImaginary(const Q:TQuantity):Boolean;
var I:Integer;
begin if not Q.IsVector then Exit(Q.Im<>0); Result:=False; for I:=0 to High(Q.Items) do if Q.Items[I].Im<>0 then Exit(True) end;
procedure RequireReal(const Q:TQuantity);
begin RequireNumeric(Q); if HasImaginary(Q) then raise Exception.Create('This operation requires real values. Use real, imag or abs for complex values.') end;
function Num(V: Double): string;
var F: TFormatSettings;
begin F:=DefaultFormatSettings; F.DecimalSeparator:='.'; Result:=FloatToStrF(V,ffGeneral,10,0,F) end;
function Compatible(A,B: TQuantity): Boolean;
var I: Integer;
begin Result:=True; for I:=0 to 2 do if Abs(A.D[I]-B.D[I])>1e-9 then Result:=False end;
procedure AlignZeroDimensions(var A,B:TQuantity);
begin
 if not A.IsVector and (A.V=0) and (A.Im=0) and Compatible(A,Scalar(0)) then A.D:=B.D;
 if not B.IsVector and (B.V=0) and (B.Im=0) and Compatible(B,Scalar(0)) then B.D:=A.D;
end;
procedure RequireNumeric(const Q:TQuantity);
begin if Q.IsText then raise Exception.Create('Text is not a numeric value'); if Q.FunctionRef<>nil then raise Exception.Create('A function reference cannot be used as a numeric value.') end;
procedure RequireScalar(const Q:TQuantity);
begin RequireNumeric(Q); if Q.IsVector then raise EArrayScalarOperation.Create('This operation requires a scalar.') end;
function QuantityText(const Q:TQuantity; Scale:Double):string;
var I:Integer;
begin
 if Q.FunctionRef<>nil then Exit(Q.FunctionName);
 if not Q.IsVector then begin
 Result:=Num(Q.V/Scale); if Q.Im<>0 then begin
 if Q.V=0 then Result:='' else if Q.Im>0 then Result+=' + ' else Result+=' - ';
 if (Q.Im<0) and (Q.V=0) then Result+='-'; Result+=Num(Abs(Q.Im/Scale))+'*i';
 end; Exit end;
 Result:='['; for I:=0 to High(Q.Items) do begin if I>0 then begin if (Q.Cols>0) and (I mod Q.Cols=0) then Result+='; ' else Result+=', ' end; Result+=QuantityText(Q.Items[I],Scale) end; Result+=']';
end;
function DisplayQuantityText(const Q:TQuantity; Scale:Double; DecimalPlaces:Integer):string;
var I:Integer; ImaginaryText:string;
 function DisplayNumber(V:Double):string;
 var F:TFormatSettings;
 begin
 if DecimalPlaces<0 then Exit(Num(V));
 if DecimalPlaces>12 then raise Exception.Create('Decimal places must be between 0 and 12, or Auto.');
 F:=DefaultFormatSettings; F.DecimalSeparator:='.';
 Result:=FloatToStrF(V,ffFixed,18,DecimalPlaces,F);
 if (Length(Result)>0) and (Result[1]='-') and (StrToFloat(Result,F)=0) then Delete(Result,1,1);
 end;
begin
 if Q.FunctionRef<>nil then Exit(Q.FunctionName);
 if not Q.IsVector then begin
 Result:=DisplayNumber(Q.V/Scale); ImaginaryText:=DisplayNumber(Abs(Q.Im/Scale));
 if (Q.Im<>0) and (ImaginaryText<>'0') then begin
 if Q.V=0 then Result:='' else if Q.Im>0 then Result+=' + ' else Result+=' - ';
 if (Q.V=0) and (Q.Im<0) then Result+='-'; Result+=ImaginaryText+'*i';
 end; Exit;
 end;
 Result:='[';
 for I:=0 to High(Q.Items) do begin
 if I>0 then begin if (Q.Cols>0) and (I mod Q.Cols=0) then Result+='; ' else Result+=', ' end;
 Result+=DisplayQuantityText(Q.Items[I],Scale,DecimalPlaces);
 end;
 Result+=']';
end;
function DimText(Q: TQuantity): string;
const U: array[0..2] of string=('kg','m','s');
var I: Integer;
begin Result:=''; for I:=0 to 2 do if Abs(Q.D[I])>1e-9 then begin
 if Result<>'' then Result+='*'; Result+=U[I]; if Q.D[I]<>1 then Result+='^'+Num(Q.D[I]); end end;
constructor TCalcEngine.Create;
begin VariableNotes:=TStringList.Create; VariableNotes.CaseSensitive:=True; DecimalPlaces:=-1; PreferredUnits:=TStringList.Create; Names:=TStringList.Create; Names.CaseSensitive:=True end;
destructor TCalcEngine.Destroy;
begin VariableNotes.Free; PreferredUnits.Free; Names.Free; inherited end;
function UnitQ(const N:string; out Q:TQuantity):Boolean;
var U:TUnitDefinition;
begin
 Result:=FindUnit(N,U); Q:=Scalar(U.Scale); Q.D:=U.D;
end;
function TCalcEngine.Lookup(const N:string):TQuantity;
var I:Integer;
begin if (N='end') and InIndex then Exit(Scalar(IndexSize));
 I:=Names.IndexOf(N); if (UnitContextDepth=0) and (I>=0) then Exit(Values[I]);
 if UnitQ(N,Result) then Exit; if N='pi' then Exit(Scalar(Pi)); if (N='i') or (N='j') then Exit(ComplexQuantity(0,1));
 if N='true' then Exit(BooleanValue(True)); if N='false' then Exit(BooleanValue(False));
 I:=Names.IndexOf(N); if I<0 then begin
 if Assigned(OnFunctionReference) and (UnitContextDepth=0) then begin Result:=OnFunctionReference(N); if Result.FunctionRef<>nil then Exit end;
 raise Exception.Create('Unknown variable or unit: '+N);
 end; Result:=Values[I] end;
function TCalcEngine.HasVariable(const N:string):Boolean;
begin Result:=Names.IndexOf(N)>=0 end;
function TCalcEngine.FunctionObject(const N:string):TObject;
var I:Integer;
begin Result:=nil; I:=Names.IndexOf(N); if I>=0 then Result:=Values[I].FunctionRef end;
procedure TCalcEngine.ListVariables(List:TStrings);
begin List.Assign(Names) end;
function TCalcEngine.VariableUnit(const Name:string):string;
var I:Integer;
begin I:=Names.IndexOf(Name); Result:=''; if I>=0 then begin Result:=PreferredUnits[I]; if Result='' then Result:=DimText(Values[I]) end end;
function TCalcEngine.VariableDescription(const Name:string):string;
begin Result:=VariableNotes.Values[Name] end;
procedure TCalcEngine.Define(const N:string; Q:TQuantity);
var I:Integer; U:TQuantity;
begin
 if (N='') or not (N[1] in ['A'..'Z','a'..'z','_']) then raise Exception.Create('Invalid name: '+N);
 for I:=1 to Length(N) do if not (N[I] in ['A'..'Z','a'..'z','0'..'9','_']) then raise Exception.Create('Invalid name: '+N);
 if (UnitQ(N,U) and not Q.IsVector and not AllowUnitVariables) or (N='pi') or (N='true') or (N='false') or (N='end') then raise Exception.Create('Reserved name: '+N);
 I:=Names.IndexOf(N); if I<0 then begin I:=Names.Add(N); PreferredUnits.Add(''); SetLength(Values,I+1) end; Values[I]:=Q; PreferredUnits[I]:='';
end;
function TCalcEngine.Peek:Char;
begin while (P<=Length(Expr)) and (Expr[P] in [#9,' ']) do Inc(P); if P>Length(Expr) then Result:=#0 else Result:=Expr[P] end;
function TCalcEngine.PreferredScale(const S:string):Double;
var I:Integer;
begin Result:=1; I:=Names.IndexOf(Trim(S)); if (I>=0) and (PreferredUnits[I]<>'') then Result:=EvalUnitExpression(PreferredUnits[I]).V end;
function TCalcEngine.EvalUnitExpression(const S:string):TQuantity;
begin Inc(UnitContextDepth); try Result:=Eval(S) finally Dec(UnitContextDepth) end end;
procedure TCalcEngine.CopyContextFrom(Source:TCalcEngine);
var I:Integer;
begin VariableNotes.Assign(Source.VariableNotes); SMathZeroCompatibility:=Source.SMathZeroCompatibility; DecimalPlaces:=Source.DecimalPlaces; Names.Assign(Source.Names); PreferredUnits.Assign(Source.PreferredUnits); SetLength(Values,Length(Source.Values)); for I:=0 to High(Values) do Values[I]:=Source.Values[I] end;
procedure TCalcEngine.Undefine(const N:string);
var I,J:Integer;
begin
 I:=Names.IndexOf(N); if I<0 then Exit;
 Names.Delete(I); PreferredUnits.Delete(I); for J:=I to High(Values)-1 do Values[J]:=Values[J+1]; SetLength(Values,Length(Values)-1);
end;
function TCalcEngine.Range:TQuantity;
var Last,Stride,First:TQuantity; N,I:Integer; Stop:Double;
begin
 Result:=Sum; if Peek<>':' then Exit; Inc(P); First:=Result; Last:=Sum; Stride:=Scalar(1);
 if Peek=':' then begin Inc(P); Stride:=Last; Last:=Sum end
 else if not Compatible(First,Scalar(0)) then raise Exception.Create('Dimensional ranges require start:step:stop');
 if SkipEval>0 then Exit(Scalar(0));
 RequireScalar(First); RequireScalar(Last); RequireScalar(Stride); RequireReal(First); RequireReal(Last); RequireReal(Stride); AlignZeroDimensions(First,Last); AlignZeroDimensions(First,Stride);
 if not Compatible(First,Last) or not Compatible(First,Stride) then raise Exception.Create('Range values require compatible dimensions');
 if Stride.V=0 then raise Exception.Create('Range step cannot be zero');
 Stop:=(Last.V-First.V)/Stride.V; if Stop<0 then N:=0 else if Stop>MaxArrayElements-1 then raise Exception.Create('Array size limit is '+IntToStr(MaxArrayElements)+' elements') else N:=Floor(Stop+1e-10)+1;
 Result:=ArrayValue(1,N); Result.D:=First.D; for I:=0 to N-1 do begin Result.Items[I]:=First; Result.Items[I].IsLogical:=False; Result.Items[I].V+=I*Stride.V end;
end;
function TCalcEngine.Sum:TQuantity;
var B:TQuantity; C:Char;
begin Result:=Product; while Peek in ['+','-'] do begin
 if (VectorContextDepth>0) and (P>1) and (Expr[P-1] in [' ',#9]) and (P<Length(Expr)) and not (Expr[P+1] in [' ',#9]) then Break;
 C:=Peek; Inc(P); B:=Product; if SkipEval>0 then begin Result:=Scalar(0); Continue end;
 if SMathZeroCompatibility and not Result.IsVector and not B.IsVector then begin
 if Result.V=0 then Result.D:=B.D; if B.V=0 then B.D:=Result.D;
 end;
 Result:=Arithmetic(Result,B,C) end end;
function TCalcEngine.Product:TQuantity;
var B,UnitCandidate:TQuantity; C:Char; BeforeP,EndName:Integer; TokenName,Op:string;
begin Result:=Unary; while True do begin BeforeP:=P; C:=Peek;
 if (VectorContextDepth>0) and ((P>BeforeP) or ((P>1) and (Expr[P-1] in [' ',#9]))) and (C in ['a'..'z','A'..'Z','_','(']) then begin
 EndName:=P; while (EndName<=Length(Expr)) and (Expr[EndName] in ['a'..'z','A'..'Z','0'..'9','_']) do Inc(EndName);
 TokenName:=Copy(Expr,P,EndName-P); if not UnitQ(TokenName,UnitCandidate) or ((UnitContextDepth=0) and (Names.IndexOf(TokenName)>=0)) then Break;
 end;
 Op:=C;
 if (C='.') and (Copy(Expr,P+1,1)<>'') and (Expr[P+1] in ['*','/','\']) then begin Op:=Copy(Expr,P,2); Inc(P,2) end
 else if C in ['*','/','\'] then Inc(P) else if C in ['A'..'Z','a'..'z','_','('] then Op:='*' else Break;
 B:=Unary; if SkipEval>0 then begin Result:=Scalar(0); Continue end;
 if Op='.\' then Result:=Arithmetic(B,Result,'./') else Result:=Arithmetic(Result,B,Op) end end;
function TCalcEngine.Unary:TQuantity;
var C:Char;
begin C:=Peek; if C in ['~','!'] then begin Inc(P); Result:=Unary(); if SkipEval>0 then Exit(Scalar(0)); Result:=LogicalNot(Result); Exit end;
 if C in ['+','-'] then begin Inc(P); Result:=Unary(); if C='-' then Result:=Arithmetic(Scalar(-1),Result,'*') else Result:=Arithmetic(Scalar(1),Result,'*') end else Result:=Exponent end;
function TCalcEngine.Exponent:TQuantity;
var B:TQuantity; SavedPos:Integer; Op:string;
begin Result:=Atom;
 while True do begin SavedPos:=P;
 if (Peek=chr(39)) or (Copy(Expr,P,2)='.'+chr(39)) then begin Op:=Expr[P]; if Expr[P]='.' then Inc(P); Inc(P); Result:=Transposed(Result,Op<>'.') end else begin P:=SavedPos; Break end;
 end;
 SavedPos:=P; Op:=''; if Peek='^' then Op:='^' else if Copy(Expr,P,2)='.^' then Op:='.^';
 if Op<>'' then begin Inc(P,Length(Op)); B:=Unary; if SkipEval>0 then Exit(Scalar(0)); Result:=Arithmetic(Result,B,Op) end else P:=SavedPos end;
{ Parse each selector separately, so ':' remains local to an index slot.
  Index bounds are saved across nested calls such as A(B(end), end-1). }
function TCalcEngine.ReadSelectors(const Container:TQuantity; Indexing:Boolean):TArraySelectors;
var SavedSize,SavedDepth,Slot,Count,J,Depth:Integer; SavedIndex:Boolean;
begin
 Result:=nil; SavedSize:=IndexSize; SavedIndex:=InIndex; SavedDepth:=VectorContextDepth; VectorContextDepth:=0;
 try
 Count:=1; Depth:=0; J:=P;
 while J<=Length(Expr) do begin
 if Expr[J] in ['(','['] then Inc(Depth)
 else if Expr[J] in [')',']'] then begin if Depth=0 then Break; Dec(Depth) end
 else if (Expr[J]=',') and (Depth=0) then Inc(Count);
 Inc(J);
 end;
 if Peek<>')' then repeat
 Slot:=Length(Result); SetLength(Result,Slot+1);
 if Indexing then begin InIndex:=True; if Count=1 then begin if Container.IsVector then IndexSize:=Length(Container.Items) else IndexSize:=1 end else if Slot=0 then IndexSize:=Rows(Container) else IndexSize:=Cols(Container) end;
 if Peek=':' then begin Inc(P); Result[Slot].All:=True end else Result[Slot].Value:=Logic;
 if Peek<>',' then Break; Inc(P);
 until False;
 if Peek<>')' then raise Exception.Create('Missing closing index/function parenthesis'); Inc(P);
 finally IndexSize:=SavedSize; InIndex:=SavedIndex; VectorContextDepth:=SavedDepth end;
end;
function TCalcEngine.EvalSelectors(const S:string; const Container:TQuantity):TArraySelectors;
var SavedExpr:string; SavedP,I,Depth:Integer;
begin
 SavedExpr:=Expr; SavedP:=P;
 try
 if Length(S)>4096 then raise Exception.Create('Index expression exceeds 4096 characters');
 Depth:=0; for I:=1 to Length(S) do begin if S[I] in ['(','['] then Inc(Depth); if S[I] in [')',']'] then Dec(Depth); if Depth>64 then raise Exception.Create('Index nesting limit exceeded') end;
 Expr:=S+')'; P:=1; Result:=ReadSelectors(Container,True);
 if Peek<>#0 then raise Exception.Create('Unexpected symbol in index expression');
 finally Expr:=SavedExpr; P:=SavedP end;
end;
function TCalcEngine.Atom:TQuantity;
var Start,I,SavedP:Integer; N,Params,Body:string; F:TFormatSettings; C,QuoteChar:Char; CRoot:TComplexValue; Args,Outputs:TQuantities; Selectors:TArraySelectors; Item,Reference:TQuantity; J:Integer; HaveValue:Boolean; Columns,RowCount,RowWidth,OldDepth,BlockRows,RI,CI,Base:Integer; RowBlock,Combined:TQuantity;
 function Arg:TQuantity;
 begin if Length(Args)<>1 then raise Exception.Create(N+' requires one argument'); Result:=Args[0]; RequireScalar(Result) end;
 function Angle:Double;
 begin RequireReal(Arg); Result:=Arg.V; if not Compatible(Arg,Scalar(0)) then raise Exception.Create('Function requires a dimensionless value') end;
begin
 C:=Peek;
 if C in [chr(39),'"'] then begin
  QuoteChar:=C; Inc(P); Result:=Scalar(0); Result.IsText:=True;
  while P<=Length(Expr) do begin
   C:=Expr[P]; Inc(P); if C=QuoteChar then begin if (P<=Length(Expr)) and (Expr[P]=QuoteChar) then Inc(P) else Exit end;
   Result.TextValue+=C
  end; raise Exception.Create('Unterminated text argument')
 end;
 if C='@' then begin
  Inc(P); if Peek='(' then begin
   Inc(P); Start:=P; while (P<=Length(Expr)) and (Expr[P]<>')') do Inc(P);
   if P>Length(Expr) then raise Exception.Create('Missing anonymous function parameter close');
   Params:=Copy(Expr,Start,P-Start); Inc(P); Start:=P; J:=0;
   while P<=Length(Expr) do begin
    C:=Expr[P]; if C in ['(','['] then Inc(J)
    else if C in [')',']'] then begin if J=0 then Break; Dec(J) end
    else if (J=0) and (C=',') then Break;
    Inc(P)
   end;
   Body:=Trim(Copy(Expr,Start,P-Start)); if SkipEval>0 then Exit(Scalar(0));
   if not Assigned(OnAnonymous) then raise Exception.Create('Anonymous function needs a program context');
   Exit(OnAnonymous(Params,Body))
  end else begin
   Start:=P; while (P<=Length(Expr)) and (Expr[P] in ['a'..'z','A'..'Z','_','0'..'9']) do Inc(P);
   if SkipEval>0 then Exit(Scalar(0)); if not Assigned(OnFunctionReference) then raise Exception.Create('Function handle needs a program context');
   Result:=OnFunctionReference(Copy(Expr,Start,P-Start)); if Result.FunctionRef=nil then raise Exception.Create('Unknown function handle'); Exit
  end
 end;
 if C='[' then begin
 Result:=ArrayValue(0,0); RowBlock:=ArrayValue(0,0); Inc(P);
 if Peek<>']' then repeat
 Inc(VectorContextDepth); try Item:=Logic finally Dec(VectorContextDepth) end;
 if (Rows(Item)>0) and (Cols(Item)>0) then begin
  if EntryCount(RowBlock)=0 then begin RowBlock:=ArrayValue(Rows(Item),Cols(Item)); for RI:=0 to High(RowBlock.Items) do RowBlock.Items[RI]:=Element(Item,RI) end
  else begin
   if Rows(RowBlock)<>Rows(Item) then raise Exception.Create('Horizontal concatenation requires equal row counts');
   Combined:=ArrayValue(Rows(RowBlock),Cols(RowBlock)+Cols(Item));
   for RI:=0 to Rows(Combined)-1 do begin
    for CI:=0 to Cols(RowBlock)-1 do Combined.Items[RI*Cols(Combined)+CI]:=RowBlock.Items[RI*Cols(RowBlock)+CI];
    for CI:=0 to Cols(Item)-1 do Combined.Items[RI*Cols(Combined)+Cols(RowBlock)+CI]:=Element(Item,RI*Cols(Item)+CI)
   end; RowBlock:=Combined
  end
 end;
 C:=Peek;
 if (C=';') or (C=']') then begin
  if EntryCount(RowBlock)>0 then begin
   if EntryCount(Result)=0 then Result:=RowBlock
   else begin
    if Cols(Result)<>Cols(RowBlock) then raise Exception.Create('Matrix rows must have equal lengths');
    Combined:=ArrayValue(Rows(Result)+Rows(RowBlock),Cols(Result));
    for RI:=0 to High(Result.Items) do Combined.Items[RI]:=Result.Items[RI];
    Base:=Length(Result.Items); for RI:=0 to High(RowBlock.Items) do Combined.Items[Base+RI]:=RowBlock.Items[RI]; Result:=Combined
   end
  end;
  RowBlock:=ArrayValue(0,0); if C=']' then Break; Inc(P)
 end else if C=',' then Inc(P)
 else if (P<=1) or not (Expr[P-1] in [' ',#9]) then raise Exception.Create('Separate array entries with spaces or commas');
 until False;
 if Peek<>']' then raise Exception.Create('Missing closing array bracket'); Inc(P);
 if EntryCount(Result)=0 then Result:=ArrayValue(1,0);
 if SkipEval=0 then NormalizeArray(Result);
 Exit;
 end;
 if C='(' then begin Inc(P); OldDepth:=VectorContextDepth; VectorContextDepth:=0; try Result:=Logic finally VectorContextDepth:=OldDepth end; if Peek<>')' then raise Exception.Create('Missing closing parenthesis'); Inc(P); Exit end;
 if C in ['0'..'9','.'] then begin
 Start:=P; while (P<=Length(Expr)) and (Expr[P] in ['0'..'9','.']) and not ((Expr[P]='.') and (P<Length(Expr)) and (Expr[P+1] in ['*','/','^',chr(39),'\'])) do Inc(P);
 if (P<=Length(Expr)) and (Expr[P] in ['e','E']) then begin Inc(P); if Peek in ['+','-'] then Inc(P); while (P<=Length(Expr)) and (Expr[P] in ['0'..'9']) do Inc(P) end;
 F:=DefaultFormatSettings; F.DecimalSeparator:='.'; Result:=Scalar(StrToFloat(Copy(Expr,Start,P-Start),F));
 { A numeric literal followed by a unit is one quantity, including when it
   appears after division: d/100cm means d/(100 cm). }
 SavedP:=P; C:=Peek;
 if C in ['a'..'z','A'..'Z','_'] then begin
 J:=P; while (J<=Length(Expr)) and (Expr[J] in ['a'..'z','A'..'Z','0'..'9','_']) do Inc(J);
 N:=Copy(Expr,P,J-P);
 if (N='i') or (N='j') then begin Result.Im:=Result.V; Result.V:=0; P:=J end
 else if UnitQ(N,Item) then begin Inc(UnitContextDepth); try Item:=Exponent finally Dec(UnitContextDepth) end; Result.V*=Item.V; for I:=0 to 2 do Result.D[I]+=Item.D[I] end
 else P:=SavedP;
 end else P:=SavedP;
 Exit end;
 if C in ['a'..'z','A'..'Z','_'] then begin Start:=P; Inc(P);
 while (P<=Length(Expr)) and (Expr[P] in ['a'..'z','A'..'Z','0'..'9','_']) do Inc(P);
 N:=Copy(Expr,Start,P-Start);
 SavedP:=P; C:=Peek; if (C<>'(') or ((VectorContextDepth>0) and (P>SavedP)) then begin P:=SavedP; if SkipEval>0 then Exit(Scalar(0)); Exit(Lookup(N)) end;
 Inc(P); Item:=Scalar(0); HaveValue:=(SkipEval=0) and (Names.IndexOf(N)>=0) and (UnitContextDepth=0); if HaveValue then Item:=Lookup(N);
 Selectors:=ReadSelectors(Item,HaveValue and (Item.FunctionRef=nil));
 if SkipEval>0 then Exit(Scalar(0));
 if HaveValue and (Item.FunctionRef=nil) then Exit(ArraySlice(Item,Selectors));
 SetLength(Args,Length(Selectors)); for I:=0 to High(Selectors) do begin
 if Selectors[I].All then raise Exception.Create('Bare colon is only valid in array indexing'); Args[I]:=Selectors[I].Value;
 end;
 if IterativeBuiltin(N,Args,OnFunction,Result) then Exit;
 HaveValue:=HaveValue and (Item.FunctionRef<>nil);
 for I:=0 to High(Args) do HaveValue:=HaveValue or (Args[I].FunctionRef<>nil);
 if HaveValue then begin
 if not Assigned(OnFunction) then raise Exception.Create('Function references require a program context.');
 try Exit(OnFunction(N,Args)) except on E:EArrayScalarOperation do begin
 if (Item.FunctionRef=nil) or (Length(Args)<>1) or not Args[0].IsVector then raise;
 Result:=ArrayValue(Args[0].Rows,Args[0].Cols); SetLength(Outputs,1);
 for I:=0 to High(Args[0].Items) do begin Outputs[0]:=Args[0].Items[I]; Result.Items[I]:=OnFunction(N,Outputs) end;
 NormalizeArray(Result); Exit;
 end end;
 end;
 { Prefer whole-array user functions (including slices and reductions), while
   retaining automatic scalar evaluation for scalar-only function bodies. }
 { Scalar built-ins are evaluated element-wise for homogeneous arrays. }
 if PolynomialBuiltin(N,Args,1,Outputs) then Exit(Outputs[0]);
 if ArrayBuiltin(N,Args,1,Outputs) then Exit(Outputs[0]);
 if (Length(Args)=1) and Args[0].IsVector and (N<>'min') and (N<>'max') and (N<>'transpose') and (N<>'inv') and (N<>'length') and (N<>'numel') and (N<>'size') then begin
 if not ElementwiseBuiltin(N) then begin
 if not Assigned(OnFunction) then raise Exception.Create('Unknown function: '+N);
 try Exit(OnFunction(N,Args)) except on E:EArrayScalarOperation do begin end end;
 end;
 Result:=ArrayValue(Args[0].Rows,Args[0].Cols); Result.IsLogical:=N='logical'; for I:=0 to High(Result.Items) do begin Item:=Args[0].Items[I]; Result.Items[I]:=Eval(N+'('+QuantityLiteral(Item)+')') end;
 NormalizeArray(Result); Exit end;
 case N of
 'logical':Result:=BooleanValue(Angle<>0);
 'transpose':begin if Length(Args)<>1 then raise Exception.Create('transpose requires one argument'); Result:=Transposed(ArgArray(Args)) end;
 'inv':begin if Length(Args)<>1 then raise Exception.Create('inv requires one argument'); Result:=Inverse(ArgArray(Args)) end;
 'length':begin if Length(Args)<>1 then raise Exception.Create('length requires one argument'); Item:=ArgArray(Args); Result:=Scalar(Max(Rows(Item),Cols(Item))) end;
 'numel':begin if Length(Args)<>1 then raise Exception.Create('numel requires one argument'); Item:=ArgArray(Args); if Item.IsVector then Result:=Scalar(Length(Item.Items)) else Result:=Scalar(1) end;
 'size':begin if not (Length(Args) in [1,2]) then raise Exception.Create('size requires one or two arguments'); Item:=ArgArray(Args); if Length(Args)=2 then begin RequireScalar(Args[1]); if not Compatible(Args[1],Scalar(0)) then raise Exception.Create('size dimension must be dimensionless'); if Args[1].V=1 then Result:=Scalar(Rows(Item)) else if Args[1].V=2 then Result:=Scalar(Cols(Item)) else raise Exception.Create('size dimension must be 1 or 2') end else begin Result:=ArrayValue(1,2); Result.Items[0]:=Scalar(Rows(Item)); Result.Items[1]:=Scalar(Cols(Item)) end end;
 'linspace':begin if not (Length(Args) in [2,3]) then raise Exception.Create('linspace requires two endpoints and an optional count'); Item:=Args[0]; Reference:=Args[1]; RequireScalar(Item); RequireScalar(Reference); RequireReal(Item); RequireReal(Reference); AlignZeroDimensions(Item,Reference); if not Compatible(Item,Reference) then raise Exception.Create('linspace endpoints require compatible dimensions'); J:=100; if Length(Args)=3 then begin RequireScalar(Args[2]); RequireReal(Args[2]); if not Compatible(Args[2],Scalar(0)) or (Args[2].V<0) or (Args[2].V>MaxArrayElements) or (Args[2].V<>Trunc(Args[2].V)) then raise Exception.Create('Invalid linspace count'); J:=Trunc(Args[2].V) end; Result:=ArrayValue(1,J); Result.D:=Item.D; Item.IsLogical:=False; Reference.IsLogical:=False; for I:=0 to J-1 do begin Result.Items[I]:=Item; if J=1 then Result.Items[I]:=Reference else Result.Items[I].V:=Item.V+(Reference.V-Item.V)*I/(J-1) end end;
 'sqrt':begin Result:=Arg; Result.IsLogical:=False; if (Result.Im<>0) or (Result.V<0) then begin CRoot:=CSqrt(CV(Result.V,Result.Im)); Result.V:=CRoot.Re; Result.Im:=CRoot.Im end else Result.V:=Sqrt(Result.V); for I:=0 to 2 do Result.D[I]/=2 end;
 'abs':begin Result:=Arg; Result.IsLogical:=False; Result.V:=Hypot(Result.V,Result.Im); Result.Im:=0 end;
 'sin':Result:=Scalar(Sin(Angle)); 'cos':Result:=Scalar(Cos(Angle)); 'tan':Result:=Scalar(Tan(Angle));
 'cot':Result:=Scalar(1/Tan(Angle)); 'sec':Result:=Scalar(1/Cos(Angle)); 'csc':Result:=Scalar(1/Sin(Angle));
 'acot':Result:=Scalar(ArcTan2(1,Angle)); 'asec':Result:=Scalar(ArcCos(1/Angle)); 'acsc':Result:=Scalar(ArcSin(1/Angle));
 'asin':Result:=Scalar(ArcSin(Angle)); 'acos':Result:=Scalar(ArcCos(Angle)); 'atan':Result:=Scalar(ArcTan(Angle));
 'sind':Result:=Scalar(Sin(DegToRad(Angle))); 'cosd':Result:=Scalar(Cos(DegToRad(Angle)));
 'tand':begin if Abs(Cos(DegToRad(Angle)))<1e-14 then raise Exception.Create('tand is undefined at this angle'); Result:=Scalar(Tan(DegToRad(Angle))) end;
 'asind':Result:=Scalar(RadToDeg(ArcSin(Angle))); 'acosd':Result:=Scalar(RadToDeg(ArcCos(Angle))); 'atand':Result:=Scalar(RadToDeg(ArcTan(Angle)));
 'cotd':begin if Abs(Sin(DegToRad(Angle)))<1e-14 then raise Exception.Create('cotd is undefined at this angle'); Result:=Scalar(1/Tan(DegToRad(Angle))) end;
 'secd':begin if Abs(Cos(DegToRad(Angle)))<1e-14 then raise Exception.Create('secd is undefined at this angle'); Result:=Scalar(1/Cos(DegToRad(Angle))) end;
 'cscd':begin if Abs(Sin(DegToRad(Angle)))<1e-14 then raise Exception.Create('cscd is undefined at this angle'); Result:=Scalar(1/Sin(DegToRad(Angle))) end;
 'acotd':Result:=Scalar(RadToDeg(ArcTan2(1,Angle)));
 'asecd':Result:=Scalar(RadToDeg(ArcCos(1/Angle))); 'acscd':Result:=Scalar(RadToDeg(ArcSin(1/Angle)));
 'atan2','atan2d':begin
 if Length(Args)<>2 then raise Exception.Create(N+' requires two arguments'); RequireScalar(Args[0]); RequireScalar(Args[1]); RequireReal(Args[0]); RequireReal(Args[1]);
 if not Compatible(Args[0],Args[1]) then raise Exception.Create('atan2 requires compatible dimensions');
 Result:=Scalar(ArcTan2(Args[0].V,Args[1].V)); if N='atan2d' then Result.V:=RadToDeg(Result.V) end;
 'deg2rad':Result:=Scalar(DegToRad(Angle)); 'rad2deg':Result:=Scalar(RadToDeg(Angle));
 'exp':Result:=Scalar(Exp(Angle)); 'ln','log':Result:=Scalar(Ln(Angle)); 'log10':Result:=Scalar(Log10(Angle));
 'floor':Result:=Scalar(Floor(Angle)); 'ceil':Result:=Scalar(Ceil(Angle)); 'round':Result:=Scalar(Round(Angle));
 else begin if not Assigned(OnFunction) then raise Exception.Create('Unknown function: '+N); Result:=OnFunction(N,Args) end end;
 Exit end;
 raise Exception.CreateFmt('Invalid expression at position %d',[P]);
end;
function TCalcEngine.Compare:TQuantity;
var B:TQuantity; Op:string;
begin
 Result:=Range; Peek;
 Op:=''; if Copy(Expr,P,2)='==' then Op:='==' else if Copy(Expr,P,2)='~=' then Op:='~='
 else if Copy(Expr,P,2)='!=' then Op:='!=' else if Copy(Expr,P,2)='<=' then Op:='<=' else if Copy(Expr,P,2)='>=' then Op:='>='
 else if Peek in ['<','>'] then Op:=Peek;
 if Op='' then Exit; Inc(P,Length(Op)); B:=Range; if SkipEval>0 then Exit(Scalar(0)); Result:=Comparison(Result,B,Op);
end;
function TCalcEngine.ElementAnd:TQuantity;
var B:TQuantity;
begin
 Result:=Compare;
 while (Peek='&') and (Copy(Expr,P,2)<>'&&') do begin Inc(P); B:=Compare; if SkipEval=0 then Result:=LogicalBinary(Result,B,True) else Result:=Scalar(0) end;
end;
function TCalcEngine.ElementOr:TQuantity;
var B:TQuantity;
begin
 Result:=ElementAnd;
 while (Peek='|') and (Copy(Expr,P,2)<>'||') do begin Inc(P); B:=ElementAnd; if SkipEval=0 then Result:=LogicalBinary(Result,B,False) else Result:=Scalar(0) end;
end;
function TCalcEngine.LogicalAnd:TQuantity;
var B:TQuantity; Suppress:Boolean;
begin
 Result:=ElementOr; Peek;
 while Copy(Expr,P,2)='&&' do begin
 if SkipEval=0 then begin RequireScalar(Result); RequireReal(Result); if not Compatible(Result,Scalar(0)) then raise Exception.Create('Logical operator requires dimensionless values') end;
 Inc(P,2); Suppress:=(SkipEval>0) or (Result.V=0); if Suppress then Inc(SkipEval);
 try B:=ElementOr finally if Suppress then Dec(SkipEval) end;
 if SkipEval>0 then Result:=Scalar(0) else begin
 RequireScalar(B); RequireReal(B); if not Compatible(B,Scalar(0)) then raise Exception.Create('Logical operator requires dimensionless values');
 Result:=BooleanValue((Result.V<>0) and (B.V<>0)) end; Peek;
 end;
end;
function TCalcEngine.Logic:TQuantity;
var B:TQuantity; Suppress:Boolean;
begin
 Result:=LogicalAnd; Peek;
 while Copy(Expr,P,2)='||' do begin
 if SkipEval=0 then begin RequireScalar(Result); RequireReal(Result); if not Compatible(Result,Scalar(0)) then raise Exception.Create('Logical operator requires dimensionless values') end;
 Inc(P,2); Suppress:=(SkipEval>0) or (Result.V<>0); if Suppress then Inc(SkipEval);
 try B:=LogicalAnd finally if Suppress then Dec(SkipEval) end;
 if SkipEval>0 then Result:=Scalar(0) else begin
 RequireScalar(B); RequireReal(B); if not Compatible(B,Scalar(0)) then raise Exception.Create('Logical operator requires dimensionless values');
 Result:=BooleanValue((Result.V<>0) or (B.V<>0)) end; Peek;
 end;
end;
function TCalcEngine.Eval(const S:string):TQuantity;
var OldExpr:string; OldP,I,Depth:Integer;
begin
 OldExpr:=Expr; OldP:=P;
 try
 Depth:=0; for I:=1 to Length(S) do begin if S[I] in ['(','['] then Inc(Depth); if S[I] in [')',']'] then Dec(Depth); if Depth>64 then raise Exception.Create('Nesting limit of 64 parentheses exceeded') end;
 if Length(S)>4096 then raise Exception.Create('Expression exceeds 4096 characters');
 Expr:=S; P:=1; Result:=Logic; if Result.IsText then raise Exception.Create('Text is supported only as a function option'); if Peek<>#0 then raise Exception.Create('Unexpected symbol: '+Peek);
 if IsNan(Result.V) or IsInfinite(Result.V) or IsNan(Result.Im) or IsInfinite(Result.Im) then raise Exception.Create('Non-finite result');
 for I:=0 to High(Result.Items) do if IsNan(Result.Items[I].V) or IsInfinite(Result.Items[I].V) or IsNan(Result.Items[I].Im) or IsInfinite(Result.Items[I].Im) then raise Exception.Create('Non-finite array result');
 finally Expr:=OldExpr; P:=OldP end;
end;
function TCalcEngine.EvalOutputs(const S:string; Count:Integer):TQuantities;
var SavedExpr,N:string; SavedP,Start,I,J:Integer; Selectors:TArraySelectors; Args:TQuantities;
begin
 if not (Count in [1,2]) then raise Exception.Create('Use one or two output variables.');
 if Length(S)>4096 then raise Exception.Create('Expression exceeds 4096 characters');
 SavedExpr:=Expr; SavedP:=P;
 try
 Expr:=S; P:=1; Peek; Start:=P;
 while (P<=Length(Expr)) and (Expr[P] in ['a'..'z','A'..'Z','0'..'9','_']) do Inc(P);
 N:=Copy(Expr,Start,P-Start); if Peek<>'(' then raise Exception.Create('Multiple outputs require a function call.'); Inc(P);
 Selectors:=ReadSelectors(Scalar(0),False); if Peek<>#0 then raise Exception.Create('Multiple outputs require a single function call.');
 SetLength(Args,Length(Selectors)); for I:=0 to High(Selectors) do begin if Selectors[I].All then raise Exception.Create('Invalid function argument'); Args[I]:=Selectors[I].Value end;
 if not PolynomialBuiltin(N,Args,Count,Result) and not ArrayBuiltin(N,Args,Count,Result) then raise Exception.Create('This function does not support the requested outputs.');
 for I:=0 to High(Result) do begin
 if IsNan(Result[I].V) or IsInfinite(Result[I].V) or IsNan(Result[I].Im) or IsInfinite(Result[I].Im) then raise Exception.Create('Non-finite result');
 for J:=0 to High(Result[I].Items) do if IsNan(Result[I].Items[J].V) or IsInfinite(Result[I].Items[J].V) or IsNan(Result[I].Items[J].Im) or IsInfinite(Result[I].Items[J].Im) then raise Exception.Create('Non-finite array result');
 end;
 finally Expr:=SavedExpr; P:=SavedP end;
end;
function TCalcEngine.MultipleStatement(const S:string):TStringList;
var NamesList,Parts:TStringList; Header,Body,Description,N:string; ClosePos,I,J:Integer; Outputs:TQuantities; Validator:TCalcEngine;
begin
 Result:=TStringList.Create; NamesList:=TStringList.Create; Parts:=TStringList.Create;
 try
 try
 Parts.StrictDelimiter:=True; Parts.Delimiter:='%'; Parts.QuoteChar:=#0; Parts.DelimitedText:=S;
 if (Parts.Count<1) or (Parts.Count>3) then raise Exception.Create('Use expression % unit % description');
 Body:=Trim(Parts[0]); Description:=''; if Parts.Count=2 then Description:=Trim(Parts[1]);
 if Parts.Count=3 then begin Description:=Trim(Parts[2]); if Trim(Parts[1])<>'' then raise Exception.Create('Apply output units individually after a multiple assignment.'); end;
 ClosePos:=Pos(']',Body); if (ClosePos<2) or (Body[1]<>'[') then raise Exception.Create('Use [first, second] = function(arguments).');
 Header:=Copy(Body,2,ClosePos-2); Body:=Trim(Copy(Body,ClosePos+1,MaxInt));
 if (Body='') or (Body[1]<>'=') or (Copy(Body,1,2)='==') then raise Exception.Create('Missing multiple assignment equals sign.');
 Body:=Trim(Copy(Body,2,MaxInt)); ExtractStrings([',',' ',#9],[],PChar(Header),NamesList);
 if not (NamesList.Count in [1,2]) then raise Exception.Create('Use one or two output variables.');
 Validator:=TCalcEngine.Create; Validator.AllowUnitVariables:=AllowUnitVariables; try
 for I:=0 to NamesList.Count-1 do begin N:=NamesList[I]; Validator.Define(N,ArrayValue(0,0)); for J:=0 to I-1 do if NamesList[J]=N then raise Exception.Create('Duplicate output variable: '+N) end;
 finally Validator.Free end;
 Outputs:=EvalOutputs(Body,NamesList.Count);
 Validator:=TCalcEngine.Create; Validator.AllowUnitVariables:=AllowUnitVariables; try for I:=0 to High(Outputs) do Validator.Define(NamesList[I],Outputs[I]) finally Validator.Free end;
 for I:=0 to High(Outputs) do begin
 N:=NamesList[I]+' = '+DisplayQuantityText(Outputs[I],1,DecimalPlaces); Header:=DimText(Outputs[I]); if Header<>'' then N+=' '+Header;
 if Description<>'' then N+=' — '+Description; Result.Add(N);
 end;
 for I:=0 to High(Outputs) do begin
  Define(NamesList[I],Outputs[I]);
  VariableNotes.Values[NamesList[I]]:=Description;
 end;
 except Result.Free; raise end;
 finally NamesList.Free; Parts.Free end;
end;
function TCalcEngine.Substituted(const S:string):string;
var I,J,K,BeforeName:Integer; Name,Units:string; Q,UnitValue:TQuantity; UnitScale:Double; LiteralUnit:Boolean;
begin
 Result:=''; I:=1;
 while I<=Length(S) do begin
 J:=I;
 if S[I] in ['0'..'9','.'] then begin
 Inc(I); while (I<=Length(S)) and (S[I] in ['0'..'9','.']) do Inc(I);
 if (I<=Length(S)) and (S[I] in ['e','E']) then begin Inc(I); if (I<=Length(S)) and (S[I] in ['+','-']) then Inc(I); while (I<=Length(S)) and (S[I] in ['0'..'9']) do Inc(I) end;
 Result+=Copy(S,J,I-J); Continue end;
 if S[I] in ['a'..'z','A'..'Z','_'] then begin
 BeforeName:=I-1; while (BeforeName>0) and (S[BeforeName] in [' ',#9]) do Dec(BeforeName);
 Inc(I); while (I<=Length(S)) and (S[I] in ['a'..'z','A'..'Z','_','0'..'9']) do Inc(I);
 Name:=Copy(S,J,I-J); K:=Names.IndexOf(Name);
 LiteralUnit:=(BeforeName>0) and (S[BeforeName] in ['0'..'9','.']) and UnitQ(Name,UnitValue);
 J:=I; while (J<=Length(S)) and (S[J]=' ') do Inc(J);
 if (K>=0) and not LiteralUnit and ((J>Length(S)) or (S[J]<>'(')) then begin
 Q:=Values[K]; if Q.FunctionRef<>nil then begin Result+=Name; Continue end;
 UnitScale:=1; Units:=PreferredUnits[K]; if Units='' then Units:=DimText(Q) else begin UnitValue:=EvalUnitExpression(Units); UnitScale:=UnitValue.V end; Result+='('+DisplayQuantityText(Q,UnitScale,DecimalPlaces); if Units<>'' then Result+=' '+Units; Result+=')';
 end else Result+=Name;
 end else begin Result+=S[I]; Inc(I) end;
 end;
end;
// Eval has already validated the expression. Only collapse a rectangular
// list of numeric constants, never a range, concatenation or calculation.
function NumericArrayLiteral(const X:string; Count:Integer; const F:TFormatSettings):Boolean;
const Separators=[' ',#9,',',';'];
var I,Start,N,UnitStart:Integer; Value:Double;
begin
 Result:=False;
 if (Length(X)<2) or (X[1]<>'[') or (X[Length(X)]<>']') then Exit;
 I:=2; N:=0;
 while I<Length(X) do begin
  if X[I] in Separators then begin Inc(I); Continue end;
  Start:=I;
  while (I<Length(X)) and (X[I] in ['0'..'9','+','-','.','e','E']) do Inc(I);
  if not TryStrToFloat(Copy(X,Start,I-Start),Value,F) then Exit;
  while (I<Length(X)) and (X[I] in [' ',#9]) do Inc(I);
  if (I<Length(X)) and (X[I] in ['a'..'z','A'..'Z']) then begin
   UnitStart:=I;
   while (I<Length(X)) and not (X[I] in Separators) do Inc(I);
   if not IsUnitName(Copy(X,UnitStart,I-UnitStart)) then Exit
  end;
  Inc(N)
 end;
 Result:=N=Count
end;

function TCalcEngine.Statement(const S:string):string;
var Parts:TStringList; X,N,U,Descr,Shown,Compound:string; K,I,OpenIndex,Depth:Integer; Selectors:TArraySelectors; BaseName:string; Container:TQuantity; Q,Target:TQuantity; Substitution:string; LiteralValue:Double; F:TFormatSettings;
begin
 Parts:=TStringList.Create;
 try Parts.StrictDelimiter:=True; Parts.Delimiter:='%'; Parts.QuoteChar:=#0; Parts.DelimitedText:=S;
 if Parts.Count>3 then raise Exception.Create('Use expression % unit % description');
 if Parts.Count=0 then raise Exception.Create('Empty statement');
 X:=Trim(Parts[0]); U:=''; Descr:=''; if Parts.Count=2 then Descr:=Trim(Parts[1]); if Parts.Count=3 then begin U:=Trim(Parts[1]); Descr:=Trim(Parts[2]) end;
 K:=0; Depth:=0; for I:=1 to Length(X) do begin
 if X[I] in ['(','['] then Inc(Depth) else if X[I] in [')',']'] then Dec(Depth);
 if (X[I]='=') and (Depth=0) and ((I=Length(X)) or (X[I+1]<>'=')) and ((I=1) or not (X[I-1] in ['=','<','>','~','!'])) then begin K:=I; Break end;
 end; N:=''; if K>0 then begin
 N:=Trim(Copy(X,1,K-1)); X:=Trim(Copy(X,K+1,MaxInt)); Compound:='';
 if (N<>'') and (N[Length(N)] in ['+','-','*','/','\','^']) then begin Compound:=N[Length(N)]; Delete(N,Length(N),1); if (N<>'') and (N[Length(N)]='.') then begin Compound:='.'+Compound; Delete(N,Length(N),1) end; N:=Trim(N); X:='('+N+') '+Compound+' ('+X+')' end;
 end;
 Q:=Eval(X); Shown:=DimText(Q);
 if Q.FunctionRef<>nil then begin
 if U<>'' then raise Exception.Create('A function reference cannot have physical units.');
 if Pos('(',N)>0 then raise Exception.Create('Arrays of function references are not supported.');
 if N<>'' then begin Define(N,Q); VariableNotes.Values[N]:=Descr; Result:=N+' = '+X end else Result:=Q.FunctionName;
 if Descr<>'' then Result+=' — '+Descr;
 Exit;
 end;
 if U<>'' then begin Target:=EvalUnitExpression(U); RequireScalar(Target); RequireReal(Target); if Target.V=0 then raise Exception.Create('Invalid output unit');
 if Assigned(OnConversion) then OnConversion(S,U,Target.V,Compatible(Q,Scalar(0)));
 if Compatible(Q,Scalar(0)) then begin Q.IsLogical:=False; Q.D:=Target.D; Q.V*=Target.V; Q.Im*=Target.V; if Q.IsVector then begin Q.Items:=Copy(Q.Items); for I:=0 to High(Q.Items) do begin Q.Items[I].IsLogical:=False; Q.Items[I].V*=Target.V; Q.Items[I].Im*=Target.V; Q.Items[I].D:=Target.D end end end
 else if not Compatible(Q,Target) then raise Exception.Create('Incompatible requested unit: '+U);
 Shown:=U; end else Target:=Scalar(1);
 Substitution:=''; if ShowSubstitution then Substitution:=Substituted(X);
 if N<>'' then begin
 OpenIndex:=Pos('(',N);
 if OpenIndex>0 then begin
 BaseName:=Trim(Copy(N,1,OpenIndex-1)); if N[Length(N)]<>')' then raise Exception.Create('Invalid indexed assignment');
 Container:=Lookup(BaseName);
 Selectors:=EvalSelectors(Copy(N,OpenIndex+1,Length(N)-OpenIndex-1),Container);
 AssignSlice(Container,Selectors,Q);
 if U='' then Shown:=DimText(Q);
 I:=Names.IndexOf(BaseName); Values[I]:=Container;
 end else begin Define(N,Q); PreferredUnits[Names.IndexOf(N)]:=U end; if OpenIndex>0 then VariableNotes.Values[BaseName]:=Descr else VariableNotes.Values[N]:=Descr end;
 Result:=DisplayQuantityText(Q,Target.V,DecimalPlaces); if Shown<>'' then Result+=' '+Shown;
 if N<>'' then begin
 F:=DefaultFormatSettings; F.DecimalSeparator:='.';
 if TryStrToFloat(X,LiteralValue,F) or
    (Q.IsVector and NumericArrayLiteral(X,Length(Q.Items),F)) then Result:=N+' = '+Result
 else begin
 if ShowSubstitution and (Substitution<>X) and (Substitution<>'('+Result+')') then Result:=Substitution+' = '+Result;
 Result:=N+' = '+X+' = '+Result;
 end;
 end;
 if Descr<>'' then Result+=' — '+Descr;
 finally Parts.Free end;
end;
end.
