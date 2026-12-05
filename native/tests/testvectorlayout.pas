program TestVectorLayout;
{$mode objfpc}{$H+}
uses Classes,SysUtils,Process,DOM,XMLRead,CalcDoc,CalcMath;
var Root,Log,Vector,Source,Formula,HTML:string; S:TStringList; XML:TXMLDocument; Stream:TStringStream;
 I,P,K,Count,Checks,Arrows,Numbers:Integer; PageWidth,ColumnBoundary:Double; F:TFormatSettings; InlineMode,CheckColumns:Boolean;
procedure Check(OK:Boolean; const Name:string);
begin Inc(Checks); if not OK then raise Exception.Create(Name) end;
function NumberAttribute(N:TDOMNode; const Name:string):Double;
begin Result:=StrToFloat(UTF8Encode(TDOMElement(N).GetAttribute(Name)),F) end;
procedure Visit(N:TDOMNode);
var C:TDOMNode; Text:string; X1,X2,Y1,Y2:Double; J:Integer; IsNumber:Boolean;
begin
 if N.NodeType=ELEMENT_NODE then begin
 if (UTF8Encode(N.LocalName)='page') or (UTF8Encode(N.NodeName)='page') then PageWidth:=NumberAttribute(N,'width');
 if (UTF8Encode(N.LocalName)='word') or (UTF8Encode(N.NodeName)='word') then begin
 Text:=UTF8Encode(N.TextContent); X1:=NumberAttribute(N,'xMin'); X2:=NumberAttribute(N,'xMax');
 Check((X1>=56) and (X2<=PageWidth-56),'PDF content crossed printable margins: '+Text);
 if CheckColumns then
 Check(not ((X1<ColumnBoundary-4) and (X2>ColumnBoundary-4)),'Vector crossed the parallel column gutter: '+Text);
 if Pos('↪',Text)>0 then Inc(Arrows);
 IsNumber:=False; for J:=1 to 36 do if Pos(IntToStr(10000+J),Text)>0 then IsNumber:=True;
 if IsNumber then begin
 Inc(Numbers); Y1:=NumberAttribute(N,'yMin'); Y2:=NumberAttribute(N,'yMax');
 if InlineMode then Check(Abs(Y2-Y1-10)<0.1,'Inline vector font changed')
 else Check(Abs(Y2-Y1-12)<0.1,'Display vector font changed');
 end;
 end;
 end;
 C:=N.FirstChild; while C<>nil do begin Visit(C); C:=C.NextSibling end;
end;
procedure Render(const Name,Text:string; Values,ExpectBreaks:Boolean; Occurrences:Integer=0);
var J,AtPos,Found,NextPos:Integer; Plain,Needle:string;
begin
 Arrows:=0; Numbers:=0; XML:=nil;
 S.Text:=BuildDocument(Text,Root+'/'+Name+'.calc',Values); S.SaveToFile(Root+'/'+Name+'.typ');
 Check(RunCommand('bin/typst',['compile','--root',Root,Root+'/'+Name+'.typ',Root+'/'+Name+'.pdf'],Log),'Typst '+Name+': '+Log);
 Check(RunCommand('pdftotext',['-bbox',Root+'/'+Name+'.pdf',Root+'/'+Name+'.html'],Log),'pdftotext '+Name+': '+Log);
 S.LoadFromFile(Root+'/'+Name+'.html'); HTML:=S.Text; P:=Pos('<!DOCTYPE',HTML);
 if P>0 then begin K:=P; while (K<=Length(HTML)) and (HTML[K]<>'>') do Inc(K); Delete(HTML,P,K-P+1) end;
 Stream:=TStringStream.Create(HTML);
 try ReadXMLFile(XML,Stream) finally Stream.Free end;
 try Visit(XML.DocumentElement) finally XML.Free end;
 Check((Arrows>0)=ExpectBreaks,Name+': continuation markers');
 if ExpectBreaks then Check(Numbers>=36,Name+': vector elements missing');
 Check(RunCommand('pdftotext',[Root+'/'+Name+'.pdf','-'],Plain),'PDF text extraction');
 if Occurrences>0 then for J:=1 to 36 do begin
 Needle:=IntToStr(10000+J); Found:=0; AtPos:=1;
 repeat
 NextPos:=Pos(Needle,Copy(Plain,AtPos,MaxInt)); if NextPos=0 then Break;
 Inc(Found); Inc(AtPos,NextPos-1+Length(Needle));
 until False;
 Check(Found=Occurrences,Name+': incorrect element count for '+Needle);
 end;
 WriteLn(Name,': PDF bounds, continuation and font checks passed');
end;
begin
 F:=DefaultFormatSettings; F.DecimalSeparator:='.';
 Root:=IncludeTrailingPathDelimiter(GetTempDir)+'tramemath-vector-layout-'+IntToStr(GetProcessID); ForceDirectories(Root);
 S:=TStringList.Create;
 try
 Formula:=MathExpression('[1 2 3]','vector-width',Count);
 Check((Count=1) and (Pos('#tm-vector',Formula)>0),'Row vector is breakable');
 Formula:=MathExpression('[1 2;3 4]','vector-width',Count);
 Check((Count=1) and (Pos('#tm-matrix',Formula)>0),'Matrix supports pagination');
 Check(MathExpression('[1 2;3 4]')='mat(delim: "[", 1, 2; 3, 4)','Default matrix math API preserved');
 Check(MathExpression('[1 2]')='lr([1, 2])','Existing math parser API preserved');
 Vector:='['; for I:=1 to 36 do begin if I>1 then Vector+=' '; Vector+=IntToStr(10000+I) end; Vector+=']';
 Source:='>> hidden'+#10+'v='+Vector+' %kN% Loads'+#10+'<<'+#10;
 InlineMode:=False; CheckColumns:=False;
 Render('short','>> v=[1 2 3] <<',True,False);
 Render('portrait','>> v='+Vector+' %kN% Vector description <<',False,True,2);
 Render('substitution',Source+'>> w=v+v %kN% Substitution description <<',True,True,2);
 Render('fraction',Source+'>> w=v/2 %kN% Fraction description <<',True,True,1);
 Render('landscape','---'+#10+'orientation: landscape'+#10+'---'+#10+Source+'>> w=v+v %kN% Wide page <<',True,True,2);
 CheckColumns:=True; ColumnBoundary:=595.2756/2;
 Render('parallel',Source+'>>'+#10+'a=v %kN% Left column |'+#10+'b=v %kN% Right column'+#10+'<<',True,True,2);
 CheckColumns:=False; InlineMode:=True;
 Render('inline',Source+'Before >> v << after.',True,True,1);
 WriteLn(Checks,' vector wrapping and PDF geometry checks passed; artifacts: ',Root);
 finally S.Free end;
end.
