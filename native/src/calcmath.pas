unit CalcMath;
{$mode objfpc}{$H+}
interface
uses Classes;
function MathExpression(const Source:string):string; overload;
function MathExpression(const Source,VectorWidth:string; out VectorCount:Integer):string; overload;
function MathExpression(const Source,VectorWidth:string; out VectorCount:Integer; MatrixLabels:TStrings):string; overload;
implementation
uses SysUtils, StrUtils, CalcUnits;
type
 TMathParser=class
  MatrixLabels:TStrings;
  S,Token,VectorWidth:string; P,Depth,InArray,VectorCount:Integer; HadSpace:Boolean;
  procedure Next;
  function Expression:string;
  function Relation:string;
  function Range:string;
  function Sum:string;
  function Product:string;
  function Unary:string;
  function Power:string;
  function Atom:string;
 end;
function Quoted(const S:string):string;
begin Result:='"'+StringReplace(StringReplace(S,'\','\\',[rfReplaceAll]),'"','\"',[rfReplaceAll])+'"' end;
function HasArrayLayout(const S:string):Boolean;
begin Result:=(Pos('#tm-vector',S)>0) or (Pos('#tm-column-vector',S)>0) or (Pos('#tm-matrix',S)>0) end;
function IsUnitSymbol(const Name:string):Boolean;
begin Result:=IsUnitName(Name) end;
function GreekLetter(const Name:string):string;
begin
 case Name of
 'alpha':Result:='α'; 'beta':Result:='β'; 'gamma':Result:='γ'; 'delta':Result:='δ';
 'epsilon':Result:='ε'; 'zeta':Result:='ζ'; 'eta':Result:='η'; 'theta':Result:='θ';
 'iota':Result:='ι'; 'kappa':Result:='κ'; 'lambda':Result:='λ'; 'mu':Result:='μ';
 'nu':Result:='ν'; 'xi':Result:='ξ'; 'omicron':Result:='ο'; 'pi':Result:='π';
 'rho':Result:='ρ'; 'sigma':Result:='σ'; 'tau':Result:='τ'; 'upsilon':Result:='υ';
 'phi':Result:='φ'; 'chi':Result:='χ'; 'psi':Result:='ψ'; 'omega':Result:='ω';
 'Alpha':Result:='Α'; 'Beta':Result:='Β'; 'Gamma':Result:='Γ'; 'Delta':Result:='Δ';
 'Epsilon':Result:='Ε'; 'Zeta':Result:='Ζ'; 'Eta':Result:='Η'; 'Theta':Result:='Θ';
 'Iota':Result:='Ι'; 'Kappa':Result:='Κ'; 'Lambda':Result:='Λ'; 'Mu':Result:='Μ';
 'Nu':Result:='Ν'; 'Xi':Result:='Ξ'; 'Omicron':Result:='Ο'; 'Pi':Result:='Π';
 'Rho':Result:='Ρ'; 'Sigma':Result:='Σ'; 'Tau':Result:='Τ'; 'Upsilon':Result:='Υ';
 'Phi':Result:='Φ'; 'Chi':Result:='Χ'; 'Psi':Result:='Ψ'; 'Omega':Result:='Ω';
 'varepsilon':Result:='ϵ'; 'vartheta':Result:='ϑ'; 'varphi':Result:='ϕ'; 'varrho':Result:='ϱ'; 'varsigma':Result:='ς';
 else Result:='' end;
end;
function IdentifierMath(const Name:string; Subscript:Boolean=False):string;
var K,I:Integer; Digits:Boolean; Base,Suffix:string;
begin
 K:=Pos('_',Name);
 if (K>1) and (K<Length(Name)) and not Subscript then begin
 Base:=Copy(Name,1,K-1); Suffix:=Copy(Name,K+1,MaxInt);
 Exit('attach('+IdentifierMath(Base)+', br: '+IdentifierMath(Suffix,True)+')');
 end;
 Result:=GreekLetter(Name); if Result<>'' then Exit;
 Digits:=Name<>''; for I:=1 to Length(Name) do if not (Name[I] in ['0'..'9']) then Digits:=False;
 if Digits or (Length(Name)=1) and (Name[1] in ['a'..'z','A'..'Z']) then Exit(Name);
 if Subscript then Result:='upright('+Quoted(Name)+')' else Result:='italic('+Quoted(Name)+')';
end;
procedure TMathParser.Next;
var A:Integer;
begin
 HadSpace:=False;
 while (P<=Length(S)) and (S[P] in [' ',#9]) do begin HadSpace:=True; Inc(P) end;
 if P>Length(S) then begin Token:=''; Exit end;
 A:=P; Inc(P);
 if AnsiMatchStr(Copy(S,A,2),['==','~=','!=','<=','>=','&&','||']) then Inc(P)
 else if (S[A]='.') and (P<=Length(S)) and (S[P] in ['*','/','^',chr(39),'\']) then Inc(P)
 else if S[A] in ['0'..'9','.'] then begin
 while (P<=Length(S)) and (S[P] in ['0'..'9','.']) and not ((S[P]='.') and (P<Length(S)) and (S[P+1] in ['*','/','^',chr(39),'\'])) do Inc(P);
 if (P<=Length(S)) and (S[P] in ['e','E']) then begin
 Inc(P); if (P<=Length(S)) and (S[P] in ['+','-']) then Inc(P);
 while (P<=Length(S)) and (S[P] in ['0'..'9']) do Inc(P) end;
 end else if S[A] in ['a'..'z','A'..'Z','_'] then
 while (P<=Length(S)) and (S[P] in ['a'..'z','A'..'Z','_','0'..'9']) do Inc(P);
 Token:=Copy(S,A,P-A);
end;
function TMathParser.Expression:string;
var Op:string;
begin
 Result:=Relation;
 while AnsiMatchStr(Token,['&','|','&&','||']) do begin Op:=Token; Next; Result+=' op('+Quoted(Op)+') '+Relation end;
end;
function TMathParser.Relation:string;
var Op:string;
begin
 Result:=Range;
 while AnsiMatchStr(Token,['==','~=','!=','<','>','<=','>=']) do begin
 Op:=Token; Next;
 case Op of '==':Op:='='; '~=','!=':Op:='!=' end;
 Result+=' '+Op+' '+Range;
 end;
end;
function TMathParser.Range:string;
var Count:Integer;
begin
 if Token=':' then begin Next; Exit('op(":")') end;
 Result:=Sum; Count:=0;
 while Token=':' do begin Inc(Count); if Count>2 then raise Exception.Create('Too many range separators'); Next; Result+=' op(":") '+Sum end;
end;
function TMathParser.Sum:string;
var Op:string;
begin Result:=Product; while (Token='+') or (Token='-') do begin if (InArray>0) and HadSpace and (P<=Length(S)) and not (S[P] in [' ',#9]) then Break; Op:=Token; Next; Result:=Result+' '+Op+' '+Product end end;
function TMathParser.Product:string;
var B,Op:string;
begin
 Result:=Unary;
 while Token<>'' do begin
 Op:=Token;
 if (InArray>0) and HadSpace and not IsUnitSymbol(Token) and (Token[1] in ['a'..'z','A'..'Z','0'..'9','_','(']) then Break;
 if (Op='*') or (Op='/') or (Op='.*') or (Op='./') or (Op='\') or (Op='.\') then Next
 else if (Op='(') or (Op[1] in ['a'..'z','A'..'Z','_','0'..'9','.']) then Op:='implicit'
 else Break;
 B:=Unary;
 if Op='/' then begin
 if (VectorWidth<>'') and (HasArrayLayout(Result) or HasArrayLayout(B)) then
 Result:='#tm-vector-frac(($display('+Result+')$).body, ($display('+B+')$).body)'
 else Result:='frac('+Result+', '+B+')';
 end
 else if (Op='./') or (Op='.*') or (Op='\') or (Op='.\') then Result:=Result+' op('+Quoted(Op)+') '+B
 else if Op='*' then Result:=Result+' dot '+B else Result:=Result+' thin '+B;
 end;
end;
function TMathParser.Unary:string;
var Op:string;
begin
 Inc(Depth); if Depth>128 then raise Exception.Create('Expression is too deeply nested');
 try
 if (Token='~') or (Token='!') then begin Op:=Token; Next; Result:='op('+Quoted(Op)+') '+Unary() end
 else if (Token='+') or (Token='-') then begin Op:=Token; Next; Result:=Op+Unary() end else Result:=Power;
 finally Dec(Depth) end;
end;
function TMathParser.Power:string;
var Exponent,OperatorText:string;
begin
 Result:=Atom;
 while (Token=chr(39)) or (Token='.'+chr(39)) do begin
 Next;
 if (VectorWidth<>'') and HasArrayLayout(Result) then
 Result:='#tm-vector-attach(($display('+Result+')$).body, ($upright("T")$).body)'
 else Result:='attach('+Result+', tr: upright("T"))';
 end;
 if (Token='^') or (Token='.^') then begin
 OperatorText:=Token; Next; Exponent:=Unary;
 if OperatorText='.^' then Result:=Result+' op(".^") '+Exponent
 else if (VectorWidth<>'') and HasArrayLayout(Result) then
 Result:='#tm-vector-attach(($display('+Result+')$).body, ($display('+Exponent+')$).body)'
 else Result:='attach('+Result+', tr: '+Exponent+')';
 end;
end;
function TMathParser.Atom:string;
var N,Args,Item,VectorItems,MatrixItems,Info:string; K,OldArray,RowItems,MaxRowItems,ArrayStart:Integer; Matrix:Boolean;
begin
 if Token='[' then begin
 ArrayStart:=P-1; Next; Args:=''; VectorItems:=''; MatrixItems:='('; RowItems:=0; MaxRowItems:=0; Matrix:=False; Inc(InArray);
 try if Token<>']' then repeat
 Item:=Expression; Inc(RowItems); Args+=Item; VectorItems+='($display('+Item+')$).body,'; MatrixItems+='($display('+Item+')$).body,';
 if Token=';' then begin Matrix:=True; if RowItems>MaxRowItems then MaxRowItems:=RowItems; RowItems:=0; MatrixItems+='),('; Args+='; '; Next end
 else if Token=',' then begin Args+=', '; Next end
 else if Token=']' then Break
 else if HadSpace then Args+=', ' else raise Exception.Create('Missing array separator');
 until False;
 finally Dec(InArray) end;
 if Token<>']' then raise Exception.Create('Missing array bracket'); Next;
 if RowItems>MaxRowItems then MaxRowItems:=RowItems;
 Info:='none'; if MatrixLabels<>nil then begin
 Item:=MatrixLabels.Values[IntToStr(ArrayStart)]; if Item<>'' then Info:=Item;
 end;
 if Matrix then begin
 if (VectorWidth<>'') and (MaxRowItems=1) then begin
 Inc(VectorCount); Exit('#tm-column-vector(('+VectorItems+'), '+VectorWidth+', info: '+Info+')');
 end;
 if VectorWidth<>'' then begin
 Inc(VectorCount); Exit('#tm-matrix(('+MatrixItems+'),), '+VectorWidth+', info: '+Info+')');
 end;
 Exit('mat(delim: "[", '+Args+')');
 end;
 if (VectorWidth<>'') and (VectorItems<>'') then begin
 Inc(VectorCount); Exit('#tm-vector(('+VectorItems+'), '+VectorWidth+', info: '+Info+')');
 end;
 Exit('lr(['+Args+'])');
 end;
 if Token='(' then begin Next; OldArray:=InArray; InArray:=0; try Result:=Expression finally InArray:=OldArray end; if Token<>')' then raise Exception.Create('Missing parenthesis'); Next; Result:='lr(('+Result+'))'; Exit end;
 if Token='' then raise Exception.Create('Missing operand');
 N:=Token;
 if N[1] in ['0'..'9','.'] then begin
 Next; K:=Pos('e',LowerCase(N)); if K>0 then Result:=Copy(N,1,K-1)+' times 10^('+Copy(N,K+1,MaxInt)+')' else Result:=N;
 if IsUnitSymbol(Token) then Result:=Result+' thin '+Power;
 Exit end;
 if not (N[1] in ['a'..'z','A'..'Z','_']) then raise Exception.Create('Unsupported math token');
 Next;
 if Token='(' then begin
 Next; Args:=''; OldArray:=InArray; InArray:=0; try
 if Token<>')' then repeat Item:=Expression; if Args<>'' then Args+=', '; Args+=Item; if Token<>',' then Break; Next until False;
 finally InArray:=OldArray end;
 if Token<>')' then raise Exception.Create('Missing function parenthesis'); Next;
 if ((N='sqrt') or (N='abs')) and (VectorWidth<>'') and HasArrayLayout(Args) then
 Result:='#tm-vector-unary('+Quoted(N)+', ($display('+Args+')$).body)'
 else if (N='sqrt') then Result:='sqrt('+Args+')'
 else if (N='abs') then Result:='abs('+Args+')'
 else if (Pos('_',N)>0) or (GreekLetter(N)<>'') then Result:=IdentifierMath(N)+' lr(('+Args+'))'
 else Result:='op('+Quoted(N)+') lr(('+Args+'))';
 Exit end;
 if IsUnitSymbol(N) then Exit('upright('+Quoted(N)+')');
 Result:=IdentifierMath(N);
end;
function MathExpression(const Source,VectorWidth:string; out VectorCount:Integer; MatrixLabels:TStrings):string;
var Parser:TMathParser;
begin
 Parser:=TMathParser.Create;
 try Parser.S:=Source; Parser.MatrixLabels:=MatrixLabels; Parser.VectorWidth:=VectorWidth; Parser.P:=1; Parser.Next; Result:=Parser.Expression;
 if Parser.Token<>'' then raise Exception.Create('Unsupported expression');
 VectorCount:=Parser.VectorCount;
 finally Parser.Free end;
end;
function MathExpression(const Source,VectorWidth:string; out VectorCount:Integer):string;
begin Result:=MathExpression(Source,VectorWidth,VectorCount,nil) end;
function MathExpression(const Source:string):string;
var Count:Integer;
begin Result:=MathExpression(Source,'',Count) end;
end.
