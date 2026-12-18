program TestDocumentOptions;
{$mode objfpc}{$H+}
uses SysUtils,DocumentOptions,CalcMetadata;
var O,R:TDocumentOptions; Source,S,Body,Header:string; M:TDocumentMetadata; N:Integer;
procedure Check(OK:Boolean; const Message:string);
begin Inc(N); if not OK then raise Exception.Create(Message) end;
procedure Reject(const Source,Expected:string);
var Raised:Boolean;
begin Raised:=False; try R:=ReadDocumentOptions(Source) except on E:Exception do begin Raised:=True; Check(Pos(Expected,E.Message)>0,'Unexpected validation error: '+E.Message) end end; Check(Raised,'Invalid option accepted') end;
begin
 O:=DefaultDocumentOptions; Check(O.MarginTop=20,'Default margins'); Check(O.HeaderImageWidth=30,'Default header image width'); Check(O.Styles[dsMath].Font='New Computer Modern Math','Bundled math default');
 Source:='---'+LineEnding+'title: Test'+LineEnding+'decimals: 3'+LineEnding+'orientation: landscape'+LineEnding+'custom-key: preserved'+LineEnding+'---'+LineEnding+'# Body'+LineEnding+'>>'+LineEnding+'a=3m'+LineEnding+'<<'+LineEnding;
 Check(O.SummaryNumber,'Default numbering'); O.SummaryNumber:=False;
 Check(O.SummaryStart=1,'Default summary'); O.SummaryStart:=4;
 Reject('---'+#10+'summary-start: 0'+#10+'---','positive integer');
 Reject('---'+#10+'summary-start: 2.5'+#10+'---','positive integer');
 O.MarginTop:=24.5; O.MarginBottom:=18; O.HeaderLines[0]:='Relatório "A" — cálculo'; O.HeaderLines[1]:='Client: Example'; O.HeaderLines[2]:='Project'; O.FooterLines[0]:='Revision 2'; O.FooterLines[1]:='Prepared by A'; O.HeaderRule:=True; O.FooterRule:=True; O.HeaderImage:='images/company.png'; O.HeaderImagePosition:='right'; O.HeaderImageWidth:=34.5;
 O.Styles[dsBody].Font:='Liberation Serif'; O.Styles[dsBody].Size:=11.5; O.Styles[dsBody].Color:='#1234ab'; O.Styles[dsCoverTitle].Size:=36;
 S:=WriteDocumentOptions(Source,O); R:=ReadDocumentOptions(S);
 Check(not R.SummaryNumber,'Unnumbered headings persisted');
 Check(R.SummaryStart=4,'Summary start persisted');
 Check(R.HeaderLines[0]=O.HeaderLines[0],'UTF8 and quote roundtrip'); Check(R.FooterLines[1]='Prepared by A','Footer line two persisted'); Check(R.HeaderLines[2]='Project','Header line three persisted'); Check(R.HeaderRule and R.FooterRule,'Rules persisted'); Check(R.HeaderImage='images/company.png','Image persisted'); Check(R.HeaderImagePosition='right','Image position persisted'); Check(R.HeaderImageWidth=34.5,'Image width persisted'); Check(R.MarginTop=24.5,'Fractional margin persisted'); Check(R.Styles[dsBody].Font='Liberation Serif','Font family persisted'); Check(R.Styles[dsBody].Size=11.5,'Font size persisted'); Check(R.Styles[dsBody].Color='#1234ab','Color persisted'); Check(R.Styles[dsCoverTitle].Size=36,'Cover title size persisted');
 Check(Pos('custom-key: preserved',S)>0,'Unknown metadata lost'); Check(ReadDecimalPlaces(S)=3,'Decimals lost'); Check(ReadPageOrientation(S)='landscape','Orientation lost'); ReadMetadata(S,M,Body,Header); Check(Pos('# Body'+LineEnding+'>>',Body)=1,'Calculation body changed'); Check(WriteDocumentOptions(S,O)=S,'Repeated Apply changed document');
 Reject('---'+#10+'margin-top: nan'+#10+'---','Top margin'); Reject('---'+#10+'margin-left: -1'+#10+'---','Left margin'); Reject('---'+#10+'font-body-color: "#xyzxyz"'+#10+'---','color'); Reject('---'+#10+'header-rule: yes'+#10+'---','true or false'); Reject('---'+#10+'font-body-size: 0'+#10+'---','font size'); Reject('---'+#10+'header-image: ../secret.png'+#10+'---','inside'); Reject('---'+#10+'header-line-1: "one\ntwo"'+#10+'---','one line'); Reject('---'+#10+'margin-top: 20'+#10+'margin-top: 22'+#10+'---','Duplicate');
 WriteLn(N,' document option persistence and validation checks passed');
end.
