unit CalcSyntax;
{$mode objfpc}{$H+}
interface
function RenameDocumentInclude(const Source,OldName,NewName:string):string;
function DocumentInclude(const Line:string; out FileName:string):Boolean;
function ParseCalculationBlockStart(const Line:string; out Hidden:Boolean; out Size:Double):Boolean;
function IsCalculationBlockStart(const Line:string; out Hidden:Boolean):Boolean;
function HasCoverDirective(const Source:string):Boolean;
function WithCoverDirective(const Body:string; Enabled:Boolean):string;
implementation
uses SysUtils,Classes,Math,StrUtils;
function DocumentInclude(const Line:string; out FileName:string):Boolean;
var S:string;
begin
 FileName:=''; S:=Trim(Line);
 // Read worksheets saved before @include became a document directive.
 if StartsStr('>>',S) and EndsStr('<<',S) then begin
  S:=Trim(Copy(S,3,Length(S)-4));
  if not StartsStr('include ',S) then Exit(False);
  S:='@'+S;
 end;
 Result:=(S='@include') or StartsStr('@include ',S) or StartsStr('@include'+#9,S);
 if not Result then Exit;
 S:=Trim(Copy(S,9,MaxInt));
 if (Length(S)<3) or (S[1]<>'"') or (S[Length(S)]<>'"') then raise Exception.Create('Use @include "file.calc" on its own line.');
 FileName:=Copy(S,2,Length(S)-2);
 if (ExtractFileName(FileName)<>FileName) or (Pos('"',FileName)>0) or (LowerCase(ExtractFileExt(FileName))<>'.calc') then
  raise Exception.Create('@include accepts only a .calc filename in the same folder.');
end;
function RenameDocumentInclude(const Source,OldName,NewName:string):string;
var Lines:TStringList; I:Integer; S,N:string; InBlock,Hidden,Changed:Boolean;
begin
 Result:=Source; InBlock:=False; Changed:=False; Lines:=TStringList.Create;
 try
  Lines.Text:=Source;
  for I:=0 to Lines.Count-1 do begin
   S:=Trim(Lines[I]);
   if InBlock then begin if S='<<' then InBlock:=False; Continue end;
   if IsCalculationBlockStart(S,Hidden) then begin InBlock:=True; Continue end;
   try
    if DocumentInclude(S,N) and (N=OldName) then begin
     Lines[I]:='@include "'+NewName+'"'; Changed:=True
    end
   except on E:Exception do Continue end;
  end;
  if Changed then Result:=Lines.Text;
 finally Lines.Free end;
end;
function BlockTokens(const Line:string; Tokens:TStrings):Boolean;
var S:string;
begin
 S:=Trim(Line); Result:=False;
 if (S='>>') or (S='>> code') or (S='>> source') then Exit(True);
 if (Copy(S,1,2)<>'>>') or (Length(S)<3) or not (S[3] in [' ',#9]) or (Pos('<<',S)>0) then Exit;
 ExtractStrings([' ',#9],[],PChar(Trim(Copy(S,3,MaxInt))),Tokens);
 Result:=(Tokens.Count>0) and ((Tokens[0]='size') or (Tokens[0]='hidden'));
end;
function ParseCalculationBlockStart(const Line:string; out Hidden:Boolean; out Size:Double):Boolean;
var Tokens:TStringList; I:Integer; SeenHidden,SeenSize:Boolean; F:TFormatSettings; S:string;
begin
 Hidden:=False; Size:=0; S:=Trim(Line);
 if (S='>>') or (S='>> code') or (S='>> source') then Exit(True);
 if (Copy(S,1,2)<>'>>') or (Length(S)<3) or not (S[3] in [' ',#9]) or (Pos('<<',S)>0) then Exit(False);
 Tokens:=TStringList.Create;
 try
 Result:=BlockTokens(Line,Tokens); if not Result then Exit;
 I:=0; SeenHidden:=False; SeenSize:=False; F:=DefaultFormatSettings; F.DecimalSeparator:='.';
 while I<Tokens.Count do begin
 if Tokens[I]='hidden' then begin
 if SeenHidden then raise Exception.Create('Calculation block: hidden can be specified only once.');
 SeenHidden:=True; Hidden:=True; Inc(I);
 end else if Tokens[I]='size' then begin
 if SeenSize then raise Exception.Create('Calculation block: size can be specified only once.');
 SeenSize:=True; Inc(I);
 if (I>=Tokens.Count) or not TryStrToFloat(Tokens[I],Size,F) then
 raise Exception.Create('Calculation block: use >> size 12 with a font size between 6 and 48 pt.');
 if IsNan(Size) or IsInfinite(Size) or (Size<6) or (Size>48) then
 raise Exception.Create('Calculation block: font size must be between 6 and 48 pt.');
 Inc(I);
 end else raise Exception.Create('Calculation block: use >> size 12, >> hidden, or >> hidden size 12.');
 end;
 finally Tokens.Free end;
end;
function IsCalculationBlockStart(const Line:string; out Hidden:Boolean):Boolean;
var Size:Double; Tokens:TStringList;
begin
 try Result:=ParseCalculationBlockStart(Line,Hidden,Size);
 except
 // Live editor and structural scans must remain usable while a modifier is being typed.
 Tokens:=TStringList.Create;
 try Result:=BlockTokens(Line,Tokens); Hidden:=Tokens.IndexOf('hidden')>=0;
 finally Tokens.Free end;
 end;
end;
function CoverLines(const Source:string):TStringList;
var I:Integer; S:string; InBlock,Hidden,Metadata:Boolean;
begin
 Result:=TStringList.Create; Result.Text:=Source;
 InBlock:=False; Metadata:=False;
 for I:=0 to Result.Count-1 do begin
 S:=Trim(Result[I]);
 if (I=0) and (S='---') then begin Metadata:=True; Continue end;
 if Metadata then begin if S='---' then Metadata:=False; Continue end;
 if InBlock then begin if S='<<' then InBlock:=False; Continue end;
 if IsCalculationBlockStart(S,Hidden) then begin InBlock:=True; Continue end;
 if S='@cover' then Result.Objects[I]:=TObject(PtrUInt(1));
 end;
end;
function HasCoverDirective(const Source:string):Boolean;
var Lines:TStringList; I:Integer;
begin
 Result:=False; Lines:=CoverLines(Source);
 try for I:=0 to Lines.Count-1 do if Lines.Objects[I]<>nil then Exit(True);
 finally Lines.Free end;
end;
function WithCoverDirective(const Body:string; Enabled:Boolean):string;
var Lines:TStringList; I:Integer;
begin
 Result:=Body; if HasCoverDirective(Body)=Enabled then Exit;
 Lines:=CoverLines(Body);
 try
 for I:=Lines.Count-1 downto 0 do if Lines.Objects[I]<>nil then Lines.Delete(I);
 if Enabled then begin Lines.Insert(0,''); Lines.Insert(0,'@cover') end;
 Result:=Lines.Text;
 finally Lines.Free end;
end;
end.
