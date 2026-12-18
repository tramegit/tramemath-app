program TestFill;
{$mode objfpc}{$H+}
uses Classes,SysUtils,CalcCore,CalcProgram,CalcPlot,PlotSyntax,DOM,XMLRead;
var E:TCalcEngine; P:TCalcProgram; L,O:TStringList; Tests:Integer; SVG,Source,Rewritten:string;
    Series:TPlotSeriesSettings; Model:TPlotSource; Graph:TPlotSettings; Stream:TStringStream; D:TXMLDocument;
procedure Check(OK:Boolean; const Message:string);
begin Inc(Tests); if not OK then raise Exception.Create('FAILED: '+Message) end;
procedure Run(const S:string);
begin L.Text:=S; O.Free; O:=nil; O:=P.Execute(L); SVG:=O.Text end;
procedure Reject(const S:string);
var Failed:Boolean;
begin Failed:=False; try Run(S) except Failed:=True end; Check(Failed,'reject '+S) end;
begin
 E:=TCalcEngine.Create; P:=TCalcProgram.Create(E,False); L:=TStringList.Create; O:=nil;
 try
 Run('fill([1 1 2 2],[0 2 3 0],"blue","facealpha",0.25,"edgecolor","none");'+#10+'hold on;'+#10+'plot([0 3],[1 4],"r-");'+#10+'grid on;');
 Check(O.Count=1,'area and curve share one graph');
 Check(Pos('<polygon fill="#1765b3" fill-opacity="0.25"',SVG)>0,'named fill color and opacity');
 Check(Pos('286.8589744,',SVG)>0,'left fill bound is x=1 within view 0 to 3 plus marker padding');
 Check(Pos('463.1410256,',SVG)>0,'right fill bound is x=2 within view 0 to 3 plus marker padding');
 Check(Pos('<polygon',SVG)<Pos('stroke="#dce3ea"',SVG),'fill is behind grid');
 Check(Pos('<polygon',SVG)<Pos('<polyline',SVG),'fill is behind line series');
 Stream:=TStringStream.Create(Copy(O[0],Length(PlotOutputPrefix)+1,MaxInt));
 try ReadXMLFile(D,Stream); D.Free; Check(True,'valid SVG XML') finally Stream.Free end;
 Run('fill([0 1 0]*m,[0 0 1]*kN,"cyan","facealpha",0.5,"edgecolor","red");');
 Check(Pos('fill="#009999"',SVG)>0,'physical coordinate vectors accepted'); Check(Pos('stroke="#d62728"',SVG)>0,'independent edge color');
 Run('plot([0 1],[0 1]);'+#10+'fill([0 1 0],[0 0 1],"green");'); Check(O.Count=2,'fill without hold starts a new plot');
 Reject('fill([0 1],[0 1],"blue");'); Reject('fill([0 1 0],[0 1],"blue");');
 Reject('fill([0 1 0],[0 1 0],"blue","facealpha",-0.1);'); Reject('fill([0 1 0],[0 1 0],"blue","facealpha",1.1);');
 Reject('fill([0 1 0],[0 1 0],"blue","facealpha",1m);');
 Reject('fill([0 1 0],[0 1 0],"invalid");'); Reject('fill([0 1 0],[0 1 0],"blue","edgecolor","invalid");');
 Series:=TPlotSeriesSettings.Create('fill(xx,yy,"blue","facealpha",0.25,"edgecolor","red");',0);
 try
 Check(Series.Command='fill','plot manager recognizes fill'); Check(Pos('xx, yy',Series.SourceLine)>0,'plot manager preserves polygon data');
 Check(Pos('"facealpha", 0.25',Series.SourceLine)>0,'plot manager preserves opacity'); Check(Pos('"edgecolor", "red"',Series.SourceLine)>0,'plot manager preserves edge color');
 finally Series.Free end;
 Source:='>>'+#10+'xx=[0 1 0];'+#10+'yy=[0 0 1];'+#10+'fill(xx,yy,"blue","facealpha",0.25,"edgecolor","none");'+#10+'hold on;'+#10+'plot(xx,yy,"b-");'+#10+'grid on;'+#10+'<<';
 L.Text:=Source; Model:=TPlotSource.Create(L);
 try
 Check(Model.Graphs.Count=1,'plot manager groups fill with held line'); Graph:=TPlotSettings(Model.Graphs[0]); Check(Graph.Series.Count=2,'both series editable');
 TPlotSeriesSettings(Graph.Series[0]).Color:='green'; Graph.Changed:=True; Rewritten:=Model.UpdatedText(0);
 L.Text:=Rewritten; L.Delete(L.Count-1); L.Delete(0); O.Free; O:=nil; O:=P.Execute(L);
 Check(Pos('fill="#228833" fill-opacity="0.25"',O.Text)>0,'edited fill remains renderable with its opacity');
 finally Model.Free end;
 WriteLn(Tests,' filled-area, opacity, units, layering and plot-manager checks passed.');
 finally O.Free; L.Free; P.Free; E.Free end;
end.
