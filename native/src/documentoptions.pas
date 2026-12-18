unit DocumentOptions;
{$mode objfpc}{$H+}
interface
uses Classes,SysUtils;
type
 TDocumentStyle=(dsCoverTitle,dsCoverSubtitle,dsHeading1,dsHeading2,dsHeading3,dsBody,dsTableFixed,dsTableBody,dsHeader,dsFooter,dsMath,dsDescription);
 TFontOptions=record Font,Color:string; Size:Double end;
 TDocumentOptions=record
  SummaryNumber:Boolean; SummaryStart:Integer;
  MarginTop,MarginBottom,MarginLeft,MarginRight:Double;
  HeaderLines:array[0..2] of string; FooterLines:array[0..1] of string;
  HeaderImage,HeaderImagePosition:string; HeaderImageWidth,HeaderImageHeight:Double;
  HeaderRule,FooterRule:Boolean;
  Styles:array[TDocumentStyle] of TFontOptions;
 end;
const
 StyleKeys:array[TDocumentStyle] of string=('cover-title','cover-subtitle','heading-1','heading-2','heading-3','body','table-fixed','table-body','header','footer','math','description');
 StyleLabels:array[TDocumentStyle] of string=('Cover title','Cover subtitle','Heading 1 (#)','Heading 2 (##)','Heading 3 (###)','Body text','Fixed table rows and columns','Table contents','Header','Footer','Mathematics','Calculation descriptions');
function DefaultDocumentOptions:TDocumentOptions;
function ReadDocumentOptions(const Source:string):TDocumentOptions;
function WriteDocumentOptions(const Source:string; const Options:TDocumentOptions):string;
procedure ValidateDocumentOptions(const Options:TDocumentOptions);
function IsDocumentOptionKey(const Key:string):Boolean;
implementation
uses CalcMetadata,StrUtils,Math,fpjson,jsonparser;
function Number(Value:Double):string;
var F:TFormatSettings;
begin F:=DefaultFormatSettings; F.DecimalSeparator:='.'; Result:=FloatToStr(Value,F) end;
function Decode(const S:string):string;
var J:TJSONData; V:UTF8String;
begin
 Result:=Trim(S); if Result='' then Exit;
 if Result[1]='"' then begin
 SetLength(V,Length(Result)); Move(Result[1],V[1],Length(Result)); J:=GetJSON(V);
 try if J.JSONType<>jtString then raise Exception.Create('Document options require text values.'); V:=J.AsString; SetLength(Result,Length(V)); if V<>'' then Move(V[1],Result[1],Length(V)) finally J.Free end;
 end else if Result[1]='''' then begin
 if (Length(Result)<2) or (Result[Length(Result)]<>'''') then raise Exception.Create('Unclosed document option quotes.');
 Result:=StringReplace(Copy(Result,2,Length(Result)-2),'''''','''',[rfReplaceAll]);
 end;
end;
function Encode(const S:string):string;
var J:TJSONString; V:UTF8String;
begin
 SetLength(V,Length(S)); if S<>'' then Move(S[1],V[1],Length(S)); J:=TJSONString.Create(V);
 try V:=J.AsJSON; SetLength(Result,Length(V)); if V<>'' then Move(V[1],Result[1],Length(V)) finally J.Free end;
end;
function DefaultDocumentOptions:TDocumentOptions;
var Style:TDocumentStyle;
begin
 Result:=Default(TDocumentOptions); Result.SummaryNumber:=True; Result.SummaryStart:=1; Result.MarginTop:=20; Result.MarginBottom:=20; Result.MarginLeft:=20; Result.MarginRight:=20;
 Result.HeaderImagePosition:='left'; Result.HeaderImageWidth:=30; Result.HeaderImageHeight:=12;
 for Style:=Low(TDocumentStyle) to High(TDocumentStyle) do begin Result.Styles[Style].Font:='DejaVu Sans'; Result.Styles[Style].Color:='#000000'; Result.Styles[Style].Size:=10 end;
 Result.Styles[dsCoverTitle].Size:=30; Result.Styles[dsCoverTitle].Color:='#183248';
 Result.Styles[dsCoverSubtitle].Size:=16; Result.Styles[dsCoverSubtitle].Color:='#183248';
 Result.Styles[dsHeading1].Size:=18; Result.Styles[dsHeading2].Size:=14; Result.Styles[dsHeading3].Size:=11;
 Result.Styles[dsHeader].Size:=9; Result.Styles[dsHeader].Color:='#526070';
 Result.Styles[dsFooter].Size:=9; Result.Styles[dsFooter].Color:='#526070';
 Result.Styles[dsMath].Font:='New Computer Modern Math'; Result.Styles[dsMath].Size:=12;
 Result.Styles[dsDescription].Size:=9; Result.Styles[dsDescription].Color:='#526070';
end;
function IsDocumentOptionKey(const Key:string):Boolean;
var Style:TDocumentStyle; Base:string;
begin
 Result:=AnsiMatchStr(Key,['summary-number','summary-start','margin-top','margin-bottom','margin-left','margin-right','header-line-1','header-line-2','header-line-3','footer-line-1','footer-line-2','header-image','header-image-position','header-image-width','header-image-height','header-rule','footer-rule']); if Result then Exit;
 for Style:=Low(TDocumentStyle) to High(TDocumentStyle) do begin Base:='font-'+StyleKeys[Style]; if AnsiMatchStr(Key,[Base+'-family',Base+'-size',Base+'-color']) then Exit(True) end;
end;
procedure ValidateDocumentOptions(const Options:TDocumentOptions);
var Style:TDocumentStyle; I,J:Integer; Parts:TStringList;
 procedure Range(Value,Minimum,Maximum:Double; const Name:string);
 begin if IsNan(Value) or IsInfinite(Value) or (Value<Minimum) or (Value>Maximum) then raise Exception.Create(Name+' must be between '+Number(Minimum)+' and '+Number(Maximum)+'.') end;
 procedure SingleLine(const S,Name:string);
 begin if (Pos(#10,S)>0) or (Pos(#13,S)>0) or (Pos(#0,S)>0) then raise Exception.Create(Name+' must fit on one line.') end;
begin
 if Options.SummaryStart<1 then raise Exception.Create('Summary start must be at least 1.');
 Range(Options.MarginTop,0,90,'Top margin (mm)'); Range(Options.MarginBottom,0,90,'Bottom margin (mm)');
 Range(Options.MarginLeft,0,90,'Left margin (mm)'); Range(Options.MarginRight,0,90,'Right margin (mm)');
 if Options.MarginTop+Options.MarginBottom>180 then raise Exception.Create('Top and bottom margins must leave at least 30 mm for the document.');
 if Options.MarginLeft+Options.MarginRight>180 then raise Exception.Create('Left and right margins must leave at least 30 mm for the document.');
 for I:=0 to 2 do SingleLine(Options.HeaderLines[I],'Header line '+IntToStr(I+1));
 for I:=0 to 1 do SingleLine(Options.FooterLines[I],'Footer line '+IntToStr(I+1));
 if not AnsiMatchStr(Options.HeaderImagePosition,['left','center','right']) then raise Exception.Create('Header image position must be left, center or right.');
 Range(Options.HeaderImageWidth,5,120,'Header image width (mm)'); Range(Options.HeaderImageHeight,1,80,'Header image height (mm)'); SingleLine(Options.HeaderImage,'Header image');
 if (Options.HeaderImage<>'') then begin
 if (Options.HeaderImage[1]='/') or (Pos(':',Options.HeaderImage)>0) then raise Exception.Create('Header image must use a path relative to the document folder.');
 Parts:=TStringList.Create; try Parts.StrictDelimiter:=True; Parts.Delimiter:='/'; Parts.DelimitedText:=Options.HeaderImage;
 for J:=0 to Parts.Count-1 do if Parts[J]='..' then raise Exception.Create('Header image must stay inside the document folder.'); finally Parts.Free end;
 end;
 for Style:=Low(TDocumentStyle) to High(TDocumentStyle) do begin
 if Trim(Options.Styles[Style].Font)='' then raise Exception.Create(StyleLabels[Style]+': choose a font family.'); SingleLine(Options.Styles[Style].Font,StyleLabels[Style]+' font');
 Range(Options.Styles[Style].Size,6,72,StyleLabels[Style]+' font size (pt)');
 if (Length(Options.Styles[Style].Color)<>7) or (Options.Styles[Style].Color[1]<>'#') then raise Exception.Create(StyleLabels[Style]+': use a color in #RRGGBB format.');
 for I:=2 to 7 do if not (Options.Styles[Style].Color[I] in ['0'..'9','a'..'f','A'..'F']) then raise Exception.Create(StyleLabels[Style]+': use a color in #RRGGBB format.');
 end;
end;
function ReadDocumentOptions(const Source:string):TDocumentOptions;
var M:TDocumentMetadata; Body,Header,Key,V,Base:string; Lines,Seen:TStringList; I,K:Integer; Style:TDocumentStyle; F:TFormatSettings;
 function Numeric:Double;
 begin if not TryStrToFloat(V,Result,F) then raise Exception.Create(Key+': enter a number using a decimal point.') end;
 function BooleanValue:Boolean;
 begin if V='true' then Exit(True); if V='false' then Exit(False); raise Exception.Create(Key+' must be true or false.') end;
begin
 Result:=DefaultDocumentOptions; ReadMetadata(Source,M,Body,Header); F:=DefaultFormatSettings; F.DecimalSeparator:='.';
 Lines:=TStringList.Create; Seen:=TStringList.Create; Seen.CaseSensitive:=True;
 try Lines.Text:=Header;
 for I:=0 to Lines.Count-1 do begin
 K:=Pos(':',Lines[I]); if K=0 then Continue; Key:=Trim(Copy(Lines[I],1,K-1)); if not IsDocumentOptionKey(Key) then Continue;
 try
 if Seen.IndexOf(Key)>=0 then raise Exception.Create('Duplicate document option: '+Key); Seen.Add(Key); V:=Decode(Copy(Lines[I],K+1,MaxInt));
 case Key of
 'summary-number':Result.SummaryNumber:=BooleanValue;
 'summary-start':if not TryStrToInt(V,Result.SummaryStart) or (Result.SummaryStart<1) then raise Exception.Create('summary-start must be a positive integer.');
 'margin-top':Result.MarginTop:=Numeric; 'margin-bottom':Result.MarginBottom:=Numeric; 'margin-left':Result.MarginLeft:=Numeric; 'margin-right':Result.MarginRight:=Numeric;
 'header-line-1':Result.HeaderLines[0]:=V; 'header-line-2':Result.HeaderLines[1]:=V; 'header-line-3':Result.HeaderLines[2]:=V;
 'footer-line-1':Result.FooterLines[0]:=V; 'footer-line-2':Result.FooterLines[1]:=V;
 'header-image':Result.HeaderImage:=V; 'header-image-position':Result.HeaderImagePosition:=LowerCase(V); 'header-image-width':Result.HeaderImageWidth:=Numeric; 'header-image-height':Result.HeaderImageHeight:=Numeric;
 'header-rule':Result.HeaderRule:=BooleanValue; 'footer-rule':Result.FooterRule:=BooleanValue;
 else
 for Style:=Low(TDocumentStyle) to High(TDocumentStyle) do begin Base:='font-'+StyleKeys[Style];
 if Key=Base+'-family' then Result.Styles[Style].Font:=V else if Key=Base+'-color' then Result.Styles[Style].Color:=LowerCase(V) else if Key=Base+'-size' then Result.Styles[Style].Size:=Numeric;
 end;
 end;
 except on E:Exception do raise Exception.CreateFmt('Line %d: %s',[I+2,E.Message]) end;
 end;
 ValidateDocumentOptions(Result);
 finally Seen.Free; Lines.Free end;
end;
function WriteDocumentOptions(const Source:string; const Options:TDocumentOptions):string;
var M:TDocumentMetadata; Body,Header,Key,Base:string; Lines:TStringList; I,K:Integer; Style:TDocumentStyle;
 procedure TextField(const Key,Value:string);
 begin Lines.Add(Key+': '+Encode(Value)) end;
begin
 ValidateDocumentOptions(Options); ReadMetadata(Source,M,Body,Header); Lines:=TStringList.Create;
 try Lines.Text:=Header;
 for I:=Lines.Count-1 downto 0 do begin K:=Pos(':',Lines[I]); Key:=Trim(Copy(Lines[I],1,K-1)); if (K>0) and IsDocumentOptionKey(Key) then Lines.Delete(I) end;
 if not Options.SummaryNumber then Lines.Add('summary-number: false');
 if Options.SummaryStart<>1 then Lines.Add('summary-start: '+IntToStr(Options.SummaryStart));
 Lines.Add('margin-top: '+Number(Options.MarginTop)); Lines.Add('margin-bottom: '+Number(Options.MarginBottom)); Lines.Add('margin-left: '+Number(Options.MarginLeft)); Lines.Add('margin-right: '+Number(Options.MarginRight));
 for I:=0 to 2 do TextField('header-line-'+IntToStr(I+1),Options.HeaderLines[I]);
 for I:=0 to 1 do TextField('footer-line-'+IntToStr(I+1),Options.FooterLines[I]);
 TextField('header-image',Options.HeaderImage); TextField('header-image-position',Options.HeaderImagePosition); Lines.Add('header-image-width: '+Number(Options.HeaderImageWidth)); Lines.Add('header-image-height: '+Number(Options.HeaderImageHeight));
 Lines.Add('header-rule: '+LowerCase(BoolToStr(Options.HeaderRule,True))); Lines.Add('footer-rule: '+LowerCase(BoolToStr(Options.FooterRule,True)));
 for Style:=Low(TDocumentStyle) to High(TDocumentStyle) do begin Base:='font-'+StyleKeys[Style]; TextField(Base+'-family',Options.Styles[Style].Font); Lines.Add(Base+'-size: '+Number(Options.Styles[Style].Size)); TextField(Base+'-color',LowerCase(Options.Styles[Style].Color)) end;
 Result:='---'+LineEnding+Lines.Text+'---'+LineEnding+Body;
 finally Lines.Free end;
end;
end.
