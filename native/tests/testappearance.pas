program TestAppearance;
{$mode objfpc}{$H+}
uses Classes,SysUtils,Process,DOM,XMLRead,CalcDoc,DocumentOptions,Math,CalcMetadata;
var Root,Log,Source,HTML,ResultText:string; L,Heights,Xs,Ys:TStringList; XML:TXMLDocument; Stream:TStringStream;
 O:TDocumentOptions; F:TFormatSettings; P,K,I,Checks,Pages:Integer; LeftX,CenterX,RightX,Width,Height:Double;
procedure Check(B:Boolean; const Name:string);
begin Inc(Checks); if not B then raise Exception.Create(Name) end;
function Attr(N:TDOMNode; const Name:string):Double;
begin Result:=StrToFloat(UTF8Encode(TDOMElement(N).GetAttribute(UTF8Decode(Name))),F) end;
procedure Visit(N:TDOMNode);
var C:TDOMNode; T:string; X,Y,R,B:Double;
begin
 if (N.NodeType=ELEMENT_NODE) and (UTF8Encode(N.NodeName)='page') then begin Inc(Pages); Width:=Attr(N,'width'); Height:=Attr(N,'height') end;
 if (N.NodeType=ELEMENT_NODE) and (UTF8Encode(N.NodeName)='word') then begin
 T:=UTF8Encode(N.TextContent); X:=Attr(N,'xMin'); Y:=Attr(N,'yMin'); R:=Attr(N,'xMax'); B:=Attr(N,'yMax');
 Check((X>=5) and (Y>=5) and (R<=Width-5) and (B<=Height-5),'Clipped document/header/footer: '+T);
 Heights.Values[T]:=FloatToStr(B-Y,F); Xs.Values[T]:=FloatToStr(X,F); Ys.Values[T]:=FloatToStr(Y,F);
 end;
 C:=N.FirstChild; while C<>nil do begin Visit(C); C:=C.NextSibling end;
end;
function ReadNumber(List:TStrings; const Name:string):Double;
begin Check(List.Values[Name]<>'','Missing rendered token '+Name); Result:=StrToFloat(List.Values[Name],F) end;
procedure Render(const Name,Text:string);
var OK:Boolean;
begin
 L.Text:=BuildDocument(Text,Root+'/'+Name+'.calc',True); L.SaveToFile(Root+'/'+Name+'.typ');
 OK:=RunCommand('bin/typst',['compile','--root',Root,Root+'/'+Name+'.typ',Root+'/'+Name+'.pdf'],Log); Check(OK,'Typst: '+Log);
 Check(Pos('warning:',Log)=0,'Unexpected layout warning: '+Log);
 OK:=RunCommand('pdftotext',['-bbox',Root+'/'+Name+'.pdf',Root+'/'+Name+'.html'],Log); Check(OK,'PDF extraction: '+Log);
 L.LoadFromFile(Root+'/'+Name+'.html'); HTML:=L.Text; P:=Pos('<!DOCTYPE',HTML);
 if P>0 then begin K:=P; while (K<=Length(HTML)) and (HTML[K]<>'>') do Inc(K); Delete(HTML,P,K-P+1) end;
 Heights.Clear; Xs.Clear; Ys.Clear; Pages:=0; XML:=nil; Stream:=TStringStream.Create(HTML);
 try ReadXMLFile(XML,Stream) finally Stream.Free end;
 try Visit(XML.DocumentElement) finally XML.Free end;
end;
begin
 F:=DefaultFormatSettings; F.DecimalSeparator:='.';
 Root:=IncludeTrailingPathDelimiter(GetTempDir)+'tramemath-appearance-'+IntToStr(GetProcessID); ForceDirectories(Root);
 L:=TStringList.Create; Heights:=TStringList.Create; Xs:=TStringList.Create; Ys:=TStringList.Create;
 try
 L.Text:='<svg xmlns="http://www.w3.org/2000/svg" width="120" height="40"><rect width="120" height="40" fill="#125f85"/></svg>'; L.SaveToFile(Root+'/logo.svg');
 O:=DefaultDocumentOptions; O.MarginLeft:=23; O.MarginRight:=19;
 O.HeaderLines[0]:='HEAD_ONE'; O.HeaderLines[1]:='HEAD_TWO'; O.HeaderLines[2]:='HEAD_THREE';
 O.FooterLines[0]:='FOOT_ONE'; O.FooterLines[1]:='FOOT_TWO'; O.HeaderRule:=True; O.FooterRule:=True; O.HeaderImage:='logo.svg';
 O.Styles[dsHeader].Size:=8; O.Styles[dsFooter].Size:=10; O.Styles[dsBody].Size:=11;
 O.Styles[dsMath].Size:=16; O.Styles[dsDescription].Size:=10; O.Styles[dsHeading1].Size:=22;
 O.Styles[dsTableFixed].Size:=13; O.Styles[dsTableBody].Size:=10.5;
 Source:='# HEADING'+#10+'BODY_TEXT'+#10+'>> size 24'+#10+'Scaled=10001 % SCALED_DESCRIPTION'+#10+'<<'+#10+
 '>>'+#10+'Default=10002 % DEFAULT_DESCRIPTION'+#10+'<<'+#10+'| FIXED | FIXED_TWO |'+#10+'| --- | --- |'+#10+'| VALUE | VALUE_TWO |';
 for I:=0 to 2 do begin
 case I of 0:O.HeaderImagePosition:='left'; 1:O.HeaderImagePosition:='center'; 2:O.HeaderImagePosition:='right' end;
 Render(O.HeaderImagePosition,WriteDocumentOptions(Source,O));
 Check(Abs(ReadNumber(Heights,'HEAD_ONE')-8)<0.1,'Header font size'); Check(ReadNumber(Ys,'HEAD_THREE')+8<ReadNumber(Ys,'HEADING'),'Header overlaps document');
 Check(Abs(ReadNumber(Heights,'FOOT_ONE')-10)<0.1,'Footer font size'); Check(ReadNumber(Ys,'FOOT_TWO')>ReadNumber(Ys,'FOOT_ONE'),'Footer line order');
 Check(Abs(ReadNumber(Heights,'10001')-24)<0.1,'Explicit math size'); Check(Abs(ReadNumber(Heights,'SCALED_DESCRIPTION')-15)<0.1,'Proportional description size');
 Check(Abs(ReadNumber(Heights,'10002')-16)<0.1,'Default math size'); Check(Abs(ReadNumber(Heights,'DEFAULT_DESCRIPTION')-10)<0.1,'Default description size');
 Check(Abs(ReadNumber(Heights,'HEADING')-22)<0.1,'Heading size'); Check(Abs(ReadNumber(Heights,'BODY_TEXT')-11)<0.1,'Body size');
 Check(Abs(ReadNumber(Heights,'FIXED')-13)<0.1,'Fixed table style'); Check(Abs(ReadNumber(Heights,'VALUE')-10.5)<0.1,'Table content style');
 case I of 0:LeftX:=ReadNumber(Xs,'HEAD_ONE'); 1:CenterX:=ReadNumber(Xs,'HEAD_ONE'); 2:RightX:=ReadNumber(Xs,'HEAD_ONE') end;
 end;
 Check((RightX<LeftX) and (LeftX<CenterX),'Header image/text placement');
 O.HeaderImageHeight:=32;
 Render('tall-header',WriteDocumentOptions(Source,O));
 Check(ReadNumber(Ys,'HEAD_THREE')+8<ReadNumber(Ys,'HEADING'),'Tall header overlaps document');
 Render('tall-header-landscape',WithPageOrientation(WriteDocumentOptions(Source,O),'landscape'));
 Check(ReadNumber(Ys,'HEAD_THREE')+8<ReadNumber(Ys,'HEADING'),'Tall landscape header overlaps document');
 Source:='>> hidden'+#10+'v=10001:11200 %kN%'+#10+'<<'+#10+'>> ResultVector=v %kN% Continued result <<';
 Render('continuation',WriteDocumentOptions(Source,O)); Check(Pages>1,'Long vector did not paginate');
 Check(Pos('Indices',HTML)>0,'Continuation header missing'); Check(Pos('HEAD_THREE',HTML)>0,'Document header missing');
 Source:='>>'+#10+'a=50.8 % mm %'+#10+'t=3.175 % mm %'+#10+
 'xg=((a-t)*t*(t/2)+a*t*(a/2))/((2*a-t)*t) % cm % LONG_FRACTION_DESCRIPTION'+#10+
 'Ix=(a-t)*t^3/12+(a-t)*t*(xg-t/2)^2 % cm^4 % LONG_PRODUCT_DESCRIPTION'+#10+'<<';
 Render('long-substitutions',WriteDocumentOptions(Source,O));
 Check((Pos('LONG_FRACTION_DESCRIPTION',HTML)>0) and (Pos('LONG_PRODUCT_DESCRIPTION',HTML)>0),'Long substitution descriptions are preserved');
 O.Styles[dsHeader].Size:=72;
 ResultText:=''; try BuildDocument(WithPageOrientation(WriteDocumentOptions(Source,O),'landscape'),Root+'/bad.calc') except on E:Exception do ResultText:=E.Message end;
 Check(Pos('less than 30 mm',ResultText)>0,'Oversized header must produce actionable error');
 WriteLn(Checks,' appearance/font geometry checks passed; artifacts: ',Root);
 finally Ys.Free; Xs.Free; Heights.Free; L.Free end;
end.
