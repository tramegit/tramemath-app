program TestHidden;
{$mode objfpc}{$H+}
uses Classes,SysUtils,CalcDoc,CalcSyntax,PlotSyntax;
var D,Source,Folder:string; N:Integer; L:TStringList; P:TPlotSource; Hidden:Boolean;
procedure Check(OK:Boolean; const Name:string);
begin Inc(N); if not OK then raise Exception.Create(Name) end;
function Render(const S:string):string;
begin Result:=BuildDocument(S,Folder+'hidden.calc',True) end;
procedure Reject(const S,Context:string);
var MessageText:string;
begin
 MessageText:=''; try Render(S) except on E:Exception do MessageText:=E.Message end;
 Check(MessageText<>'','hidden error must propagate: '+Context);
 Check(Pos('hidden.calc:',MessageText)>0,'error has file context: '+Context);
end;
begin
 Folder:=IncludeTrailingPathDelimiter(GetTempDir(False)+'tramemath-hidden-'+IntToStr(GetProcessID));
 ForceDirectories(Folder); L:=TStringList.Create;
 try
 Check(IsCalculationBlockStart('  >> '+#9+'hidden  ',Hidden) and Hidden,'whitespace modifier');
 Check(IsCalculationBlockStart('>>',Hidden) and not Hidden,'ordinary opener');
 Check(not IsCalculationBlockStart('>> hidden=2 <<',Hidden),'hidden remains a variable name');
 Source:='>> hidden'+#10+'secret = 2 % m % HIDDEN_DESCRIPTION'+#10+
 'function ans = twice(x)'+#10+'ans = 2*x'+#10+'endfunction'+#10+
 'for i=1:3'+#10+'secret=secret+1m'+#10+'endfor'+#10+
 'if secret>4m'+#10+'secret=twice(secret)'+#10+'endif'+#10+
 'f = @(x) x+secret'+#10+'disp("HIDDEN_OUTPUT")'+#10+'plot([1 2],[3 4])'+#10+'title("HIDDEN_PLOT")'+#10+'<<'+#10;
 D:=Render(Source+'Visible >> f(2m) %m% << end.'+#10+'>> visible=secret %m% VISIBLE_DESCRIPTION <<');
 Check(Pos('$12 thin',D)>0,'hidden function, loop, condition and units shared with inline context');
 Check(Pos('VISIBLE_DESCRIPTION',D)>0,'subsequent visible block rendered');
 Check(Pos('HIDDEN_DESCRIPTION',D)=0,'hidden description suppressed');
 Check(Pos('HIDDEN_OUTPUT',D)=0,'disp suppressed');
 Check(Pos('HIDDEN_PLOT',D)=0,'plot suppressed');
 Check(Pos('format: "svg"',D)=0,'no hidden plot asset emitted');
 D:=Render('>> hidden'+#10+'<<');
 Check(Pos('#block(width:',D)=0,'empty hidden block');
 Check(Render('>> hidden'+#10+'a=1'+#10+'<<')=Render(''),'hidden-only document has no rendered content');
 D:=Render('Before'+#10+'>> hidden'+#10+'a=2'+#10+'<<'+#10+'After >>a<<');
 Check(Pos('#text("Before")'+#10+'#linebreak()',D)>0,'hidden block preserves prose line flow');
 Reject('>> hidden'+#10+'x=undefined_symbol'+#10+'<<','undefined variable');
 Reject('>> hidden'+#10+'x=1m+1s'+#10+'<<','incompatible units');
 Reject('>> hidden'+#10+'x=1/0'+#10+'<<','division by zero');
 Reject('>> hidden'+#10+'x=1','missing closing marker');
 D:=Render('Before'+#10+'  % COMMENT >>bad<< @newpage ![x](missing.png)'+#10+
 '% >> hidden'+#10+'After 100% complete >> 2+3 <<');
 Check(Pos('COMMENT',D)=0,'outside comment hidden including indented lines');
 Check(Pos('#pagebreak',D)=0,'comment directives ignored');
 Check(Pos('100% complete',D)>0,'percent inside prose preserved');
 Check(Pos('$5$',D)>0,'comment delimiters do not affect following inline math');
 Check(Pos('#text("Before")'+#10+'#linebreak()',D)>0,'comments preserve source line flow');
 Reject('% >> a=2 <<'+#10+'>> a <<','comment does not execute calculations');
 D:=Render('>>'+#10+'% comment inside calculation'+#10+'a=2 %m% VISIBLE_DESCRIPTION'+#10+'<<');
 Check(Pos('VISIBLE_DESCRIPTION',D)>0,'unit and description syntax unchanged');
 L.Text:='% INCLUDED_COMMENT'+#10+'>> hidden'+#10+'included=7m %m% INCLUDED_SECRET'+#10+'<<'+#10+'Included visible';
 L.SaveToFile(Folder+'part.calc');
 D:=Render('>> include "part.calc" <<'+#10+'Result >> included %m% <<');
 Check(Pos('$7 thin',D)>0,'included hidden variables shared');
 Check(Pos('Included visible',D)>0,'included visible text preserved');
 Check((Pos('INCLUDED_SECRET',D)=0) and (Pos('INCLUDED_COMMENT',D)=0),'included hidden output and comments suppressed');
 L.Text:='>> hidden'+#10+'plot([1 2],[3 4])'+#10+'<<'; P:=TPlotSource.Create(L);
 try Check(P.Graphs.Count=1,'plot settings recognize hidden block') finally P.Free end;
 WriteLn(N,' hidden blocks and comment checks passed');
 finally L.Free; DeleteFile(Folder+'part.calc'); RemoveDir(ExcludeTrailingPathDelimiter(Folder)) end;
end.
