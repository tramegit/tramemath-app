unit EngineeringCSV;
{$mode objfpc}{$H+}
interface
uses Classes,SysUtils,CalcCore;
function ImportDelimited(const Path:string; Header:Boolean; Separator,DecimalMark:Char):string;
procedure SaveDelimited(const Path:string; const Q:TQuantity; Separator:Char);
implementation
uses Math;
function ImportDelimited(const Path:string; Header:Boolean; Separator,DecimalMark:Char):string;
var L,F,OutLines:TStringList; R,C,I,J,First:Integer; V:Double; FS:TFormatSettings; S,Row:string; Stream:TFileStream;
begin
 if Separator=#0 then if LowerCase(ExtractFileExt(Path))='.tsv' then Separator:=#9 else Separator:=',';
 if DecimalMark=#0 then DecimalMark:='.';
 if Separator=DecimalMark then raise Exception.Create('CSV separator and decimal mark must differ');
 FS:=DefaultFormatSettings; FS.DecimalSeparator:=DecimalMark; FS.ThousandSeparator:=#0;
 L:=TStringList.Create; F:=TStringList.Create; OutLines:=TStringList.Create;
 try
 Stream:=TFileStream.Create(Path,fmOpenRead or fmShareDenyWrite);
 try if Stream.Size>16777216 then raise Exception.Create('Data file exceeds 16 MiB'); L.LoadFromStream(Stream) finally Stream.Free end;
 First:=Ord(Header); R:=L.Count-First;
 if R<1 then raise Exception.Create('No numeric rows found');
 F.StrictDelimiter:=True; F.Delimiter:=Separator; F.QuoteChar:='"'; C:=0;
 OutLines.Add('# Imported data'); OutLines.Add(''); OutLines.Add('>>');
 for I:=First to L.Count-1 do begin
  F.DelimitedText:=L[I];
  if I=First then begin
   C:=F.Count; if (C=0) or (Int64(R)*C>MaxArrayElements) then raise Exception.Create('Data exceeds array size limit');
   if Header then begin
    S:=StringReplace(L[0],#13,' ',[rfReplaceAll]); if Length(S)>4000 then raise Exception.Create('Header too long');
    OutLines.Add('% Column header: '+S);
   end;
   OutLines.Add('data = zeros('+IntToStr(R)+','+IntToStr(C)+');');
  end;
  if F.Count<>C then raise Exception.CreateFmt('Data line %d: expected %d columns',[I+1,C]);
  Row:='';
  for J:=0 to C-1 do begin
   S:=Trim(F[J]); if not TryStrToFloat(S,V,FS) or IsNan(V) or IsInfinite(V) then raise Exception.CreateFmt('Data line %d, column %d: invalid number',[I+1,J+1]);
   if J>0 then Row+=' '; FS.DecimalSeparator:='.'; Row+=FloatToStrF(V,ffGeneral,17,0,FS); FS.DecimalSeparator:=DecimalMark;
  end;
  if Length(Row)>4000 then raise Exception.CreateFmt('Data line %d exceeds expression size limit',[I+1]);
  OutLines.Add('data('+IntToStr(I-First+1)+',:) = ['+Row+'];');
 end;
 OutLines.Add('<<'); Result:=OutLines.Text;
 finally OutLines.Free; F.Free; L.Free end;
end;
procedure SaveDelimited(const Path:string; const Q:TQuantity; Separator:Char);
var L:TStringList; R,C,I,J:Integer; V:TQuantity; S:string; FS:TFormatSettings;
begin
 RequireNumeric(Q); RequireReal(Q); FS:=DefaultFormatSettings; FS.DecimalSeparator:='.';
 R:=1; C:=1; if Q.IsVector then begin R:=Q.Rows; C:=Q.Cols end;
 L:=TStringList.Create;
 try
 for I:=0 to R-1 do begin
  S:=''; for J:=0 to C-1 do begin
   if J>0 then S+=Separator; if Q.IsVector then V:=Q.Items[I*C+J] else V:=Q;
   if IsNan(V.V) or IsInfinite(V.V) then raise Exception.Create('Cannot export nonfinite values');
   S+=FloatToStrF(V.V,ffGeneral,17,0,FS)
  end; L.Add(S)
 end;
 L.SaveToFile(Path);
 finally L.Free end;
end;
end.
