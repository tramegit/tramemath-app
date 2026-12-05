program TestMatrixHeaders;
{$mode objfpc}{$H+}
uses Classes,SysUtils,Process,DOM,XMLRead,CalcDoc;
type TWord=record Text:string; X,Y,Right,Bottom:Double end;
var Root,Log,HTML,Source:string; S,Names,Units:TStringList; XML:TXMLDocument; Stream:TStringStream;
 Words:array of TWord; Checks,Page,DataPages,HeaderPages,FirstDataPage,P,K,ExpectedLanes,Cols:Integer;
 PageWidth:Double; F:TFormatSettings; CheckCenters:Boolean;
procedure Check(OK:Boolean; const Message:string);
begin Inc(Checks); if not OK then raise Exception.Create(Message) end;
function Attr(N:TDOMNode; const Name:string):Double;
begin Result:=StrToFloat(UTF8Encode(TDOMElement(N).GetAttribute(UTF8Decode(Name))),F) end;
function PlainMath(const Text:string):string;
var U:UnicodeString; I,N,Code:Integer;
begin
 U:=UTF8Decode(Text); Result:=''; I:=1;
 while I<=Length(U) do begin
 N:=1; Code:=Ord(U[I]);
 if (Code>=$D800) and (Code<=$DBFF) and (I<Length(U)) then begin N:=2; Code:=$10000+(Code-$D800)*1024+Ord(U[I+1])-$DC00 end;
 case Code of
 $1D400..$1D419:Code:=Ord('A')+Code-$1D400;
 $1D41A..$1D433:Code:=Ord('a')+Code-$1D41A;
 $1D434..$1D44D:Code:=Ord('A')+Code-$1D434;
 $1D44E..$1D467:Code:=Ord('a')+Code-$1D44E;
 $1D468..$1D481:Code:=Ord('A')+Code-$1D468;
 $1D482..$1D49B:Code:=Ord('a')+Code-$1D482;
 $210E:Code:=Ord('h');
 end;
 if Code<128 then Result+=Chr(Code) else Result+=UTF8Encode(Copy(U,I,N));
 Inc(I,N);
 end;
end;
procedure CheckPage;
var I,J,Lane,N,HeaderCount,NumericCount,Value,Col,Row:Integer; NumberValue:Double; H,Name,UnitName:string;
 Header:array[0..1] of string; HasData:array[0..1] of Boolean;
 Centers,DataCenters:array[0..1,1..12] of Double; TopY:array[0..1] of Double;
begin
 FillChar(HasData,SizeOf(HasData),0); FillChar(TopY,SizeOf(TopY),0); FillChar(Centers,SizeOf(Centers),0); FillChar(DataCenters,SizeOf(DataCenters),0);
 HeaderCount:=0; NumericCount:=0; Header[0]:=''; Header[1]:='';
 for I:=0 to High(Words) do begin
 Lane:=0; if (ExpectedLanes=2) and (Words[I].X>PageWidth/2) then Lane:=1;
 if Words[I].Bottom<52 then begin
 Check((Words[I].Y>=5) and (Words[I].X>=56) and (Words[I].Right<=PageWidth-56),'Header outside safe page bounds');
 Header[Lane]+=PlainMath(Words[I].Text)+' ';
 if (Copy(Words[I].Text,1,1)='C') and TryStrToInt(Copy(Words[I].Text,2,MaxInt),Col) and (Col>=1) and (Col<=12) then
 Centers[Lane,Col]:=(Words[I].X+Words[I].Right)/2;
 end else begin
 if TryStrToFloat(Words[I].Text,NumberValue,F) and (NumberValue>=1000) then begin
 Inc(NumericCount); HasData[Lane]:=True end;
 if TryStrToInt(Words[I].Text,Value) and (Value>=10001) then begin Col:=(Value-10001) div 1000+1; Row:=(Value-10001) mod 1000+1;
 if TopY[Lane]=0 then TopY[Lane]:=Words[I].Y;
 if (Col<=Cols) and (Row<=120) and (Abs(Words[I].Y-TopY[Lane])<0.5) then DataCenters[Lane,Col]:=(Words[I].X+Words[I].Right)/2;
 end;
 end;
 end;
 if NumericCount>0 then begin
 Inc(DataPages); if FirstDataPage=0 then FirstDataPage:=Page;
 end;
 for Lane:=0 to ExpectedLanes-1 do begin
 H:=Header[Lane]; if H='' then Continue; Inc(HeaderCount);
 Check(HasData[Lane],'Stale matrix header on a page without matrix data');
 Check(Pos('Columns ',H)>0,'Missing column range in continuation header');
 N:=-1; for J:=0 to Names.Count-1 do if Pos(Names[J]+' ',H)>0 then begin N:=J; Break end;
 Check(N>=0,'Wrong or missing matrix name in header: '+H);
 Name:=Names[N]; UnitName:=Units[N]; Check(Pos('['+UnitName+']',StringReplace(H,' ','',[rfReplaceAll]))>0,'Wrong units for '+Name+': '+H);
 for Col:=1 to Cols do if DataCenters[Lane,Col]<>0 then begin
 Check(Centers[Lane,Col]<>0,'Missing C'+IntToStr(Col)+' in header');
 if CheckCenters then Check(Abs(Centers[Lane,Col]-DataCenters[Lane,Col])<0.15,'Header column does not align with matrix data');
 end;
 end;
 if HeaderCount>0 then Inc(HeaderPages);
 if (FirstDataPage>0) and (Page>FirstDataPage) and (NumericCount>0) then
 Check(HeaderCount=ExpectedLanes,'Missing continuation header on page '+IntToStr(Page));
end;
procedure Visit(N:TDOMNode);
var C:TDOMNode; IsPage:Boolean; I:Integer;
begin
 IsPage:=(N.NodeType=ELEMENT_NODE) and (UTF8Encode(N.NodeName)='page');
 if IsPage then begin Inc(Page); SetLength(Words,0); PageWidth:=Attr(N,'width') end;
 if (N.NodeType=ELEMENT_NODE) and (UTF8Encode(N.NodeName)='word') then begin
 I:=Length(Words); SetLength(Words,I+1); Words[I].Text:=UTF8Encode(N.TextContent);
 Words[I].X:=Attr(N,'xMin'); Words[I].Y:=Attr(N,'yMin'); Words[I].Right:=Attr(N,'xMax'); Words[I].Bottom:=Attr(N,'yMax');
 end;
 C:=N.FirstChild; while C<>nil do begin Visit(C); C:=C.NextSibling end;
 if IsPage then CheckPage;
end;
function Fixture(Columns:Integer; const UnitName:string):string;
var J:Integer; Matrix:string;
begin
 Cols:=Columns; Matrix:='[';
 for J:=0 to Cols-1 do begin if J>0 then Matrix+=';'; Matrix+='x+'+IntToStr(J*1000) end; Matrix+=']'+chr(39);
 Result:='>> hidden'+#10+'x=10001:10120'+#10+'LoadMatrix='+Matrix;
 if UnitName<>'' then Result+=' %'+UnitName+'% Data';
 Result+=#10+'<<'+#10;
end;
procedure Render(const Name,Text,MatrixNames,MatrixUnits:string; Values:Boolean; Lanes:Integer=1);
var OK:Boolean;
begin
 Page:=0; DataPages:=0; HeaderPages:=0; FirstDataPage:=0; ExpectedLanes:=Lanes;
 Names.CommaText:=MatrixNames; Units.CommaText:=MatrixUnits;
 S.Text:=BuildDocument(Text+#10+'@newpage'+#10+'AFTER_MATRIX',Root+'/'+Name+'.calc',Values); S.SaveToFile(Root+'/'+Name+'.typ');
 OK:=RunCommand('bin/typst',['compile','--root',Root,Root+'/'+Name+'.typ',Root+'/'+Name+'.pdf'],Log); Check(OK,'Typst '+Name+': '+Log);
 Check(Pos('warning:',Log)=0,'Layout warning: '+Log);
 OK:=RunCommand('pdftotext',['-bbox',Root+'/'+Name+'.pdf',Root+'/'+Name+'.html'],Log); Check(OK,'PDF extraction: '+Log);
 S.LoadFromFile(Root+'/'+Name+'.html'); HTML:=S.Text; P:=Pos('<!DOCTYPE',HTML);
 if P>0 then begin K:=P; while (K<=Length(HTML)) and (HTML[K]<>'>') do Inc(K); Delete(HTML,P,K-P+1) end;
 XML:=nil; Stream:=TStringStream.Create(HTML); try ReadXMLFile(XML,Stream) finally Stream.Free end;
 try Visit(XML.DocumentElement) finally XML.Free end;
 Check(DataPages>1,'Matrix did not span pages'); Check(HeaderPages>=DataPages-1,'Not all continuation pages have headers');
 WriteLn(Name,': ',HeaderPages,' continuation headers verified across ',DataPages,' matrix pages');
end;
begin
 F:=DefaultFormatSettings; F.DecimalSeparator:='.';
 Root:=IncludeTrailingPathDelimiter(GetTempDir)+'tramemath-matrix-headers-'+IntToStr(GetProcessID); ForceDirectories(Root);
 S:=TStringList.Create; Names:=TStringList.Create; Units:=TStringList.Create;
 try
 CheckCenters:=True; Source:=Fixture(3,'kN');
 Render('result',Source+'>> ResultMatrix=LoadMatrix %kN% Result <<','ResultMatrix','kN',False);
 CheckCenters:=False;
 Render('substitution',Source+'>> ResultMatrix=LoadMatrix/2 %N% Converted result <<','LoadMatrix,ResultMatrix','kN,N',True);
 CheckCenters:=True;
 Render('standalone',Source+'>> LoadMatrix %kN% <<','LoadMatrix','kN',False);
 Render('inline',Source+'Before >> LoadMatrix %kN% << after.','LoadMatrix','kN',False);
 Render('parallel',Source+'>>'+#10+'LeftMatrix=LoadMatrix %kN% Left |'+#10+'RightMatrix=LoadMatrix %kN% Right'+#10+'<<','LeftMatrix,RightMatrix','kN,kN',False,2);
 Render('landscape','---'+#10+'orientation: landscape'+#10+'---'+#10+Source+'>> ResultMatrix=LoadMatrix %kN% Result <<','ResultMatrix','kN',False);
 Render('cover','---'+#10+'title: Header test'+#10+'---'+#10+'@cover'+#10+Source+'>> ResultMatrix=LoadMatrix %kN% Result <<','ResultMatrix','kN',False);
 CheckCenters:=False; Source:=Fixture(3,'');
 Render('dimensionless',Source+'>> ResultMatrix=LoadMatrix/2 %N% Converted result <<','LoadMatrix,ResultMatrix','1,N',True);
 CheckCenters:=True; Source:=Fixture(12,'kN');
 Render('bands',Source+'>> ResultMatrix=LoadMatrix %kN% Wide matrix <<','ResultMatrix','kN',False);
 WriteLn(Checks,' repeated matrix header checks passed; artifacts: ',Root);
 finally Units.Free; Names.Free; S.Free end;
end.
