program TestPDFGeometry;
{$mode objfpc}{$H+}
uses Classes,SysUtils,Process,DOM,XMLRead,CalcDoc;
var Root,Log,HTML:string; S:TStringList; XML:TXMLDocument; Stream:TStringStream;
 BeforeY,AfterY,FirstY,SecondY:Double; F:TFormatSettings; P,K:Integer;
procedure Visit(Node:TDOMNode);
var C:TDOMNode; WordText:string; Y:Double;
begin
 if (Node.NodeType=ELEMENT_NODE) and ((UTF8Encode(Node.LocalName)='word') or (UTF8Encode(Node.NodeName)='word')) then begin
 WordText:=UTF8Encode(Node.TextContent); Y:=StrToFloat(UTF8Encode(TDOMElement(Node).GetAttribute('yMin')),F);
 case WordText of 'Before':BeforeY:=Y; 'after.':AfterY:=Y; 'First':FirstY:=Y; 'Second':SecondY:=Y end;
 end;
 C:=Node.FirstChild; while C<>nil do begin Visit(C); C:=C.NextSibling end;
end;
procedure Check(OK:Boolean; const Name:string);
begin if not OK then raise Exception.Create(Name) end;
begin
 Root:=IncludeTrailingPathDelimiter(GetTempDir)+'tramemath-text-layout-'+IntToStr(GetProcessID); ForceDirectories(Root);
 F:=DefaultFormatSettings; F.DecimalSeparator:='.'; BeforeY:=-1; AfterY:=-1; FirstY:=-1; SecondY:=-1;
 S:=TStringList.Create; XML:=nil;
 try
 S.Text:=BuildDocument('>> hidden'+#10+'side=2m %m% HIDDEN_DESCRIPTION'+#10+'disp("HIDDEN_OUTPUT")'+#10+'plot([1 2],[3 4])'+#10+'<<'+#10+
 'Before >> side*side % m^2 % << after.'+#10+'First source line.'+#10+
 '% HIDDEN_COMMENT >> invalid expression <<'+#10+'>> hidden'+#10+'side=3m'+#10+'<<'+#10+'Second source line.',Root+'/flow.calc'); S.SaveToFile(Root+'/flow.typ');
 Check(RunCommand('bin/typst',['compile','--root',Root,Root+'/flow.typ',Root+'/flow.pdf'],Log),'Typst: '+Log);
 Check(RunCommand('pdftotext',['-bbox',Root+'/flow.pdf',Root+'/flow.html'],Log),'pdftotext: '+Log);
 S.LoadFromFile(Root+'/flow.html'); HTML:=S.Text; P:=Pos('<!DOCTYPE',HTML);
 Check(Pos('HIDDEN_',HTML)=0,'Hidden output or comments leaked into PDF text');
 if P>0 then begin K:=P; while (K<=Length(HTML)) and (HTML[K]<>'>') do Inc(K); Delete(HTML,P,K-P+1) end;
 Stream:=TStringStream.Create(HTML); try ReadXMLFile(XML,Stream) finally Stream.Free end; Visit(XML.DocumentElement);
 Check((BeforeY>=0) and (AfterY>=0) and (FirstY>=0) and (SecondY>=0),'Missing PDF text words');
 Check(Abs(BeforeY-AfterY)<0.1,'Inline mathematics forced a line break');
 Check(FirstY>BeforeY+5,'First source newline was collapsed');
 Check(SecondY>FirstY+5,'Second source newline was collapsed');
 Check(Abs((SecondY-FirstY)-(FirstY-BeforeY))<0.1,'Hidden block or comment inserted extra vertical space');
 Check(Pos('format: "svg"',BuildDocument('>> hidden'+#10+'plot([1 2],[3 4])'+#10+'<<',Root+'/flow.calc'))=0,'Hidden plot emitted');
 S.Text:=BuildDocument('>> hidden'+#10+'a=2m'+#10+'<<',Root+'/flow.calc'); S.SaveToFile(Root+'/flow.typ');
 Check(RunCommand('bin/typst',['compile','--root',Root,Root+'/flow.typ',Root+'/flow.pdf'],Log),'Hidden-only Typst document: '+Log);
 WriteLn('PDF geometry passed: inline prose, source line breaks, hidden output and comments without extra spacing, hidden-only document.');
 finally XML.Free; S.Free; DeleteFile(Root+'/flow.typ'); DeleteFile(Root+'/flow.pdf'); DeleteFile(Root+'/flow.html'); RemoveDir(Root) end;
end.
