program TestTextFlow;
{$mode objfpc}{$H+}
uses SysUtils,CalcDoc;
var D:string; N:Integer;
procedure Check(OK:Boolean; const Name:string);
begin Inc(N); if not OK then raise Exception.Create(Name) end;
begin
 D:=BuildDocument('Before >> 2m*2m %m^2% << after.'+#10+'Next line.'+#10+'Third line.',ExpandFileName('flow.calc'));
 Check(Pos('$4 thin',D)>0,'inline result'); Check(Pos('$display(4',D)=0,'inline uses text-style math');
 Check(Pos('#show math.equation.where(block: true)',D)>0,'alignment scoped to block equations');
 Check(Pos('#linebreak()',D)>Pos('after.',D),'source line break after inline prose');
 Check(Pos('#linebreak()',Copy(D,Pos('Next line.',D),MaxInt))>0,'second source line break');
 D:=BuildDocument('Paragraph one.'+#10+#10+'Paragraph two.',ExpandFileName('flow.calc'));
 Check(Pos('#linebreak()',D)=0,'blank lines separate paragraphs');
 D:=BuildDocument('Before'+#10+'# Heading'+#10+'After'+#10+'>> a=2 <<'+#10+'Final',ExpandFileName('flow.calc'));
 Check(Pos('#linebreak()',D)=0,'no forced break before block content');
 D:=BuildDocument('- One >> 1+1 <<'+#10+'- Two'+#10+'@line'+#10+'@newpage'+#10+'End',ExpandFileName('flow.calc'));
 Check(Pos('- #text("One ")$2$',D)>0,'math stays inside list item'); Check(Pos('#pagebreak(weak: false)',D)>0,'page directives retained');
 D:=BuildDocument('Text >>a=2<<, then >>a+1<< ends.',ExpandFileName('flow.calc'));
 Check(Pos('$a$ #text(" = ") $2$',D)>0,'inline assignment'); Check(Pos('$3$',D)>0,'inline context');
 WriteLn(N,' text and inline layout checks passed');
end.
