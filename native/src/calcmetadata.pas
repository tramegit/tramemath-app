unit CalcMetadata;
{$mode objfpc}{$H+}
interface
uses SystemSettings,Classes, SysUtils;
type
 TDocumentMetadata=record
  Title,Subtitle,Author,Date,Project,Company,Revision,Client,CoverImage,ClientImage,Language:string;
  CoverPage:Boolean;
 end;
procedure ReadMetadata(const Source:string; out Metadata:TDocumentMetadata; out Body,Header:string);
function WriteMetadata(const Source:string; const Metadata:TDocumentMetadata):string;
function ReadSMathZeroCompatibility(const Source:string):Boolean;
function ReadDecimalPlaces(const Source:string):Integer;
function WithDecimalPlaces(const Source:string; Value:Integer):string;
function ReadPageOrientation(const Source:string):string;
function WithPageOrientation(const Source,Value:string):string;
threadvar RenderLanguage:string[2];
implementation
uses {$IFDEF UNIX}cwstring,{$ENDIF} fpjson, jsonparser,StrUtils,CalcSyntax;
function UTF8Bytes(const S:string):UTF8String;
begin SetLength(Result,Length(S)); if S<>'' then Move(S[1],Result[1],Length(S)) end;
function PlainBytes(const S:UTF8String):string;
begin SetLength(Result,Length(S)); if S<>'' then Move(S[1],Result[1],Length(S)) end;
function IsKnown(const Key:string):Boolean;
begin Result:=AnsiMatchStr(Key,['title','subtitle','author','date','project','company','revision','client','cover-image','client-image','language']) end;
function DecodeValue(const S:string):string;
var J:TJSONData;
begin
 Result:=Trim(S); if Result='' then Exit;
 if Result[1]='"' then begin
 J:=GetJSON(UTF8Bytes(Result));
 try if J.JSONType<>jtString then raise Exception.Create('Metadata value must be text'); Result:=PlainBytes(J.AsString) finally J.Free end;
 end else if Result[1]='''' then begin
 if (Length(Result)<2) or (Result[Length(Result)]<>'''') then raise Exception.Create('Unclosed metadata quotes');
 Result:=StringReplace(Copy(Result,2,Length(Result)-2),'''''','''',[rfReplaceAll]);
 end;
end;
function EncodeValue(const S:string):string;
var J:TJSONString;
begin J:=TJSONString.Create(UTF8Bytes(S)); try Result:=PlainBytes(J.AsJSON) finally J.Free end end;
procedure ReadMetadata(const Source:string; out Metadata:TDocumentMetadata; out Body,Header:string);
var P,Start,AfterLine,K,LineNo:Integer; Line,Key,V:string; Seen:TStringList;
 function NextLine:string;
 var A:Integer;
 begin A:=P; while (P<=Length(Source)) and not (Source[P] in [#10,#13]) do Inc(P);
 Result:=Copy(Source,A,P-A); if (P<=Length(Source)) and (Source[P]=#13) then Inc(P); if (P<=Length(Source)) and (Source[P]=#10) then Inc(P) end;
begin
 Metadata:=Default(TDocumentMetadata); Metadata.Language:='en'; Metadata.CoverPage:=HasCoverDirective(Source); Body:=Source; Header:=''; P:=1;
 if Copy(Source,1,3)=#$EF#$BB#$BF then P:=4;
 if Trim(NextLine)<>'---' then Exit;
 LineNo:=1; Start:=P; Seen:=TStringList.Create; Seen.CaseSensitive:=True;
 try
 while P<=Length(Source) do begin
 Inc(LineNo); AfterLine:=P; Line:=Trim(NextLine);
 if Line='---' then begin Header:=Copy(Source,Start,AfterLine-Start); Body:=Copy(Source,P,MaxInt); Exit end;
 if (Line='') or (Line[1]='#') then Continue;
 try
 K:=Pos(':',Line); if K<2 then raise Exception.Create('Metadata: use key: value');
 Key:=Trim(Copy(Line,1,K-1));
 if not IsKnown(Key) then Continue; { Preserve extension fields when edited. }
 if Seen.IndexOf(Key)>=0 then raise Exception.Create('Duplicate metadata field: '+Key); Seen.Add(Key);
 V:=DecodeValue(Copy(Line,K+1,MaxInt));
 if Pos(#10,V)>0 then raise Exception.Create('Metadata values must be single-line strings');
 case Key of 'title':Metadata.Title:=V; 'subtitle':Metadata.Subtitle:=V; 'author':Metadata.Author:=V; 'date':Metadata.Date:=V;
 'project':Metadata.Project:=V; 'company':Metadata.Company:=V; 'revision':Metadata.Revision:=V;
 'client':Metadata.Client:=V; 'cover-image':Metadata.CoverImage:=V; 'client-image':Metadata.ClientImage:=V;
 'language':begin
 V:=LowerCase(V); if (V='pt_br') or (V='pt-br') then V:='pt'; if (V='zh_cn') or (V='zh-cn') then V:='zh'; if LanguageIndex(V)<0 then raise Exception.Create('Unsupported document language.');
 Metadata.Language:=V;
 end end;
 except on E:Exception do raise Exception.CreateFmt('Line %d: %s',[LineNo,E.Message]) end;
 end;
 raise Exception.Create('Line 1: Missing closing --- in metadata');
 finally Seen.Free end;
end;
function WriteMetadata(const Source:string; const Metadata:TDocumentMetadata):string;
var Old:TDocumentMetadata; Body,Header,Extras,Line,Key,Fields,Language:string; L:TStringList; I,K:Integer;
 procedure OptionalField(const Name,Value:string);
 begin if Value<>'' then Fields+=Name+': '+EncodeValue(Value)+LineEnding end;
begin
 ReadMetadata(Source,Old,Body,Header); L:=TStringList.Create; Extras:='';
 try L.Text:=Header;
 for I:=0 to L.Count-1 do begin Line:=L[I]; K:=Pos(':',Line); Key:=Trim(Copy(Line,1,K-1));
 if (K=0) or not IsKnown(Key) then Extras+=Line+LineEnding end;
 finally L.Free end;
 Language:=LowerCase(Trim(Metadata.Language)); if Language='' then Language:='en';
 if LanguageIndex(Language)<0 then raise Exception.Create('Unsupported document language.');
 Fields:='language: '+Language+LineEnding; OptionalField('project',Metadata.Project); OptionalField('company',Metadata.Company);
 OptionalField('revision',Metadata.Revision); OptionalField('client',Metadata.Client);
 OptionalField('cover-image',Metadata.CoverImage); OptionalField('client-image',Metadata.ClientImage);
 Result:='---'+LineEnding+'title: '+EncodeValue(Metadata.Title)+LineEnding+
 'subtitle: '+EncodeValue(Metadata.Subtitle)+LineEnding+'author: '+EncodeValue(Metadata.Author)+LineEnding+
 'date: '+EncodeValue(Metadata.Date)+LineEnding+Fields+Extras+'---'+LineEnding+WithCoverDirective(Body,Metadata.CoverPage);
end;
function ReadDecimalPlaces(const Source:string):Integer;
var M:TDocumentMetadata; Body,Header,Key,Value:string; Lines:TStringList; I,K:Integer; Seen:Boolean;
begin
 Result:=-1; ReadMetadata(Source,M,Body,Header); Lines:=TStringList.Create; Seen:=False;
 try Lines.Text:=Header;
 for I:=0 to Lines.Count-1 do begin
 K:=Pos(':',Lines[I]); Key:=Trim(Copy(Lines[I],1,K-1)); if (K=0) or (Key<>'decimals') then Continue;
 if Seen then raise Exception.CreateFmt('Line %d: Duplicate metadata field: decimals',[I+2]); Seen:=True;
 Value:=Trim(Copy(Lines[I],K+1,MaxInt));
 if Value='auto' then Result:=-1
 else if not TryStrToInt(Value,Result) or (Result<0) or (Result>12) then raise Exception.CreateFmt('Line %d: decimals must be auto or an integer between 0 and 12.',[I+2]);
 end;
 finally Lines.Free end;
end;
function WithDecimalPlaces(const Source:string; Value:Integer):string;
var M:TDocumentMetadata; Body,Header,Key:string; Lines:TStringList; I,K:Integer;
begin
 if (Value< -1) or (Value>12) then raise Exception.Create('Decimal places must be between 0 and 12, or Auto.');
 ReadMetadata(Source,M,Body,Header); Lines:=TStringList.Create;
 try Lines.Text:=Header;
 for I:=Lines.Count-1 downto 0 do begin K:=Pos(':',Lines[I]); Key:=Trim(Copy(Lines[I],1,K-1)); if (K>0) and (Key='decimals') then Lines.Delete(I) end;
 if Value<0 then Lines.Add('decimals: auto') else Lines.Add('decimals: '+IntToStr(Value));
 Result:='---'+LineEnding+Lines.Text+'---'+LineEnding+Body;
 finally Lines.Free end;
end;

function ReadPageOrientation(const Source:string):string;
var M:TDocumentMetadata; Body,Header,Key:string; Lines:TStringList; I,K:Integer; Seen:Boolean;
begin
 Result:='portrait'; ReadMetadata(Source,M,Body,Header); Lines:=TStringList.Create; Seen:=False;
 try Lines.Text:=Header;
 for I:=0 to Lines.Count-1 do begin
 K:=Pos(':',Lines[I]); Key:=Trim(Copy(Lines[I],1,K-1)); if (K=0) or (Key<>'orientation') then Continue;
 if Seen then raise Exception.CreateFmt('Line %d: Duplicate metadata field: orientation',[I+2]); Seen:=True;
 Result:=LowerCase(DecodeValue(Copy(Lines[I],K+1,MaxInt)));
 if (Result<>'portrait') and (Result<>'landscape') then raise Exception.CreateFmt('Line %d: orientation must be portrait or landscape.',[I+2]);
 end;
 finally Lines.Free end;
end;
function WithPageOrientation(const Source,Value:string):string;
var M:TDocumentMetadata; Body,Header,Key,Orientation:string; Lines:TStringList; I,K:Integer;
begin
 Orientation:=LowerCase(Trim(Value));
 if (Orientation<>'portrait') and (Orientation<>'landscape') then raise Exception.CreateFmt('Line %d: orientation must be portrait or landscape.',[I+2]);
 ReadMetadata(Source,M,Body,Header); Lines:=TStringList.Create;
 try Lines.Text:=Header;
 for I:=Lines.Count-1 downto 0 do begin K:=Pos(':',Lines[I]); Key:=Trim(Copy(Lines[I],1,K-1)); if (K>0) and (Key='orientation') then Lines.Delete(I) end;
 Lines.Add('orientation: '+Orientation);
 Result:='---'+LineEnding+Lines.Text+'---'+LineEnding+Body;
 finally Lines.Free end;
end;
function ReadSMathZeroCompatibility(const Source:string):Boolean;
var M:TDocumentMetadata; Body,Header,Key,Value:string; Lines:TStringList; I,K:Integer;
begin
 Result:=False; ReadMetadata(Source,M,Body,Header); Lines:=TStringList.Create;
 try Lines.Text:=Header;
 for I:=0 to Lines.Count-1 do begin
 K:=Pos(':',Lines[I]); Key:=Trim(Copy(Lines[I],1,K-1)); if (K=0) or (Key<>'smath_zero') then Continue;
 Value:=Trim(Copy(Lines[I],K+1,MaxInt));
 if not ((Value='true') or (Value='false')) then raise Exception.Create('smath_zero must be true or false');
 Result:=Value='true';
 end;
 finally Lines.Free end;
end;

end.
