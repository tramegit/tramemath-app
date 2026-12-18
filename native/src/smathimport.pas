unit SMathImport;
{$mode objfpc}{$H+}
interface
uses Classes, SysUtils, Contnrs;
type TSMathImage=class
 FileName,Data:string;end;
function ConvertSMathFileWithAssets(const FileName:string; Assets:TObjectList):string;
function ConvertSMath(const Source,SourceName:string):string;
function ConvertSMathFile(const FileName:string):string;
implementation
uses DOM, XMLRead, StrUtils, CalcMetadata, CalcDoc, CalcUnits, Base64, SHA1, Math;
type
 TExpression=class
  Kind,Text:string; Args:TObjectList;
  constructor Create(const AKind,AText:string);
  destructor Destroy; override;
 end;
 TPendingRegion=class
  Expression:TExpression; Units,Description:string; Index:Integer;
  destructor Destroy; override;
 end;
 TImporter=class
  Names,TextVariables,TextValues,Defined,DeclaredAll,Referenced,AngleVariables:TStringList; Pending:TObjectList; Reordered:Integer; Lines:TStringList;
  XML:TXMLDocument; Assets:TObjectList; InBlock:Boolean; RegionNumber:Integer;
  function Identifier(const Name:string):string;
  function Parse(Node:TDOMNode):TExpression;
  function Expr(Node:TExpression):string;
  function AngleKind(Node:TExpression):Integer;
  function DegreeExpr(Node:TExpression):string;
  procedure SetAngle(const Name:string; Kind:Integer);
  function TextCode(const Value:string):Integer;
  function Missing(Expression:TExpression):string;
  procedure DefinedBy(Expression:TExpression);
  procedure CollectSymbols(Expression:TExpression);
  procedure FlushPending;
  procedure BeginBlock;
  procedure EndBlock;
  procedure Emit(Node:TExpression; const Units,Description,Indent:string);
  procedure Picture(Node,Region:TDOMNode);
  procedure Regions(Node:TDOMNode);
  function Run(const Source,SourceName:string):string;
  constructor Create(Images:TObjectList);
  destructor Destroy; override;
 end;
function Tag(Node:TDOMNode):string;
begin if Node=nil then Exit('unknown'); Result:=UTF8Encode(Node.LocalName); if Result='' then Result:=UTF8Encode(Node.NodeName) end;
function Child(Node:TDOMNode; const Name:string):TDOMNode;
begin if Node=nil then Exit(nil); Result:=Node.FirstChild; while (Result<>nil) and (Tag(Result)<>Name) do Result:=Result.NextSibling end;
function Attribute(Node:TDOMNode; const Name:string):string;
begin Result:=''; if Node is TDOMElement then Result:=UTF8Encode(TDOMElement(Node).GetAttribute(UTF8Decode(Name))) end;
function Contents(Node:TDOMNode):string;
begin if Node=nil then Exit(''); Result:=Trim(UTF8Encode(Node.TextContent)) end;
function StringLiteral(const Value:string):string;
begin Result:='"'+StringReplace(Value,'"','""',[rfReplaceAll])+'"' end;
function DescriptionText(Node:TDOMNode):string;
var Content,P:TDOMNode;
begin
 Result:=''; if Node=nil then Exit; Content:=Child(Node,'content'); if Content=nil then Exit(Contents(Node));
 P:=Content.FirstChild;
 while P<>nil do begin
 if (P.NodeType=ELEMENT_NODE) and (Contents(P)<>'') then begin if Result<>'' then Result+=' '; Result+=Contents(P) end;
 P:=P.NextSibling;
 end;
end;
constructor TExpression.Create(const AKind,AText:string);
begin Kind:=AKind; Text:=AText; Args:=TObjectList.Create(True) end;
destructor TExpression.Destroy;
begin Args.Free; inherited end;
destructor TPendingRegion.Destroy;
begin Expression.Free; inherited end;
constructor TImporter.Create(Images:TObjectList);
begin AngleVariables:=TStringList.Create; AngleVariables.CaseSensitive:=True; DeclaredAll:=TStringList.Create; DeclaredAll.CaseSensitive:=True; Referenced:=TStringList.Create; Referenced.CaseSensitive:=True; Defined:=TStringList.Create; Defined.CaseSensitive:=True; Pending:=TObjectList.Create(True); Assets:=Images; Names:=TStringList.Create; Names.CaseSensitive:=True; TextVariables:=TStringList.Create; TextVariables.CaseSensitive:=True; TextValues:=TStringList.Create; TextValues.CaseSensitive:=True; Lines:=TStringList.Create end;
destructor TImporter.Destroy;
begin AngleVariables.Free; Referenced.Free; DeclaredAll.Free; Pending.Free; Defined.Free; XML.Free; Lines.Free; TextValues.Free; TextVariables.Free; Names.Free; inherited end;
function TImporter.Identifier(const Name:string):string;
const Greek:array[0..23] of string=('α','β','γ','δ','ε','ζ','η','θ','ι','κ','λ','μ','ν','ξ','ο','π','ρ','σ','τ','υ','φ','χ','ψ','ω');
 English:array[0..23] of string=('alpha','beta','gamma','delta','epsilon','zeta','eta','theta','iota','kappa','lambda','mu','nu','xi','omicron','pi','rho','sigma','tau','upsilon','phi','chi','psi','omega');
var I,J:Integer; Original,Candidate:string; C:Char;
begin
 if (Name='π') or (Name='pi') then Exit('pi'); I:=Names.IndexOfName(Name); if I>=0 then Exit(Names.ValueFromIndex[I]);
 Original:=Name; Candidate:=Name;
 for I:=0 to High(Greek) do Candidate:=StringReplace(Candidate,Greek[I],English[I],[rfReplaceAll]);
 Candidate:=StringReplace(Candidate,'ϕ','phi',[rfReplaceAll]); Candidate:=StringReplace(Candidate,'ϑ','theta',[rfReplaceAll]); Candidate:=StringReplace(Candidate,'ϵ','epsilon',[rfReplaceAll]);
 Candidate:=StringReplace(Candidate,'.','_',[rfReplaceAll]); Result:='';
 for I:=1 to Length(Candidate) do begin C:=Candidate[I]; if C in ['a'..'z','A'..'Z','0'..'9','_'] then Result+=C else Result+='_u'+IntToHex(Ord(C),2) end;
 if Result='' then raise Exception.Create('Empty variable name');
 if Result[1] in ['0'..'9'] then Result:='v_'+Result;
 if IsUnitName(Result) or AnsiMatchStr(Result,['pi','true','false','if','else','elseif','end','endif','while','for','function','return','break','continue','disp','plot','line','grid','hold','title','xlabel','ylabel']) then Result:='sm_'+Result;
 Candidate:=Result; J:=2;
 repeat
 I:=0; while (I<Names.Count) and (Names.ValueFromIndex[I]<>Result) do Inc(I);
 if I=Names.Count then Break;
 Result:=Candidate+'_'+IntToStr(J); Inc(J);
 until False;
 Names.Add(Original+'='+Result);
end;
function TImporter.Parse(Node:TDOMNode):TExpression;
var Stack:TObjectList; Token:TDOMNode; E:TExpression; K,N:Integer; Kind,TextValue:string;
begin
 if Node=nil then raise Exception.Create('Missing mathematical input');
 Stack:=TObjectList.Create(True);
 try
 Token:=Node.FirstChild;
 while Token<>nil do begin
 if Tag(Token)='e' then begin
 Kind:=Attribute(Token,'type'); TextValue:=Contents(Token);
 if Kind='bracket' then begin Token:=Token.NextSibling; Continue end;
 if Kind='operand' then begin
 if Attribute(Token,'style')='string' then E:=TExpression.Create('string',UTF8Encode(Token.TextContent))
 else if Attribute(Token,'style')='unit' then E:=TExpression.Create('unit',TextValue)
 else E:=TExpression.Create('atom',TextValue);
 Stack.Add(E);
 end else if (Kind='operator') or (Kind='function') then begin
 if not TryStrToInt(Attribute(Token,'args'),N) or (N<1) or (N>10000) or (N>Stack.Count) then raise Exception.Create('Invalid argument count for '+TextValue);
 E:=TExpression.Create(Kind,TextValue);
 try
 for K:=Stack.Count-N to Stack.Count-1 do E.Args.Add(Stack[K]);
 Stack.OwnsObjects:=False; for K:=1 to N do Stack.Delete(Stack.Count-1); Stack.OwnsObjects:=True;
 except E.Args.OwnsObjects:=False; E.Free; raise end;
 Stack.Add(E);
 end else raise Exception.Create('Unsupported SMath token: '+Kind);
 end;
 Token:=Token.NextSibling;
 end;
 if Stack.Count<>1 then raise Exception.Create('Invalid postfix expression');
 Result:=TExpression(Stack.Extract(Stack[0]));
 finally Stack.Free end;
end;
function TImporter.TextCode(const Value:string):Integer;
begin Result:=TextValues.IndexOf(Value); if Result<0 then Result:=TextValues.Add(Value); Inc(Result) end;
function OperatorPrecedence(Node:TExpression):Integer;
begin
 Result:=0; if Node.Kind<>'operator' then Exit;
 if Node.Args.Count=1 then Exit(6);
 case Node.Text of '|','∨':Result:=1; '&','∧':Result:=2;
 '<','>','≤','≥','≠','=','==','!=','~=','<=','>=':Result:=3;
 '+','-':Result:=4; '*','/','.*','./','·':Result:=5; '^','.^':Result:=7 end;
end;
function Unwrap(const Text:string):string;
begin Result:=Text; if (Length(Text)>1) and (Text[1]='(') and (Text[Length(Text)]=')') then Result:=Copy(Text,2,Length(Text)-2) end;
function IsDegree(Node:TExpression):Boolean;
begin Result:=(Node<>nil) and (Node.Kind='unit') and (Node.Text='°') end;

procedure TImporter.SetAngle(const Name:string; Kind:Integer);
begin AngleVariables.Values[Name]:=IntToStr(Kind) end;

{ 0 = ordinary scalar, 1 = stored decimal degrees, 2 = radians.
  Inference follows the postfix tree and the definitions already emitted;
  it never changes radian trig calls simply because another region uses degrees. }
function TImporter.AngleKind(Node:TExpression):Integer;
var A,B:Integer;
begin
 Result:=0;
 if Node.Kind='unit' then begin if IsDegree(Node) then Result:=1 else if Node.Text='rad' then Result:=2; Exit end;
 if Node.Kind='atom' then begin
  Result:=StrToIntDef(AngleVariables.Values[Node.Text],0);
  if AnsiMatchStr(Node.Text,['π','pi']) then Result:=2; Exit;
 end;
 if Node.Kind='function' then begin
  if AnsiMatchStr(Node.Text,['asin','acos','atan','atan2']) then Exit(2);
  if AnsiMatchStr(Node.Text,['asind','acosd','atand','atan2d']) then Exit(1);
  if (Node.Text='if') and (Node.Args.Count=3) then begin
   A:=AngleKind(TExpression(Node.Args[1])); B:=AngleKind(TExpression(Node.Args[2]));
   if A=B then Exit(A);
  end;
  if (Node.Args.Count>0) and AnsiMatchStr(Node.Text,['abs','round','floor','ceil','fix','min','max','mean']) then Exit(AngleKind(TExpression(Node.Args[0])));
  Exit;
 end;
 if Node.Kind<>'operator' then Exit;
 if (Node.Args.Count=1) and AnsiMatchStr(Node.Text,['+','-']) then Exit(AngleKind(TExpression(Node.Args[0])));
 if Node.Args.Count<>2 then Exit;
 A:=AngleKind(TExpression(Node.Args[0])); B:=AngleKind(TExpression(Node.Args[1]));
 if AnsiMatchStr(Node.Text,['+','-']) then begin if (A=1) or (B=1) then Exit(1); if (A=2) or (B=2) then Exit(2) end;
 if AnsiMatchStr(Node.Text,['*','.*','·']) then begin
  if IsDegree(TExpression(Node.Args[0])) or IsDegree(TExpression(Node.Args[1])) then Exit(1);
  if A=0 then Exit(B); if B=0 then Exit(A)
 end;
 if AnsiMatchStr(Node.Text,['/','./']) and (B=0) then Exit(A);
end;

function TImporter.DegreeExpr(Node:TExpression):string;
var Op:string; I:Integer;
begin
 if AngleKind(Node)=1 then Exit(Expr(Node));
 if (Node.Kind='function') and AnsiMatchStr(Node.Text,['asin','acos','atan','atan2']) then begin
  Op:=Node.Text+'d'; Result:=Op+'(';
  for I:=0 to Node.Args.Count-1 do begin if I>0 then Result+=','; Result+=Expr(TExpression(Node.Args[I])) end;
  Exit(Result+')');
 end;
 Result:='('+Expr(Node)+'*180/pi)';
end;

function TImporter.Expr(Node:TExpression):string;
var I,Rows,Cols:Integer; Op:string; F:TFormatSettings; Number:Double; A,B:TExpression;
 function Operand(Child:TExpression; RightSide:Boolean):string;
 var CP,PP:Integer; Remove:Boolean;
 begin
 Result:=Expr(Child); CP:=OperatorPrecedence(Child); PP:=OperatorPrecedence(Node); Remove:=False;
 if (CP>PP) and (PP>0) then Remove:=True;
 if (CP=PP) and (PP>0) then begin
 if not RightSide and AnsiMatchStr(Node.Text,['+','-','*','/','.*','./','·']) then Remove:=True;
 if RightSide and AnsiMatchStr(Node.Text,['^','.^']) and AnsiMatchStr(Child.Text,['^','.^']) then Remove:=True;
 end;
 if Remove then Result:=Unwrap(Result);
 end;
begin
 if Node.Kind='string' then Exit(StringLiteral(Node.Text));
 if Node.Kind='unit' then begin
 if IsDegree(Node) then Exit('1');
 if not IsUnitName(Node.Text) then raise Exception.Create('Unsupported unit: '+Node.Text);
 Exit(Node.Text);
 end;
 if Node.Kind='atom' then begin
 F:=DefaultFormatSettings; F.DecimalSeparator:='.';
 if TryStrToFloat(Node.Text,Number,F) then Exit(Node.Text);
 Exit(Identifier(Node.Text));
 end;
 Op:=Node.Text;
 if (Node.Kind='function') and (Op='mat') then begin
 if Node.Args.Count<3 then raise Exception.Create('Invalid SMath matrix');
 A:=TExpression(Node.Args[Node.Args.Count-2]); B:=TExpression(Node.Args[Node.Args.Count-1]);
 if (A.Kind<>'atom') or (B.Kind<>'atom') or not TryStrToInt(A.Text,Rows) or not TryStrToInt(B.Text,Cols) or (Rows<1) or (Cols<1) or (Int64(Rows)*Cols<>Node.Args.Count-2) then raise Exception.Create('Invalid SMath matrix dimensions');
 if (Rows>1) and (Cols>1) then raise Exception.Create('Two-dimensional SMath matrix element ordering has not been verified');
 Result:='[';
 for I:=0 to Node.Args.Count-3 do begin
 if I>0 then begin if Rows>1 then Result+='; ' else Result+=', ' end;
 Result+=Unwrap(Expr(TExpression(Node.Args[I])));
 end;
 Exit(Result+']');
 end;
 if (Node.Kind='function') and (Op='round') and (Node.Args.Count=2) then begin
 A:=TExpression(Node.Args[1]);
 if (A.Kind<>'atom') or not TryStrToInt(A.Text,I) or (I< -12) or (I>12) then raise Exception.Create('round decimal count must be an integer from -12 to 12');
 if I=0 then Exit('round('+Expr(TExpression(Node.Args[0]))+')');
 Exit('(round(('+Expr(TExpression(Node.Args[0]))+')*10^('+IntToStr(I)+'))/10^('+IntToStr(I)+'))');
 end;
 if (Node.Kind='function') and (Op<>'if') then begin
 if Op='ln' then Op:='log';
 if (Node.Args.Count=1) and AnsiMatchStr(Op,['sin','cos','tan']) and (AngleKind(TExpression(Node.Args[0]))=1) then Op+='d';
 if not AnsiMatchStr(Op,['sqrt','abs','sin','cos','tan','asin','acos','atan','atan2','sind','cosd','tand','asind','acosd','atand','atan2d','sinh','cosh','tanh','exp','log','log10','floor','ceil','round','fix','min','max','sum','mean','transpose','inv','length','numel','size','linspace']) then raise Exception.Create('Unsupported function: '+Node.Text);
 Result:=Op+'('; for I:=0 to Node.Args.Count-1 do begin if I>0 then Result+=','; Result+=Unwrap(Expr(TExpression(Node.Args[I]))) end; Exit(Result+')');
 end;
 if (Node.Args.Count=1) and AnsiMatchStr(Op,['-','+','!','¬']) then begin if Op='¬' then Op:='~'; Exit('('+Op+Expr(TExpression(Node.Args[0]))+')') end;
 if Node.Args.Count<>2 then raise Exception.Create('Unsupported expression: '+Op);
 case Op of '≤':Op:='<='; '≥':Op:='>='; '≠':Op:='~='; '≡','=':Op:='=='; '∧':Op:='&'; '∨':Op:='|'; '·':Op:='*' end;
 if not AnsiMatchStr(Op,['+','-','*','/','^','<','>','<=','>=','==','~=','!=','&','|','.*','./','.^']) then raise Exception.Create('Unsupported operator: '+Node.Text);
 A:=TExpression(Node.Args[0]); B:=TExpression(Node.Args[1]);
 if AnsiMatchStr(Op,['*','.*']) then begin
  if IsDegree(A) and (B.Kind='atom') then Exit(Expr(B));
  if IsDegree(B) and (A.Kind='atom') then Exit(Expr(A));
 end;
 if AnsiMatchStr(Op,['/','./']) and IsDegree(B) then begin
  if AngleKind(A)=1 then Exit(Expr(A));
  Exit(DegreeExpr(A));
 end;
 if AnsiMatchStr(Op,['+','-','<','>','<=','>=','==','~=','!=']) then begin
  if (AngleKind(A)=1) and (AngleKind(B)=2) then Exit('('+Expr(A)+Op+DegreeExpr(B)+')');
  if (AngleKind(A)=2) and (AngleKind(B)=1) then Exit('('+DegreeExpr(A)+Op+Expr(B)+')');
 end;
 if (A.Kind='atom') and (Names.IndexOfName(A.Text)>=0) and (TextVariables.IndexOf(Names.Values[A.Text])>=0) and (B.Kind='string') then Result:='('+Expr(A)+Op+IntToStr(TextCode(B.Text))+')'
 else Result:='('+Operand(A,False)+Op+Operand(B,True)+')';
end;
function TImporter.Missing(Expression:TExpression):string;
var I:Integer; S:string; V:Double; F:TFormatSettings;
begin
 Result:='';
 if Expression.Kind='atom' then begin
 F:=DefaultFormatSettings; F.DecimalSeparator:='.';
 if not TryStrToFloat(Expression.Text,V,F) and not AnsiMatchStr(Expression.Text,['π','pi','true','false']) and (Defined.IndexOf(Expression.Text)<0) then Result:=Expression.Text;
 Exit;
 end;
 if (Expression.Kind='operator') and (Expression.Text=':') then Exit(Missing(TExpression(Expression.Args[1])));
 if (Expression.Kind='function') and (Expression.Text='if') then Exit(Missing(TExpression(Expression.Args[0])));
 for I:=0 to Expression.Args.Count-1 do begin S:=Missing(TExpression(Expression.Args[I])); if S<>'' then begin if Result<>'' then Result+=', '; Result+=S end end;
end;
procedure TImporter.CollectSymbols(Expression:TExpression);
var I:Integer; A:TExpression; V:Double; F:TFormatSettings;
begin
 if (Expression.Kind='operator') and (Expression.Text=':') then begin
 A:=TExpression(Expression.Args[0]); if (A.Kind='atom') and (DeclaredAll.IndexOf(A.Text)<0) then DeclaredAll.Add(A.Text);
 CollectSymbols(TExpression(Expression.Args[1])); Exit;
 end;
 if Expression.Kind='atom' then begin
 F:=DefaultFormatSettings; F.DecimalSeparator:='.';
 if not TryStrToFloat(Expression.Text,V,F) and not AnsiMatchStr(Expression.Text,['π','pi','true','false']) and (Referenced.IndexOf(Expression.Text)<0) then Referenced.Add(Expression.Text);
 end;
 for I:=0 to Expression.Args.Count-1 do CollectSymbols(TExpression(Expression.Args[I]));
end;
procedure TImporter.DefinedBy(Expression:TExpression);
var I:Integer; A:TExpression;
begin
 if (Expression.Kind='operator') and (Expression.Text=':') then begin
 A:=TExpression(Expression.Args[0]); if (A.Kind='atom') and (Defined.IndexOf(A.Text)<0) then Defined.Add(A.Text);
 end;
 for I:=0 to Expression.Args.Count-1 do DefinedBy(TExpression(Expression.Args[I]));
end;
procedure TImporter.FlushPending;
var I:Integer; P:TPendingRegion; Progress:Boolean;
begin
 repeat
 Progress:=False; I:=0;
 while I<Pending.Count do begin
 P:=TPendingRegion(Pending[I]);
 if Missing(P.Expression)='' then begin
 RegionNumber:=P.Index; BeginBlock; Lines.Add('% @smath-region '+IntToStr(P.Index));
 Emit(P.Expression,P.Units,P.Description,''); DefinedBy(P.Expression); Pending.Delete(I); Progress:=True;
 end else Inc(I);
 end;
 until not Progress;
end;
procedure TImporter.BeginBlock;
begin if not InBlock then begin Lines.Add('>>'); InBlock:=True end end;
procedure TImporter.EndBlock;
begin if InBlock then begin Lines.Add('<<'); Lines.Add(''); InBlock:=False end end;
procedure TImporter.Emit(Node:TExpression; const Units,Description,Indent:string);
var A,B,C:TExpression; Name,RHS,OutputUnit,Meta,Condition:string; I:Integer; IsDefinition:Boolean; Temp:TExpression; F:TFormatSettings; LiteralValue:Double;
begin
 BeginBlock;
 if (Node.Kind='function') and (Node.Text='line') then begin
  if Node.Args.Count<3 then raise Exception.Create('Invalid SMath line block');
  A:=TExpression(Node.Args[Node.Args.Count-2]); B:=TExpression(Node.Args[Node.Args.Count-1]);
  if (A.Kind<>'atom') or (B.Kind<>'atom') or (B.Text<>'1') or (StrToIntDef(A.Text,-1)<>Node.Args.Count-2) then
   raise Exception.Create('Unsupported SMath line block layout');
  for I:=0 to Node.Args.Count-3 do Emit(TExpression(Node.Args[I]),'',Description,Indent);
  Exit;
 end;
 if (Node.Text='if') and (Node.Kind='function') then begin
 if not (Node.Args.Count in [2,3]) then raise Exception.Create('if requires two or three arguments');
 Lines.Add(Indent+'if '+Expr(TExpression(Node.Args[0])));
 Emit(TExpression(Node.Args[1]),Units,Description,Indent+'  ');
 if Node.Args.Count=3 then begin Lines.Add(Indent+'else'); Emit(TExpression(Node.Args[2]),Units,Description,Indent+'  ') end;
 Lines.Add(Indent+'endif'); Exit;
 end;
 IsDefinition:=(Node.Kind='operator') and (Node.Text=':') and (Node.Args.Count=2);
 OutputUnit:=Units; if Units='°' then OutputUnit:=''; Meta:=''; Name:=''; A:=nil;
 if IsDefinition then begin
 A:=TExpression(Node.Args[0]); B:=TExpression(Node.Args[1]);
 if A.Kind<>'atom' then raise Exception.Create('Function and indexed definitions are not supported by the SMath importer yet');
 Name:=Identifier(A.Text);
 if (B.Kind='function') and (B.Text='if') then begin
 if B.Args.Count<>3 then raise Exception.Create('A conditional value requires an else branch');
 Lines.Add(Indent+'if '+Expr(TExpression(B.Args[0])));
 for I:=1 to 2 do begin
 if I=2 then Lines.Add(Indent+'else');
 Temp:=TExpression.Create('operator',':'); Temp.Args.OwnsObjects:=False;
 try Temp.Args.Add(A); Temp.Args.Add(B.Args[I]); Emit(Temp,Units,Description,Indent+'  ') finally Temp.Free end;
 end;
 Lines.Add(Indent+'endif'); Exit;
 end;
 if B.Kind='string' then begin
 if Units<>'' then raise Exception.Create('Text cannot have a physical unit');
 if TextVariables.IndexOf(Name)<0 then TextVariables.Add(Name);
 Lines.Add(Indent+Name+' = '+IntToStr(TextCode(B.Text))+';'); Exit;
 end;
 RHS:=Unwrap(Expr(B));
 if Units='°' then RHS:=Unwrap(DegreeExpr(B));
 if Units='°' then SetAngle(A.Text,1) else SetAngle(A.Text,AngleKind(B));
 { Literal quantities retain their original display units and concise definition. }
 if (Units='') and (B.Text='*') and (B.Args.Count=2) then begin
 C:=TExpression(B.Args[1]); Temp:=TExpression(B.Args[0]);
 F:=DefaultFormatSettings; F.DecimalSeparator:='.';
 if (C.Kind='unit') and (Temp.Kind='atom') and TryStrToFloat(Temp.Text,LiteralValue,F) then begin if IsDegree(C) then OutputUnit:='' else OutputUnit:=Expr(C); RHS:=Expr(Temp) end;
 end;
 if TextVariables.IndexOf(Name)>=0 then raise Exception.Create('Mixed text and numeric assignments are unsupported: '+Name);
 RHS:=Name+' = '+RHS;
 end else if (Node.Kind='atom') and (Names.IndexOfName(Node.Text)>=0) and (TextVariables.IndexOf(Names.Values[Node.Text])>=0) then begin
 Name:=Identifier(Node.Text);
 for I:=0 to TextValues.Count-1 do begin
 if I=0 then Condition:='if ' else Condition:='elseif ';
 Lines.Add(Indent+Condition+Name+' == '+IntToStr(I+1)); Lines.Add(Indent+'  disp('+StringLiteral(TextValues[I])+')');
 end;
 if TextValues.Count>0 then Lines.Add(Indent+'endif'); Exit;
 end else if Node.Kind='string' then begin Lines.Add(Indent+'disp('+StringLiteral(Node.Text)+')'); Exit end
 else if Units='°' then RHS:=DegreeExpr(Node) else RHS:=Expr(Node);
 if (OutputUnit<>'') or (Description<>'') then begin
 if (OutputUnit='') and (Pos('%',Description)=0) then Meta:=' % '+Description
 else if Pos('%',Description)=0 then Meta:=' % '+OutputUnit+' % '+Description
 else begin
 if Indent<>'' then raise Exception.Create('Percent signs in a conditional description are unsupported');
 EndBlock; Lines.Add(Description); Lines.Add(''); BeginBlock;
 if OutputUnit<>'' then Meta:=' % '+OutputUnit+' %';
 end;
 end;
 Lines.Add(Indent+RHS+Meta);
end;
procedure TImporter.Picture(Node,Region:TDOMNode);
var Raw:TDOMNode; Encoded,Decoded,Name:string; Image:TSMathImage; I:Integer; Width,Percent:Double; F:TFormatSettings;
begin
 Raw:=Child(Node,'raw');
 if (Raw=nil) or (LowerCase(Attribute(Raw,'format'))<>'png') or (LowerCase(Attribute(Raw,'encoding'))<>'base64') then raise Exception.Create('Only embedded base64 PNG pictures are supported');
 Encoded:=Contents(Raw); Encoded:=StringReplace(StringReplace(StringReplace(StringReplace(Encoded,#10,'',[rfReplaceAll]),#13,'',[rfReplaceAll]),#9,'',[rfReplaceAll]),' ','',[rfReplaceAll]);
 Decoded:=DecodeStringBase64(Encoded,True);
 if (Length(Decoded)<24) or (Copy(Decoded,1,8)<>#137+'PNG'+#13+#10+#26+#10) then raise Exception.Create('Invalid embedded PNG picture');
 Name:='smath-image-'+SHA1Print(SHA1String(Decoded))+'.png';
 I:=0; while (I<Assets.Count) and (TSMathImage(Assets[I]).FileName<>Name) do Inc(I);
 if I=Assets.Count then begin Image:=TSMathImage.Create; Image.FileName:=Name; Image.Data:=Decoded; Assets.Add(Image) end;
 F:=DefaultFormatSettings; F.DecimalSeparator:='.'; Percent:=100;
 if TryStrToFloat(Attribute(Region,'width'),Width,F) then Percent:=EnsureRange(100*Width/749,1.0,100.0);
 EndBlock;
 Lines.Add('![SMath image '+IntToStr(RegionNumber)+']('+Name+'){width='+FloatToStrF(Percent,ffFixed,10,2,F)+'%}'); Lines.Add('');
end;
function RegionCompare(Item1,Item2:Pointer):Integer;
var X1,X2,Y1,Y2:Double; F:TFormatSettings;
begin
 F:=DefaultFormatSettings; F.DecimalSeparator:='.';
 if not TryStrToFloat(Attribute(TDOMNode(Item1),'top'),Y1,F) then Y1:=0;
 if not TryStrToFloat(Attribute(TDOMNode(Item2),'top'),Y2,F) then Y2:=0;
 if Y1<Y2 then Exit(-1); if Y1>Y2 then Exit(1);
 if not TryStrToFloat(Attribute(TDOMNode(Item1),'left'),X1,F) then X1:=0;
 if not TryStrToFloat(Attribute(TDOMNode(Item2),'left'),X2,F) then X2:=0;
 if X1<X2 then Exit(-1); if X1>X2 then Exit(1); Result:=StrToIntDef(Attribute(TDOMNode(Item1),'tramemath-order'),0)-StrToIntDef(Attribute(TDOMNode(Item2),'tramemath-order'),0);
end;
procedure TImporter.Regions(Node:TDOMNode);
var RegionsList:TList; R,N,M,TextNode:TDOMNode; I:Integer; E,U:TExpression; Units,Description,TextValue:string; Deferred:TPendingRegion;
 procedure Collect(Parent:TDOMNode);
 var C:TDOMNode;
 begin
 C:=Parent.FirstChild; while C<>nil do begin
 if Tag(C)='region' then begin RegionsList.Add(C); Collect(C) end;
 C:=C.NextSibling;
 end;
 end;
begin
 RegionsList:=TList.Create;
 try
 if Node=nil then raise Exception.Create('SMath content regions were not found');
 Collect(Node); for I:=0 to RegionsList.Count-1 do TDOMElement(RegionsList[I]).SetAttribute('tramemath-order',IntToStr(I));
 if RegionsList.Count>10000 then raise Exception.Create('SMath document has too many regions'); RegionsList.Sort(@RegionCompare);
 for I:=0 to RegionsList.Count-1 do begin
 R:=TDOMNode(RegionsList[I]); RegionNumber:=StrToInt(Attribute(R,'tramemath-order'))+1;
 try
 M:=Child(R,'math');
 if M<>nil then begin
 E:=Parse(Child(M,'input')); U:=nil;
 try
 Units:=''; N:=Child(M,'contract'); if N<>nil then begin U:=Parse(N); if IsDegree(U) then Units:='°' else Units:=Expr(U) end;
 Description:=''; N:=Child(M,'description'); if (N<>nil) and (Attribute(N,'active')<>'false') then Description:=DescriptionText(N);
 CollectSymbols(E); Deferred:=TPendingRegion.Create; Deferred.Expression:=E; E:=nil; Deferred.Units:=Units; Deferred.Description:=Description; Deferred.Index:=RegionNumber;
 if Missing(Deferred.Expression)<>'' then Inc(Reordered); Pending.Add(Deferred); FlushPending;
 finally U.Free; E.Free end;
 end else if Child(R,'picture')<>nil then Picture(Child(R,'picture'),R)
 else begin
 TextNode:=Child(R,'text'); if TextNode=nil then begin N:=Child(R,'area'); if N<>nil then TextNode:=Child(N,'title') end;
 if TextNode<>nil then begin
 TextValue:=DescriptionText(TextNode);
 if TextValue<>'' then begin EndBlock; Lines.Add(TextValue); Lines.Add('') end;
 end else if (Child(R,'area')=nil) and (Child(R,'region')=nil) then raise Exception.Create('Unsupported region type: '+Tag(R.FirstChild));
 end;
 except on Ex:Exception do raise Exception.CreateFmt('SMath region %d (top=%s): %s',[RegionNumber,Attribute(R,'top'),Ex.Message]) end;
 end;
 FlushPending; if Pending.Count>0 then raise Exception.Create('Unresolved SMath dependencies in region '+IntToStr(TPendingRegion(Pending[0]).Index)+': '+Missing(TPendingRegion(Pending[0]).Expression));
 EndBlock;
 finally RegionsList.Free end;
end;
function TImporter.Run(const Source,SourceName:string):string;
var Stream:TStringStream; M:TDocumentMetadata; Name,Original,Mapped:string; I,Decimals:Integer; Calculation:TDOMNode; Temporary:string; Image:TSMathImage; Output:TFileStream; G:TGUID;
begin
 if Length(Source)>5*1024*1024 then raise Exception.Create('SMath input exceeds 5 MB');
 if (Pos('<!DOCTYPE',UpperCase(Source))>0) or (Pos('<!ENTITY',UpperCase(Source))>0) then raise Exception.Create('SMath XML entity declarations are not supported');
 Stream:=TStringStream.Create(Source);
 try ReadXMLFile(XML,Stream) finally Stream.Free end;
 if (XML.DocumentElement=nil) or (Tag(XML.DocumentElement)<>'worksheet') then raise Exception.Create('Not a SMath worksheet');
 Name:=ChangeFileExt(ExtractFileName(SourceName),''); M:=Default(TDocumentMetadata); M.Title:=Name; M.Subtitle:='Imported from SMath: '+ExtractFileName(SourceName);
 Regions(Child(XML.DocumentElement,'regions'));
 EndBlock;
 Lines.Add('@line'); Lines.Add('Imported from '+ExtractFileName(SourceName)+'.');
 for I:=0 to Names.Count-1 do begin Original:=Names.Names[I]; Mapped:=Names.ValueFromIndex[I]; if Original<>Mapped then Lines.Add('- `'+Original+'` -> `'+Mapped+'`') end;
 if TextVariables.Count>0 then Lines.Add('Text-valued variables use numeric identifiers internally; their original messages are displayed with conditional disp commands.');
 for I:=0 to Referenced.Count-1 do if DeclaredAll.IndexOf(Referenced[I])<0 then Lines.Add('Warning: source symbol `'+Referenced[I]+'` has no definition. A conditional branch using it may not have run for the current inputs.');
 if Reordered>0 then Lines.Add('Forward references were resolved by reordering '+IntToStr(Reordered)+' mathematical regions.');
 Lines.Add('SMath angle convention: explicit degree values are stored as decimal degrees; degree-valued trigonometric arguments use sind, cosd or tand. Radian arguments retain ordinary Octave trigonometry.');
 Lines.Add('SMath compatibility: zero-valued scalar additive terms may adopt the dimensions of the other term. Nonzero terms remain unit checked.');
 Result:=WriteMetadata(Lines.Text,M); Result:=StringReplace(Result,'---'+LineEnding,'---'+LineEnding+'smath_zero: true'+LineEnding,[]);
 Calculation:=Child(Child(XML.DocumentElement,'settings'),'calculation');
 if (Calculation<>nil) and (Contents(Child(Calculation,'significantDigitsMode'))<>'true') and TryStrToInt(Contents(Child(Calculation,'precision')),Decimals) and (Decimals>=0) and (Decimals<=12) then Result:=WithDecimalPlaces(Result,Decimals);
 { Validate the whole translated calculation before creating any destination file. }
 if Assets.Count=0 then BuildDocument(Result,ExpandFileName(ChangeFileExt(SourceName,'.calc')))
 else begin
 if CreateGUID(G)<>0 then raise Exception.Create('Could not create image-validation directory');
 Temporary:=IncludeTrailingPathDelimiter(GetTempDir)+'tramemath-smath-'+GUIDToString(G);
 if not CreateDir(Temporary) then raise Exception.Create('Could not create image-validation directory');
 try
 for I:=0 to Assets.Count-1 do begin Image:=TSMathImage(Assets[I]); Output:=TFileStream.Create(Temporary+'/'+Image.FileName,fmCreate); try Output.WriteBuffer(Image.Data[1],Length(Image.Data)) finally Output.Free end end;
 BuildDocument(Result,Temporary+'/document.calc');
 finally for I:=0 to Assets.Count-1 do DeleteFile(Temporary+'/'+TSMathImage(Assets[I]).FileName); RemoveDir(Temporary) end;
 end;
end;
function ConvertSMath(const Source,SourceName:string):string;
var Importer:TImporter; Images:TObjectList;
begin
 Images:=TObjectList.Create(True); Importer:=TImporter.Create(Images);
 try Result:=Importer.Run(Source,SourceName); if Images.Count>0 then raise Exception.Create('Embedded pictures require asset-aware file import') finally Importer.Free; Images.Free end;
end;
function ConvertSMathFileWithAssets(const FileName:string; Assets:TObjectList):string;
var Stream:TFileStream; Text:string; Importer:TImporter;
begin
 Stream:=TFileStream.Create(FileName,fmOpenRead or fmShareDenyWrite);
 try
 if Stream.Size>5*1024*1024 then raise Exception.Create('SMath input exceeds 5 MB');
 SetLength(Text,Stream.Size); if Length(Text)>0 then Stream.ReadBuffer(Text[1],Length(Text));
 finally Stream.Free end;
 Importer:=TImporter.Create(Assets); try Result:=Importer.Run(Text,FileName) finally Importer.Free end;
end;
function ConvertSMathFile(const FileName:string):string;
var Images:TObjectList;
begin Images:=TObjectList.Create(True); try Result:=ConvertSMathFileWithAssets(FileName,Images); if Images.Count>0 then raise Exception.Create('Embedded pictures require asset-aware file import') finally Images.Free end end;

end.
