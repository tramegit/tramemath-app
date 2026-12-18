program TestVectorPagination;
{$mode objfpc}{$H+}
uses Classes,SysUtils,Process,DOM,XMLRead,CalcDoc;
const Elements=1200;
var Root,Log,HTML,Source,Plain:string; S:TStringList; XML:TXMLDocument; Stream:TStringStream;
 Checks,Pages,PageArrows,NumericWords,I,P,K:Integer; Counts:array[1..Elements] of Integer;
 F:TFormatSettings; PageWidth,PageHeight,FontSize:Double; Parallel:Boolean;
procedure Check(OK:Boolean; const Name:string);
begin Inc(Checks); if not OK then raise Exception.Create(Name) end;
function Attr(N:TDOMNode; const Name:string):Double;
begin Result:=StrToFloat(UTF8Encode(TDOMElement(N).GetAttribute(UTF8Decode(Name))),F) end;
procedure Visit(N:TDOMNode);
var C:TDOMNode; T,Digits:string; X,Y,Right,Bottom:Double; J,A,Value:Integer; IsPage:Boolean;
begin
 IsPage:=(N.NodeType=ELEMENT_NODE) and (UTF8Encode(N.NodeName)='page');
 if IsPage then begin
 Inc(Pages); PageWidth:=Attr(N,'width'); PageHeight:=Attr(N,'height'); PageArrows:=0;
 end;
 if (N.NodeType=ELEMENT_NODE) and (UTF8Encode(N.NodeName)='word') then begin
 T:=UTF8Encode(N.TextContent); X:=Attr(N,'xMin'); Y:=Attr(N,'yMin'); Right:=Attr(N,'xMax'); Bottom:=Attr(N,'yMax');
 if Bottom<52 then begin
 Check((X>=56) and (Right<=PageWidth-56) and (Y>=5),'Vector header outside page');
 end else if not ((Y>PageHeight-40) and (T=IntToStr(Pages))) then begin
 Check((X>=56) and (Right<=PageWidth-56),'Horizontal clipping on page '+IntToStr(Pages)+': '+T);
 Check((Y>=56) and (Bottom<=PageHeight-56),'Vertical clipping on page '+IntToStr(Pages)+': '+T);
 if Parallel then Check(not ((X<PageWidth/2-4) and (Right>PageWidth/2-4)),'Vector crossed column gutter');
 if Pos('↪',T)>0 then Inc(PageArrows);
 J:=1;
 while J<=Length(T) do begin
 if not (T[J] in ['0'..'9']) then begin Inc(J); Continue end;
 A:=J; while (J<=Length(T)) and (T[J] in ['0'..'9','.']) do Inc(J);
 Digits:=Copy(T,A,J-A);
 if TryStrToInt(Digits,Value) and (Value>=10001) and (Value<=10000+Elements) then begin
 Inc(Counts[Value-10000]); Inc(NumericWords);
 Check(Abs(Bottom-Y-FontSize)<0.1,'Vector font changed on page '+IntToStr(Pages));
 end;
 end;
 end;
 end;
 C:=N.FirstChild; while C<>nil do begin Visit(C); C:=C.NextSibling end;
 if IsPage and (Pages>1) then Check(PageArrows>0,'Missing continuation marker on page '+IntToStr(Pages));
end;
procedure Render(const Name,Text:string; Values:Boolean; Occurrences:Integer; Font:Double=12);
var OK:Boolean;
begin
 Pages:=0; NumericWords:=0; FillChar(Counts,SizeOf(Counts),0); FontSize:=Font;
 S.Text:=BuildDocument(Text,Root+'/'+Name+'.calc',Values); S.SaveToFile(Root+'/'+Name+'.typ');
 OK:=RunCommand('bin/typst',['compile','--root',Root,Root+'/'+Name+'.typ',Root+'/'+Name+'.pdf'],Log);
 Check(OK,'Typst '+Name+': '+Log); Check(Pos('warning:',Log)=0,'Typst layout warning: '+Log);
 OK:=RunCommand('pdftotext',['-bbox',Root+'/'+Name+'.pdf',Root+'/'+Name+'.html'],Log); Check(OK,'pdftotext: '+Log);
 S.LoadFromFile(Root+'/'+Name+'.html'); HTML:=S.Text; P:=Pos('<!DOCTYPE',HTML);
 if P>0 then begin K:=P; while (K<=Length(HTML)) and (HTML[K]<>'>') do Inc(K); Delete(HTML,P,K-P+1) end;
 Stream:=TStringStream.Create(HTML); XML:=nil;
 try ReadXMLFile(XML,Stream) finally Stream.Free end;
 try Visit(XML.DocumentElement) finally XML.Free end;
 Check(Pages>1,'Long vector did not continue across pages');
 Check(NumericWords=Elements*Occurrences,'Missing or duplicated numeric elements');
 for I:=1 to Elements do Check(Counts[I]=Occurrences,Name+': missing or duplicated element '+IntToStr(10000+I));
 OK:=RunCommand('pdftotext',[Root+'/'+Name+'.pdf','-'],Plain); Check(OK,'Extract PDF text');
 Check(Pos('AFTER_VECTOR',Plain)>0,'Content after vector disappeared');
 Check(Pos('kN',Plain)>0,'Vector unit disappeared');
 WriteLn(Name,': ',Pages,' pages, all ',Elements,' elements verified ',Occurrences,' time(s), no clipping');
end;
begin
 F:=DefaultFormatSettings; F.DecimalSeparator:='.';
 Root:=IncludeTrailingPathDelimiter(GetTempDir)+'tramemath-vector-pagination-'+IntToStr(GetProcessID); ForceDirectories(Root);
 S:=TStringList.Create;
 try
 Source:='>> hidden'+#10+'v=10001:11200 %kN% Long vector'+#10+'<<'+#10;
 Parallel:=False;
 Render('result',Source+'>> w=v %kN% Paged vector <<'+#10+'AFTER_VECTOR',False,1);
 Render('substitution',Source+'>> w=v+v %kN% Paged substitution <<'+#10+'AFTER_VECTOR',True,2);
 Render('fraction',Source+'>> w=v/2 %kN% Paged division <<'+#10+'AFTER_VECTOR',True,1);
 Render('column',Source+'>> hidden'+#10+'c=v'+chr(39)+#10+'<<'+#10+'>> w=c %kN% Paged column vector <<'+#10+'AFTER_VECTOR',False,1);
 Render('transpose',Source+'>> w=v'+chr(39)+' %kN% Paged transpose <<'+#10+'AFTER_VECTOR',True,2);
 Render('root','>> hidden'+#10+'v=10001:11200 %kN^2% Squared loads'+#10+'<<'+#10+'>> w=sqrt(v) %kN% Paged root <<'+#10+'AFTER_VECTOR',True,1);
 Render('unary',Source+'>> w=abs(v) %kN% Paged function <<'+#10+'AFTER_VECTOR',True,2);
 Render('landscape','---'+#10+'orientation: landscape'+#10+'---'+#10+Source+'>> w=v %kN% Wide page <<'+#10+'AFTER_VECTOR',False,1);
 Parallel:=True;
 Render('parallel',Source+'>>'+#10+'a=v %kN% Left |'+#10+'b=v/2 %kN% Right'+#10+'<<'+#10+'AFTER_VECTOR',True,2);
 Parallel:=False;
 Render('inline',Source+'Before >> v %kN% << AFTER_VECTOR',True,1,10);
 WriteLn(Checks,' vector pagination checks passed; artifacts: ',Root);
 finally S.Free end;
end.
