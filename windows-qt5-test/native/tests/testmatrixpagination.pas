program TestMatrixPagination;
{$mode objfpc}{$H+}
uses Classes,SysUtils,Process,DOM,XMLRead,CalcDoc,CalcMath;
const MaxRows=300; MaxCols=12;
var Root,Log,HTML,Plain,Source:string; S:TStringList; XML:TXMLDocument; Stream:TStringStream;
 Checks,Pages,PageArrows,NumericWords,RowCount,ColCount,P,K:Integer;
 Counts:array[0..MaxCols-1,1..MaxRows] of Integer;
 LastRow:array[0..1,0..MaxCols-1] of Integer; ColumnX:array[0..1,0..MaxCols-1] of Double;
 F:TFormatSettings; PageWidth,PageHeight,FontSize:Double; Parallel,CheckAlignment:Boolean;
procedure Check(OK:Boolean; const Name:string);
begin Inc(Checks); if not OK then raise Exception.Create(Name) end;
function Attr(N:TDOMNode; const Name:string):Double;
begin Result:=StrToFloat(UTF8Encode(TDOMElement(N).GetAttribute(UTF8Decode(Name))),F) end;
procedure Visit(N:TDOMNode);
var C:TDOMNode; T,Digits:string; X,Y,Right,Bottom:Double; J,A,Value,Row,Col,Lane:Integer; IsPage:Boolean;
begin
 IsPage:=(N.NodeType=ELEMENT_NODE) and (UTF8Encode(N.NodeName)='page');
 if IsPage then begin Inc(Pages); PageWidth:=Attr(N,'width'); PageHeight:=Attr(N,'height'); PageArrows:=0 end;
 if (N.NodeType=ELEMENT_NODE) and (UTF8Encode(N.NodeName)='word') then begin
 T:=UTF8Encode(N.TextContent); X:=Attr(N,'xMin'); Y:=Attr(N,'yMin'); Right:=Attr(N,'xMax'); Bottom:=Attr(N,'yMax');
 if Bottom<52 then begin
 Check((X>=56) and (Right<=PageWidth-56) and (Y>=5),'Continuation header outside page');
 end else if not ((Y>PageHeight-40) and (T=IntToStr(Pages))) then begin
 Check((X>=56) and (Right<=PageWidth-56),'Horizontal clipping on page '+IntToStr(Pages)+': '+T);
 Check((Y>=56) and (Bottom<=PageHeight-56),'Vertical clipping on page '+IntToStr(Pages)+': '+T);
 if Parallel then Check(not ((X<PageWidth/2-4) and (Right>PageWidth/2-4)),'Matrix crossed column gutter');
 if Pos('↪',T)>0 then Inc(PageArrows);
 Lane:=0; if Parallel and (X>PageWidth/2) then Lane:=1;
 J:=1;
 while J<=Length(T) do begin
 if not (T[J] in ['0'..'9']) then begin Inc(J); Continue end;
 A:=J; while (J<=Length(T)) and (T[J] in ['0'..'9','.']) do Inc(J); Digits:=Copy(T,A,J-A);
 if TryStrToInt(Digits,Value) and (Value>10000) then begin
 Col:=(Value-10001) div 1000; Row:=(Value-10001) mod 1000+1;
 if (Col<ColCount) and (Row<=RowCount) then begin
 Inc(Counts[Col,Row]); Inc(NumericWords);
 if T=Digits then Check(Abs(Bottom-Y-FontSize)<0.1,'Matrix font changed');
 Check(Row=LastRow[Lane,Col] mod RowCount+1,'Matrix row order changed');
 LastRow[Lane,Col]:=Row;
 if Row=1 then ColumnX[Lane,Col]:=(X+Right)/2
 else if CheckAlignment and (T=Digits) then Check(Abs(ColumnX[Lane,Col]-(X+Right)/2)<0.1,'Matrix column alignment changed on page '+IntToStr(Pages)+' row '+IntToStr(Row)+' col '+IntToStr(Col+1)+' x '+FloatToStr(X)+' expected '+FloatToStr(ColumnX[Lane,Col]));
 end;
 end;
 end;
 end;
 end;
 C:=N.FirstChild; while C<>nil do begin Visit(C); C:=C.NextSibling end;
 if IsPage and (Pages>1) then Check(PageArrows>0,'Missing continuation marker on page '+IntToStr(Pages));
end;
function Fixture(Rows,Cols:Integer):string;
var Col:Integer; Matrix:string;
begin
 RowCount:=Rows; ColCount:=Cols; Matrix:='[';
 for Col:=0 to Cols-1 do begin if Col>0 then Matrix+=';'; Matrix+='x+'+IntToStr(Col*1000) end; Matrix+=']'+chr(39);
 Result:='>> hidden'+#10+'x=10001:'+IntToStr(10000+Rows)+#10+'A='+Matrix+' %kN% Matrix data'+#10+'<<'+#10;
end;
procedure Render(const Name,Text:string; Values,MultiPage:Boolean; Occurrences:Integer; Font:Double=12; Bands:Boolean=False);
var OK:Boolean; Row,Col:Integer;
begin
 Pages:=0; NumericWords:=0; FillChar(Counts,SizeOf(Counts),0); FillChar(LastRow,SizeOf(LastRow),0); FontSize:=Font;
 S.Text:=BuildDocument(Text,Root+'/'+Name+'.calc',Values); S.SaveToFile(Root+'/'+Name+'.typ');
 OK:=RunCommand('bin/typst',['compile','--root',Root,Root+'/'+Name+'.typ',Root+'/'+Name+'.pdf'],Log);
 Check(OK,'Typst '+Name+': '+Log); Check(Pos('warning:',Log)=0,'Typst layout warning: '+Log);
 OK:=RunCommand('pdftotext',['-bbox',Root+'/'+Name+'.pdf',Root+'/'+Name+'.html'],Log); Check(OK,'pdftotext: '+Log);
 S.LoadFromFile(Root+'/'+Name+'.html'); HTML:=S.Text; P:=Pos('<!DOCTYPE',HTML);
 if P>0 then begin K:=P; while (K<=Length(HTML)) and (HTML[K]<>'>') do Inc(K); Delete(HTML,P,K-P+1) end;
 Stream:=TStringStream.Create(HTML); XML:=nil; try ReadXMLFile(XML,Stream) finally Stream.Free end;
 try Visit(XML.DocumentElement) finally XML.Free end;
 Check((Pages>1)=MultiPage,Name+': unexpected page count');
 Check(NumericWords=RowCount*ColCount*Occurrences,Name+': missing or duplicated cells');
 for Col:=0 to ColCount-1 do for Row:=1 to RowCount do
 Check(Counts[Col,Row]=Occurrences,Name+': incorrect count for cell ('+IntToStr(Row)+','+IntToStr(Col+1)+')');
 OK:=RunCommand('pdftotext',[Root+'/'+Name+'.pdf','-'],Plain); Check(OK,'Extract PDF text');
 Check(Pos('AFTER_MATRIX',Plain)>0,'Content after matrix disappeared'); Check(Pos('kN',Plain)>0,'Matrix unit disappeared');
 if Bands then Check(Pos('cols',Plain)>0,'Missing column band labels');
 WriteLn(Name,': ',Pages,' page(s), ',RowCount,'x',ColCount,' cells checked ',Occurrences,' time(s), no clipping');
end;
begin
 F:=DefaultFormatSettings; F.DecimalSeparator:='.'; Root:=IncludeTrailingPathDelimiter(GetTempDir)+'tramemath-matrix-pagination-'+IntToStr(GetProcessID); ForceDirectories(Root); S:=TStringList.Create;
 try
 Parallel:=False; CheckAlignment:=True;
 Source:=Fixture(3,4); Render('short',Source+'>> B=A %kN% Short matrix <<'+#10+'AFTER_MATRIX',False,False,1);
 Source:=Fixture(300,4);
 Render('result',Source+'>> B=A %kN% Paged matrix <<'+#10+'AFTER_MATRIX',False,True,1);
 Render('substitution',Source+'>> B=A+A %kN% Paged substitution <<'+#10+'AFTER_MATRIX',True,True,2);
 Render('fraction',Source+'>> B=A/2 %kN% Paged division <<'+#10+'AFTER_MATRIX',True,True,1);
 Render('function',Source+'>> B=abs(A) %kN% Paged function <<'+#10+'AFTER_MATRIX',True,True,2);
 Render('landscape','---'+#10+'orientation: landscape'+#10+'---'+#10+Source+'>> B=A %kN% Landscape matrix <<'+#10+'AFTER_MATRIX',False,True,1);
 Parallel:=True;
 Render('parallel',Source+'>>'+#10+'B=A %kN% Left |'+#10+'C=A %kN% Right'+#10+'<<'+#10+'AFTER_MATRIX',False,True,2);
 Parallel:=False;
 Render('inline',Source+'Before >> A %kN% << AFTER_MATRIX',False,True,1,10);
 CheckAlignment:=False; Render('transpose',Source+'>> B=A'+chr(39)+' %kN% Transposed matrix <<'+#10+'AFTER_MATRIX',True,True,2,12,True);
 CheckAlignment:=True; Source:=Fixture(24,12);
 Render('wide',Source+'>> B=A %kN% Wide matrix <<'+#10+'AFTER_MATRIX',False,True,1,12,True);
 WriteLn(Checks,' matrix pagination, cell order and alignment checks passed; artifacts: ',Root);
 finally S.Free end;
end.
