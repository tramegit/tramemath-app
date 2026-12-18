program TestVectorHeaders;
{$mode objfpc}{$H+}
uses Classes,SysUtils,Process,DOM,XMLRead,CalcDoc;
type TWord=record Text:string; X,Y,Right,Bottom:Double end;
var Root,Log,HTML,Source:string; S,Names,Units:TStringList; XML:TXMLDocument; Stream:TStringStream;
 Words:array of TWord; Checks,Page,DataPages,HeaderPages,FirstDataPage,P,K,ExpectedLanes:Integer;
 Bases,Factors:array of Double; PageWidth:Double; F:TFormatSettings;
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
function NumberIn(const Text:string; out Value:Double):Boolean;
var A,B:Integer;
begin
 A:=1; while (A<=Length(Text)) and not (Text[A] in ['0'..'9','-']) do Inc(A);
 B:=A; while (B<=Length(Text)) and (Text[B] in ['0'..'9','.','e','E','+','-']) do Inc(B);
 Result:=(B>A) and TryStrToFloat(Copy(Text,A,B-A),Value,F);
end;
procedure CheckPage;
var I,J,Lane,N,HCount,DCount,A,B,Total,StartIndex,EndIndex,Index,Previous,BodyStart,BodyEnd:Integer;
 Header:array[0..1] of string; HeaderBody,RangeText,UnitName:string;
 HasData:array[0..1] of Boolean; Value,Mapped:Double;
begin
 Header[0]:=''; Header[1]:=''; FillChar(HasData,SizeOf(HasData),0); HCount:=0; DCount:=0;
 for I:=0 to High(Words) do begin
 Lane:=0; if (ExpectedLanes=2) and (Words[I].X>PageWidth/2) then Lane:=1;
 if Words[I].Bottom<52 then begin
 Check((Words[I].Y>=5) and (Words[I].X>=56) and (Words[I].Right<=PageWidth-56),'Vector header outside page');
 Header[Lane]+=PlainMath(Words[I].Text)+' ';
 end else if NumberIn(Words[I].Text,Value) and (Value>=1000) then begin Inc(DCount); HasData[Lane]:=True end;
 end;
 if DCount>0 then begin Inc(DataPages); if FirstDataPage=0 then FirstDataPage:=Page end;
 for Lane:=0 to ExpectedLanes-1 do begin
 HeaderBody:=Header[Lane]; if HeaderBody='' then Continue; Inc(HCount);
 Check(HasData[Lane],'Vector header leaked onto a non-vector page');
 N:=-1; for J:=0 to Names.Count-1 do if Pos(Names[J]+' ',HeaderBody)>0 then begin N:=J; Break end;
 Check(N>=0,'Wrong vector name: '+HeaderBody); UnitName:=Units[N];
 Check(Pos('['+UnitName+']',StringReplace(HeaderBody,' ','',[rfReplaceAll]))>0,'Wrong vector units: '+HeaderBody);
 A:=Pos('Indices ',HeaderBody); Check(A>0,'Missing index range');
 RangeText:=Trim(Copy(HeaderBody,A+8,MaxInt)); B:=Pos('–',RangeText); Check(B>0,'Missing range delimiter');
 Check(TryStrToInt(Trim(Copy(RangeText,1,B-1)),StartIndex),'Invalid first index');
 Delete(RangeText,1,B+Length('–')-1); B:=Pos('/',RangeText);
 Check(TryStrToInt(Trim(Copy(RangeText,1,B-1)),EndIndex),'Invalid last index');
 Check(TryStrToInt(Trim(Copy(RangeText,B+1,MaxInt)),Total) and (Total=1200),'Wrong vector length');
 BodyStart:=0; BodyEnd:=0; Previous:=0;
 for I:=0 to High(Words) do begin
 if Words[I].Bottom<52 then Continue;
 if (ExpectedLanes=2) and ((Words[I].X>PageWidth/2)<>(Lane=1)) then Continue;
 if not NumberIn(Words[I].Text,Value) then Continue;
 Mapped:=(Value-Bases[N])/Factors[N]; Index:=Round(Mapped);
 if (Abs(Mapped-Index)>0.0001) or (Index<1) or (Index>Total) then Continue;
 // A subsequent occurrence or result can begin on the same page.
 if (Previous>0) and (Index<=Previous) then Break;
 if BodyStart=0 then BodyStart:=Index; BodyEnd:=Index; Previous:=Index;
 end;
 Check((StartIndex=BodyStart) and (EndIndex=BodyEnd),'Header range does not match visible elements: '+HeaderBody+' actual '+IntToStr(BodyStart)+'–'+IntToStr(BodyEnd));
 end;
 if HCount>0 then Inc(HeaderPages);
 if (FirstDataPage>0) and (Page>FirstDataPage) and (DCount>0) then Check(HCount=ExpectedLanes,'Missing vector continuation header on page '+IntToStr(Page));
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
procedure Render(const Name,Text,VectorNames,VectorUnits:string; const ValueBases,ValueFactors:array of Double; Values:Boolean; Lanes:Integer=1);
var OK:Boolean; I:Integer;
begin
 Page:=0; DataPages:=0; HeaderPages:=0; FirstDataPage:=0; ExpectedLanes:=Lanes;
 Names.CommaText:=VectorNames; Units.CommaText:=VectorUnits;
 SetLength(Bases,Length(ValueBases)); SetLength(Factors,Length(ValueFactors));
 for I:=0 to High(ValueBases) do begin Bases[I]:=ValueBases[I]; Factors[I]:=ValueFactors[I] end;
 S.Text:=BuildDocument(Text+#10+'@newpage'+#10+'AFTER_VECTOR',Root+'/'+Name+'.calc',Values); S.SaveToFile(Root+'/'+Name+'.typ');
 OK:=RunCommand('bin/typst',['compile','--root',Root,Root+'/'+Name+'.typ',Root+'/'+Name+'.pdf'],Log); Check(OK,'Typst '+Name+': '+Log);
 Check(Pos('warning:',Log)=0,'Vector layout warning: '+Log);
 OK:=RunCommand('pdftotext',['-bbox',Root+'/'+Name+'.pdf',Root+'/'+Name+'.html'],Log); Check(OK,'PDF extraction: '+Log);
 S.LoadFromFile(Root+'/'+Name+'.html'); HTML:=S.Text; P:=Pos('<!DOCTYPE',HTML);
 if P>0 then begin K:=P; while (K<=Length(HTML)) and (HTML[K]<>'>') do Inc(K); Delete(HTML,P,K-P+1) end;
 XML:=nil; Stream:=TStringStream.Create(HTML); try ReadXMLFile(XML,Stream) finally Stream.Free end;
 try Visit(XML.DocumentElement) finally XML.Free end;
 Check(DataPages>1,'Vector did not span pages'); Check(HeaderPages>=DataPages-1,'Missing repeated vector headers');
 WriteLn(Name,': ',HeaderPages,' headers with exact page index ranges checked across ',DataPages,' vector pages');
end;
begin
 F:=DefaultFormatSettings; F.DecimalSeparator:='.';
 Root:=IncludeTrailingPathDelimiter(GetTempDir)+'tramemath-vector-headers-'+IntToStr(GetProcessID); ForceDirectories(Root);
 S:=TStringList.Create; Names:=TStringList.Create; Units:=TStringList.Create;
 Source:='>> hidden'+#10+'LoadVector=10001:11200 %kN% Data'+#10+'SecondVector=LoadVector+2000kN %kN% Second data'+#10+'ColumnVector=LoadVector'+chr(39)+' %kN% Column data'+#10+'<<'+#10;
 try
 Render('result',Source+'>> ResultVector=LoadVector %kN% Result <<','ResultVector','kN',[10000],[1],False);
 Render('substitution',Source+'>> ResultVector=2*LoadVector %kN% Scaled result <<','LoadVector,ResultVector','kN,kN',[10000,20000],[1,2],True);
 Render('inputs',Source+'>> ResultVector=LoadVector+SecondVector %kN% Two inputs <<','LoadVector,SecondVector,ResultVector','kN,kN,kN',[10000,12000,22000],[1,1,2],True);
 Render('units',Source+'>> ResultVector=LoadVector/2 %N% Converted result <<','LoadVector,ResultVector','kN,N',[10000,5000000],[1,500],True);
 Render('column',Source+'>> ResultVector=ColumnVector %kN% Column result <<','ResultVector','kN',[10000],[1],False);
 Render('transpose',Source+'>> ResultVector=LoadVector'+chr(39)+' %kN% Transposed result <<','LoadVector,ResultVector','kN,kN',[10000,10000],[1,1],True);
 Render('inline',Source+'Before >> LoadVector %kN% << after.','LoadVector','kN',[10000],[1],False);
 Render('named-matrix',Source+'>> hidden'+#10+'Matrix=LoadVector %kN% Named vector'+#10+'<<'+#10+'>> Matrix %kN% <<','Matrix','kN',[10000],[1],False);
 Render('unnamed',Source+'>> [10001:11200] %kN% <<','Vector','kN',[10000],[1],False);
 Render('standalone',Source+'>> LoadVector %kN% <<','LoadVector','kN',[10000],[1],False);
 Render('landscape','---'+#10+'orientation: landscape'+#10+'---'+#10+Source+'>> ResultVector=LoadVector %kN% Result <<','ResultVector','kN',[10000],[1],False);
 Render('parallel',Source+'>>'+#10+'LeftVector=LoadVector %kN% Left |'+#10+'RightVector=2*LoadVector %kN% Right'+#10+'<<','LeftVector,RightVector','kN,kN',[10000,20000],[1,2],False,2);
 Render('cover','---'+#10+'title: Vector headers'+#10+'---'+#10+'@cover'+#10+Source+'>> ResultVector=LoadVector %kN% Result <<','ResultVector','kN',[10000],[1],False);
 WriteLn(Checks,' vector name, unit and exact index header checks passed; artifacts: ',Root);
 finally Units.Free; Names.Free; S.Free end;
end.
