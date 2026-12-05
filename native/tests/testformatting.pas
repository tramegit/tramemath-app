program TestFormatting;
{$mode objfpc}{$H+}
uses Classes,SysUtils,Math,CalcCore,CalcMetadata,CalcDoc,CalcProgram;
var E:TCalcEngine; Q:TQuantity; S,D,Header,Body:string; M:TDocumentMetadata; Checks:Integer;
procedure Check(OK:Boolean; const Name:string);
begin Inc(Checks); if not OK then raise Exception.Create(Name) end;
procedure Reject(const Source:string);
var Failed:Boolean;
begin Failed:=False; try BuildDocument(Source,ExpandFileName('test.calc')) except Failed:=True end; Check(Failed,'invalid precision rejected') end;
begin
 E:=TCalcEngine.Create;
 try
 Check(E.DecimalPlaces=-1,'automatic default'); Check(E.Statement('x=1/3')='x = 1/3 = 0.3333333333','automatic unchanged');
 E.DecimalPlaces:=4; Check(E.Statement('x')='0.3333','four places');
 Q:=E.Eval('x*3'); Check(Abs(Q.V-1)<1e-14,'calculation precision preserved');
 Check(E.Statement('n=-0.00001')='n = 0.0000','no negative zero');
 Check(E.Statement('load=12.34567 %kN%Load')='load = 12.3457 kN — Load','units and description');
 Check(E.Statement('load %N%')='12345.6700 N','unit conversion before rounding');
 Check(E.Statement('a=[1/3,2/3;1,2]')='a = [1/3,2/3;1,2] = [0.3333, 0.6667; 1.0000, 2.0000]','matrix results');
 E.ShowSubstitution:=True; S:=E.Statement('b=x*2'); Check(Pos('(0.3333)',S)>0,'substitution precision');
 E.DecimalPlaces:=0; Check(E.Statement('1.8')='2','zero decimal places');
 E.DecimalPlaces:=12; Check(E.Statement('1/3')='0.333333333333','twelve places');
 S:=WithDecimalPlaces('# A'+#10+'>>x=1/3<<',4); Check(ReadDecimalPlaces(S)=4,'metadata saved');
 D:=BuildDocument(S,ExpandFileName('test.calc')); Check(Pos('0.3333',D)>0,'document precision'); Check(Pos('0.3333333333',D)=0,'document rounded');
 S:=WithDecimalPlaces(S,2); Check(ReadDecimalPlaces(S)=2,'precision replaces existing value');
 ReadMetadata(S,M,Body,Header); M.Title:='Example'; S:=WriteMetadata(S,M); Check(ReadDecimalPlaces(S)=2,'document dialog preserves precision');
 Check(ReadDecimalPlaces(WithDecimalPlaces(S,-1))=-1,'auto round trip');
 Reject('---'+#10+'decimals: 13'+#10+'---'); Reject('---'+#10+'decimals: -2'+#10+'---'); Reject('---'+#10+'decimals: 2'+#10+'decimals: 3'+#10+'---');
 D:=BuildDocument('First'+#10+'@line'+#10+'@newpage'+#10+'Second',ExpandFileName('test.calc'));
 Check(Pos('#line(length: 100%, stroke: 0.5pt',D)>0,'thin separator'); Check(Pos('#pagebreak(weak: false)',D)>0,'forced page break');
 Check(Pos('#line(',BuildDocument('Text @line',ExpandFileName('test.calc')))=0,'directives occupy their own lines');
 D:=BuildDocument('Text @newpage',ExpandFileName('test.calc')); Check((Pos('@newpage',D)>0) and (Pos('#pagebreak(',D)=0),'inline directive remains text');
 D:=BuildDocument('Before'+#10+'@newline'+#10+'After',ExpandFileName('test.calc'));
 Check(Pos('#v(1em, weak: false)',D)>0,'newline reserves one line of vertical space');
 D:=BuildDocument('Text @newline',ExpandFileName('test.calc')); Check(Pos('#v(1em',D)=0,'newline must occupy its own line');
 Check(ReadPageOrientation('# Default')='portrait','default portrait');
 S:=WithPageOrientation(WithDecimalPlaces('# Orientation'+#10+'Text',4),'Landscape');
 Check(ReadPageOrientation(S)='landscape','orientation round trip');
 Check(ReadDecimalPlaces(S)=4,'orientation retains decimal precision');
 D:=BuildDocument(S,ExpandFileName('test.calc')); Check(Pos('flipped: true',D)>0,'landscape reaches Typst');
 S:=WithPageOrientation(S,'portrait'); Check(ReadPageOrientation(S)='portrait','orientation replaces prior setting');
 Check(Pos('flipped: true',BuildDocument(S,ExpandFileName('test.calc')))=0,'portrait restores page dimensions');
 ReadMetadata(S,M,Body,Header); M.Title:='Orientation'; S:=WriteMetadata(S,M); Check(ReadPageOrientation(S)='portrait','document dialog preserves orientation');
 Reject('---'+#10+'orientation: diagonal'+#10+'---');
 Reject('---'+#10+'orientation: portrait'+#10+'orientation: landscape'+#10+'---');
 WriteLn(Checks,' precision and page directive checks passed');
 finally E.Free end;
end.
