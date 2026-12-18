unit OfficeMath;
{$mode objfpc}{$H+}
interface
function OfficeMathExpression(const Source:string):string;
implementation
uses Classes,SysUtils,StrUtils,CalcUnits;
type
 TOfficeMathParser=class
  S,Token:string; P,Depth,InArray:Integer; HadSpace:Boolean;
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
function TexText(const S:string):string;
var C:Char;
begin
 Result:=''; for C in S do case C of
 '_','%','#','&','$','{','}':Result+='\'+C;
 '\':Result+='\backslash ';
 else Result+=C end;
end;
function Identifier(const Name:string; Subscript:Boolean=False):string;
var K,I:Integer; Digits:Boolean;
begin
 case Name of 'epsilon':Exit('\varepsilon '); 'varepsilon':Exit('\epsilon '); 'phi':Exit('\varphi '); 'varphi':Exit('\phi ') end;
 K:=Pos('_',Name);
 if (K>1) and (K<Length(Name)) and not Subscript then Exit(Identifier(Copy(Name,1,K-1))+'_{'+Identifier(Copy(Name,K+1,MaxInt),True)+'}');
 if AnsiMatchStr(Name,['alpha','beta','gamma','delta','epsilon','zeta','eta','theta','iota','kappa','lambda','mu','nu','xi','pi','rho','sigma','tau','upsilon','phi','chi','psi','omega','varepsilon','vartheta','varphi','varrho','varsigma','Gamma','Delta','Theta','Lambda','Xi','Pi','Sigma','Upsilon','Phi','Psi','Omega']) then Exit('\'+Name+' ');
 case Name of
 'omicron':Exit('o'); 'Alpha':Exit('A'); 'Beta':Exit('B'); 'Epsilon':Exit('E'); 'Zeta':Exit('Z'); 'Eta':Exit('H');
 'Iota':Exit('I'); 'Kappa':Exit('K'); 'Mu':Exit('M'); 'Nu':Exit('N'); 'Omicron':Exit('O'); 'Rho':Exit('P'); 'Tau':Exit('T'); 'Chi':Exit('X');
 end;
 Digits:=Name<>''; for I:=1 to Length(Name) do if not (Name[I] in ['0'..'9']) then Digits:=False;
 if Digits or ((Length(Name)=1) and (Name[1] in ['a'..'z','A'..'Z'])) then Exit(Name);
 if Subscript then Result:='\text{'+TexText(Name)+'}' else Result:='\textit{'+TexText(Name)+'}';
end;
procedure TOfficeMathParser.Next;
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
function TOfficeMathParser.Expression:string;
var Op:string;
begin
 Result:=Relation;
 while AnsiMatchStr(Token,['&','|','&&','||']) do begin Op:=Token; Next; if (Op='&') or (Op='&&') then Op:='\land' else Op:='\lor'; Result+=' '+Op+' '+Relation end;
end;
function TOfficeMathParser.Relation:string;
var Op:string;
begin
 Result:=Range;
 while AnsiMatchStr(Token,['==','~=','!=','<','>','<=','>=']) do begin
 Op:=Token; Next;
 case Op of '==':Op:='='; '~=','!=':Op:='\ne'; '<=':Op:='\le'; '>=':Op:='\ge' end;
 Result+=' '+Op+' '+Range;
 end;
end;
function TOfficeMathParser.Range:string;
var Count:Integer;
begin
 if Token=':' then begin Next; Exit(':') end;
 Result:=Sum; Count:=0;
 while Token=':' do begin Inc(Count); if Count>2 then raise Exception.Create('Too many range separators'); Next; Result+=' : '+Sum end;
end;
function TOfficeMathParser.Sum:string;
var Op:string;
begin
 Result:=Product;
 while (Token='+') or (Token='-') do begin
 if (InArray>0) and HadSpace and (P<=Length(S)) and not (S[P] in [' ',#9]) then Break;
 Op:=Token; Next; Result+=' '+Op+' '+Product;
 end;
end;
function TOfficeMathParser.Product:string;
var B,Op:string;
begin
 Result:=Unary;
 while Token<>'' do begin
 Op:=Token;
 if (InArray>0) and HadSpace and not IsUnitName(Token) and (Token[1] in ['a'..'z','A'..'Z','0'..'9','_','(']) then Break;
 if AnsiMatchStr(Op,['*','/','.*','./','\','.\']) then Next
 else if (Op='(') or (Op[1] in ['a'..'z','A'..'Z','_','0'..'9','.']) then Op:='implicit'
 else Break;
 B:=Unary;
 case Op of
 '/':Result:='\frac{'+Result+'}{'+B+'}';
 '*':Result+=' \cdot '+B;
 '.*','./':Result+=' \mathbin{\mathrm{'+Op+'}} '+B;
 '\':Result+=' \mathbin{\backslash} '+B;
 '.\':Result+=' \mathbin{.\backslash} '+B;
 else Result+='\,'+B end;
 end;
end;
function TOfficeMathParser.Unary:string;
var Op:string;
begin
 Inc(Depth); if Depth>128 then raise Exception.Create('Expression is too deeply nested');
 try
 if (Token='~') or (Token='!') then begin Next; Result:='\neg '+Unary() end
 else if (Token='+') or (Token='-') then begin Op:=Token; Next; Result:=Op+Unary() end else Result:=Power;
 finally Dec(Depth) end;
end;
function TOfficeMathParser.Power:string;
var Exponent,Op:string;
begin
 Result:=Atom;
 while (Token=chr(39)) or (Token='.'+chr(39)) do begin Next; Result:='{'+Result+'}^{\mathrm{T}}' end;
 if (Token='^') or (Token='.^') then begin
 Op:=Token; Next; Exponent:=Unary;
 if Op='.^' then Result+=' \mathbin{\text{.^}} {'+Exponent+'}' else Result:='{'+Result+'}^{'+Exponent+'}';
 end;
end;
function TOfficeMathParser.Atom:string;
var N,Args,Item,ArrayText:string; K,OldArray:Integer;
begin
 if Token='[' then begin
 Next; ArrayText:=''; Inc(InArray);
 try
 if Token<>']' then repeat
 Item:=Expression; ArrayText+=Item;
 if Token=';' then begin ArrayText+=' \\ '; Next end
 else if Token=',' then begin ArrayText+=' & '; Next end
 else if Token=']' then Break
 else if HadSpace then ArrayText+=' & ' else raise Exception.Create('Missing array separator');
 until False;
 finally Dec(InArray) end;
 if Token<>']' then raise Exception.Create('Missing array bracket'); Next;
 if ArrayText='' then Exit('\left[\right]');
 Exit('\begin{bmatrix}'+ArrayText+'\end{bmatrix}');
 end;
 if Token='(' then begin
 Next; OldArray:=InArray; InArray:=0; try Result:=Expression finally InArray:=OldArray end;
 if Token<>')' then raise Exception.Create('Missing parenthesis'); Next; Exit('\left('+Result+'\right)');
 end;
 if Token='' then raise Exception.Create('Missing operand'); N:=Token;
 if N[1] in ['0'..'9','.'] then begin
 Next; K:=Pos('e',LowerCase(N));
 if K>0 then Result:=Copy(N,1,K-1)+'\times 10^{'+Copy(N,K+1,MaxInt)+'}' else Result:=N;
 if IsUnitName(Token) then Result+='\,'+Power;
 Exit;
 end;
 if not (N[1] in ['a'..'z','A'..'Z','_']) then raise Exception.Create('Unsupported math token: '+N);
 Next;
 if Token='(' then begin
 Next; Args:=''; OldArray:=InArray; InArray:=0;
 try
 if Token<>')' then repeat Item:=Expression; if Args<>'' then Args+=', '; Args+=Item; if Token<>',' then Break; Next until False;
 finally InArray:=OldArray end;
 if Token<>')' then raise Exception.Create('Missing function parenthesis'); Next;
 if N='sqrt' then Result:='\sqrt{'+Args+'}'
 else if N='abs' then Result:='\left\lvert '+Args+'\right\rvert '
 else if Pos('_',N)>0 then Result:=Identifier(N)+'\left('+Args+'\right)'
 else Result:='\operatorname{'+TexText(N)+'}\left('+Args+'\right)';
 Exit;
 end;
 if IsUnitName(N) then Exit('\text{'+TexText(N)+'}'); Result:=Identifier(N);
end;
function OfficeMathExpression(const Source:string):string;
var Parser:TOfficeMathParser;
begin
 Parser:=TOfficeMathParser.Create;
 try
 Parser.S:=Source; Parser.P:=1; Parser.Next; Result:=Parser.Expression;
 if Parser.Token<>'' then raise Exception.Create('Unsupported expression token: '+Parser.Token);
 finally Parser.Free end;
end;
end.
