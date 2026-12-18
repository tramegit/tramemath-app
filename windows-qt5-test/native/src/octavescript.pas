unit OctaveScript;
{$mode objfpc}{$H+}
interface
uses Classes,SysUtils,CalcCore;
type
 TOctaveScript=class
 private
  Body,Notes,Scales:TStringList;
  function ConvertExpression(const Expr:string; Engine:TCalcEngine):string;
 public
  constructor Create;
  destructor Destroy; override;
  procedure Conversion(const Statement,Units:string; Factor:Double; ApplyScale:Boolean);
  procedure Append(const Line:string; Engine:TCalcEngine);
  procedure AppendBlock(Lines:TStrings; Engine:TCalcEngine);
  procedure Listing(Lines:TStrings; Imported:Boolean);
  procedure Save(const Destination:string);
 end;
function ImportOctave(const Path:string; Calculate:Boolean):string;
implementation
uses WinFileCompat,CalcUnits,StrUtils,ProgramLines;
function ImportOctave(const Path:string; Calculate:Boolean):string;
var L:TStringList; S:string;
begin
 L:=TStringList.Create;
 try
  L.LoadFromFile(Path);
  if Length(L.Text)>1024*1024-100 then raise Exception.Create('Octave file exceeds the worksheet size limit.');
  for S in L do if (Trim(S)='<<') or (Pos(#0,S)>0) then raise Exception.Create('Invalid text or a standalone << in the Octave script.');
  if Calculate then Exit('>>'+LineEnding+L.Text+'<<'+LineEnding);
  Result:='---'+LineEnding+'octave-source: true'+LineEnding+'---'+LineEnding+'>> source'+LineEnding+L.Text+'<<'+LineEnding;
 finally L.Free end;
end;
function Number(V:Double):string;
var F:TFormatSettings;
begin F:=DefaultFormatSettings; F.DecimalSeparator:='.'; Result:=FloatToStrF(V,ffGeneral,17,0,F) end;
constructor TOctaveScript.Create;
begin
 inherited;
 Body:=TStringList.Create; Notes:=TStringList.Create; Scales:=TStringList.Create;
 Notes.Sorted:=True; Notes.CaseSensitive:=True; Notes.Duplicates:=dupIgnore;
 Scales.CaseSensitive:=True; Scales.NameValueSeparator:=#1;
end;
destructor TOctaveScript.Destroy;
begin Scales.Free; Notes.Free; Body.Free; inherited end;
procedure TOctaveScript.Conversion(const Statement,Units:string; Factor:Double; ApplyScale:Boolean);
var Key,Scale:string;
begin
 Key:=Trim(Statement);
 Notes.Add('% 1 '+Units+' = '+Number(Factor)+' in SI base units.');
 if ApplyScale then Scale:=Number(Factor) else Scale:='display';
 if (Scales.Values[Key]<>'') and (Scales.Values[Key]<>Scale) then
  raise Exception.Create('Ambiguous scaling across executions: '+Key);
 Scales.Values[Key]:=Scale;
end;

function TOctaveScript.ConvertExpression(const Expr:string; Engine:TCalcEngine):string;
const Letters=['a'..'z','A'..'Z','_']; Digits=['0'..'9'];
var I,J,K,N:Integer; Name,Literal,Power:string; U:TUnitDefinition; Q:Char;
 function At(P:Integer):Char;
 begin if (P<1) or (P>N) then Result:=#0 else Result:=Expr[P] end;
 function SkipSpace(P:Integer):Integer;
 begin Result:=P; while At(Result) in [' ',#9] do Inc(Result) end;
begin
 I:=1; N:=Length(Expr); Result:='';
 while I<=N do begin
  J:=I;
  if (At(I)='"') or ((At(I)=#39) and not (At(I-1) in Letters+Digits+[')',']','.'])) then begin
   Q:=At(I); Inc(I);
   while I<=N do begin
    Inc(I);
    if At(I-1)=Q then begin if At(I)=Q then Inc(I) else Break end;
   end;
   Result+=Copy(Expr,J,I-J); Continue
  end;
  if At(I)='%' then begin Result+=Copy(Expr,I,MaxInt); Break end;
  Literal:='';
  if (At(I) in Digits) or ((At(I)='.') and (At(I+1) in Digits)) then begin
   while At(I) in Digits do Inc(I);
   if (At(I)='.') and not (At(I+1) in ['*','/','^',#39]) then begin Inc(I); while At(I) in Digits do Inc(I) end;
   if At(I) in ['e','E'] then begin
    K:=I+1; if At(K) in ['+','-'] then Inc(K);
    if At(K) in Digits then begin I:=K; while At(I) in Digits do Inc(I) end;
   end;
   Literal:=Copy(Expr,J,I-J); J:=SkipSpace(I);
  end;
  if At(J) in Letters then begin
   K:=J+1; while At(K) in Letters+Digits do Inc(K);
   Name:=Copy(Expr,J,K-J);
   if FindUnit(Name,U) and ((Literal<>'') or (not Engine.HasVariable(Name) and (At(SkipSpace(K))<>'('))) then begin
    Notes.Add('% 1 '+Name+' = '+Number(U.Scale)+' in SI base units.');
    I:=K; Power:='';
    if (Literal<>'') and (At(SkipSpace(I))='^') then begin
     K:=SkipSpace(SkipSpace(I)+1); J:=K;
     if At(K) in ['+','-'] then Inc(K);
     if not (At(K) in Digits) then raise Exception.Create('Use explicit multiplication for a non-integer unit power: '+Expr);
     while At(K) in Digits do Inc(K);
     Power:='^('+Copy(Expr,J,K-J)+')'; I:=K;
    end;
    if Literal<>'' then Result+='('+Literal+'*';
    Result+='('+Number(U.Scale)+')'+Power;
    if Literal<>'' then Result+=')';
    Continue
   end;
   if Literal='' then begin
    if (Name='ln') and (At(SkipSpace(K))='(') then Name:='log';
    Result+=Name; I:=K; Continue
   end;
  end;
  if Literal<>'' then begin Result+=Literal; Continue end;
  Result+=At(I); Inc(I);
 end;
end;

procedure TOctaveScript.Append(const Line:string; Engine:TCalcEngine);
var S,Scale,Expr,Comment,Prefix:string; I,J:Integer; Silent:Boolean;
begin
 S:=Trim(Line); if S='' then Exit;
 if EndsStr('|',S) and not EndsStr('||',S) then S:=TrimRight(Copy(S,1,Length(S)-1));
 Silent:=EndsStr(';',S); if Silent then S:=TrimRight(Copy(S,1,Length(S)-1));
 Scale:=Scales.Values[S]; I:=Pos('%',S); Comment:=''; Prefix:='';
 if (I>0) and (Scale<>'') then begin
  Comment:=Copy(S,I,MaxInt); S:=TrimRight(Copy(S,1,I-1));
  if Scale='display' then Comment+=' [display unit only, value remains SI]'
  else begin
   J:=Pos('=',S);
   if J>0 then begin Prefix:=Copy(S,1,J)+' '; S:=TrimLeft(Copy(S,J+1,MaxInt)) end;
   Comment+=' [input multiplied by '+Scale+' to SI]';
  end;
 end else if (I>0) and (PosEx('%',S,I+1)>0) and (Pos('"',S)=0) and (Pos(#39,S)=0) then
  raise Exception.Create('Cannot confirm unit conversion for an unevaluated statement: '+S);
 Expr:=ConvertExpression(S,Engine);
 if (Scale<>'') and (Scale<>'display') then Expr:=Prefix+'('+Expr+') .* ('+Scale+')';
 if Silent then Expr+=';';
 if Comment<>'' then Expr+=' '+Comment;
 Body.Add(Expr);
end;
procedure TOctaveScript.AppendBlock(Lines:TStrings; Engine:TCalcEngine);
var Prepared:TStringList; S:string;
begin
 Prepared:=PrepareProgramLines(Lines);
 try for S in Prepared do Append(S,Engine) finally Prepared.Free end;
end;
procedure TOctaveScript.Listing(Lines:TStrings; Imported:Boolean);
var S:string;
begin
 for S in Lines do if Imported then Body.Add(S) else Body.Add('% '+S);
end;
procedure TOctaveScript.Save(const Destination:string);
var Output:TStringList; Temp:string; ID:TGUID;
begin
 if LowerCase(ExtractFileExt(Destination))<>'.m' then raise Exception.Create('Select a .m destination.');
 Output:=TStringList.Create;
 try
  Output.Add('% TRAME Math - GNU Octave');
  Output.Add('% Calculation quantities use SI (kg, m, s). Display units do not rescale stored results.');
  Output.AddStrings(Notes); Output.Add(''); Output.AddStrings(Body);
  CreateGUID(ID); Temp:=Destination+'.'+GUIDToString(ID)+'.tmp';
  try
   Output.SaveToFile(Temp);
   if not ReplaceFileAtomic(Temp,Destination) then raise Exception.Create('Could not save '+Destination);
  finally if FileExists(Temp) then DeleteFile(Temp) end;
 finally Output.Free end;
end;
end.
