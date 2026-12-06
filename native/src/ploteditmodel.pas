unit PlotEditModel;
{$mode objfpc}{$H+}
interface
uses Classes,SysUtils,Contnrs,CalcPlot,CalcSyntax;
type
 TEditorSeries=class
  Line:Integer; Kind,Arguments:string; Options:TStringList;
  constructor Create(const Source:string='plot([0 1],[0 1])'; ALine:Integer=-1);
  destructor Destroy; override;
  function Source:string;
  function Clone:TEditorSeries;
 end;
 TEditorGraph=class
  StartLine,EndLine,BlockEnd:Integer; Owned,ParameterData:TStringList; Series:TObjectList;
  TitleText,XLabel,YLabel,XUnit,YUnit,XLimits,YLimits,Size,LegendPosition,XScaleMode,YScaleMode:string;
  Grid,Legend,Equal,ColorBar,Locked,Interleaved:Boolean; Diagnostic:string;
  constructor Create; destructor Destroy; override;
  function Controls:TStringList;
 end;
 TPlotEditModel=class
  Lines:TStringList; Graphs:TObjectList; CaretLine,InsertLine,Selected:Integer; Inside:Boolean;
  Definitions:TStringList;
  constructor Create(const Source:string; Line:Integer);
  destructor Destroy; override;
  procedure ReplaceLines(First,Last:Integer; Replacement:TStrings);
  function FindDefinition(const Name:string; Index:Integer):Integer;
  function Prefix(Index:Integer):string;
  function Updated(Index:Integer):string;
  function NewGraph:TEditorGraph;
 end;
function PlotSliderSteps(A,B,Step:Double):Integer;
function PlotQuote(const S:string):string;
function PlotHead(const S:string):string;
implementation
uses StrUtils,Math;
function PlotSliderSteps(A,B,Step:Double):Integer;
var Span:Extended;
begin
 if IsNan(A) or IsNan(B) or IsNan(Step) or IsInfinite(A) or IsInfinite(B) or IsInfinite(Step) or (A>=B) or (Step<=0) then
 raise Exception.Create('Use finite, increasing parameter bounds and a positive step');
 // Extended arithmetic avoids overflow for finite Double bounds and tiny steps.
 Span:=(Extended(B)-Extended(A))/Extended(Step);
 if Span>10000 then raise Exception.Create('A slider supports at most 10000 steps; increase the step.');
 Result:=Max(1,Ceil(Span));
end;
function PlotQuote(const S:string):string;
begin Result:='"'+StringReplace(S,'"','""',[rfReplaceAll])+'"' end;
function Strip(const S:string):string;
begin Result:=Trim(S); if EndsStr(';',Result) then Delete(Result,Length(Result),1) end;
function PlotHead(const S:string):string;
var P:Integer;
begin Result:=Strip(S); P:=Pos('(',Result); if P=0 then P:=Pos(' ',Result); if P>0 then Result:=Copy(Result,1,P-1); Result:=LowerCase(Result); if IsPlotCommand(Result) then Result:=PlotCommandName(S) end;
constructor TEditorSeries.Create(const Source:string; ALine:Integer);
var A:TStringList; S,Fmt,K,V:string; I,J,P,DataCount:Integer;
begin
 inherited Create; Line:=ALine; Options:=TStringList.Create; Options.CaseSensitive:=False;
 Options.Values['color']:='"blue"'; Options.Values['linewidth']:='1.5'; Options.Values['linestyle']:='"-"'; Options.Values['marker']:='"none"'; Options.Values['markersize']:='6'; Options.Values['facealpha']:='1';
 S:=Strip(Source); Kind:=PlotHead(S);
 if AnsiMatchStr(Kind,['scatter','bar','barh','hist','area','imagesc','fill']) then Options.Values['linestyle']:=PlotQuote('none');
 if Kind='scatter' then Options.Values['marker']:=PlotQuote('o');
 P:=Pos('(',S); if (P=0) or not EndsStr(')',S) then raise Exception.Create('Use a parenthesized plot command');
 A:=SplitArguments(Copy(S,P+1,Length(S)-P-1));
 try
 I:=0; while (I<A.Count) and (A[I]<>'') and not (A[I][1] in ['"',chr(39)]) do begin if Arguments<>'' then Arguments+=', '; Arguments+=A[I]; Inc(I) end;
 DataCount:=I;
 if (I<A.Count) and ((A.Count-I) mod 2=1) then begin
 Fmt:=StringArgument(A[I]); Inc(I);
 if Kind='fill' then Options.Values['facecolor']:=PlotQuote(Fmt)
 else if (Kind='scatter') and (Length(Fmt)>1) and (Fmt<>'--') and (Fmt<>'-.') then Options.Values['color']:=PlotQuote(Fmt)
 else if AnsiMatchStr(Fmt,['grouped','stacked']) then Options.Values['layout']:=PlotQuote(Fmt)
 else begin
 for J:=Length(Fmt) downto 1 do if Fmt[J] in ['r','g','b','k','m','c','y','w'] then begin Options.Values['color']:=PlotQuote(Fmt[J]); Delete(Fmt,J,1) end;
 for J:=Length(Fmt) downto 1 do if (Fmt<>'-.') and (Fmt[J] in ['o','s','d','^','v','<','>','x','+','*','.']) then begin Options.Values['marker']:=PlotQuote(Fmt[J]); Delete(Fmt,J,1) end;
 if Fmt='' then Fmt:='none'; Options.Values['linestyle']:=PlotQuote(Fmt);
 end end;
 if (A.Count-I) mod 2<>0 then raise Exception.Create('Unsupported plot arguments');
 while I<A.Count do begin K:=LowerCase(StringArgument(A[I])); Options.Values[K]:=A[I+1]; Inc(I,2) end;
 // Move positional settings into their editable controls. The renderer gives
 // these positional arguments precedence over equivalent name/value options.
 if (Kind='scatter') and (DataCount=3) then begin Arguments:=A[0]+', '+A[1]; Options.Values['markersize']:='sqrt('+A[2]+')' end;
 if (Kind='hist') and (DataCount=2) then begin Arguments:=A[0]; Options.Values['bins']:=A[1] end;
 if (Kind='contour') and (DataCount in [2,4]) then begin
 Arguments:=A[0]; for J:=1 to DataCount-2 do Arguments+=', '+A[J]; Options.Values['levels']:=A[DataCount-1];
 end;
 // These properties are decoded as strings by the editor. Reject bad source types
 // here so the document parser can show a locked-graph diagnostic safely.
 for J:=0 to Options.Count-1 do if AnsiMatchStr(LowerCase(Options.Names[J]),['color','displayname','linestyle','marker','facecolor','layout','markerfacecolor']) then begin
 try StringArgument(Options.ValueFromIndex[J])
 except on Ex:Exception do raise Exception.Create(Options.Names[J]+' requires a quoted string') end;
 end;
 if Kind='line' then begin Arguments:=Options.Values['xdata']+', '+Options.Values['ydata']; Options.Delete(Options.IndexOfName('xdata')); Options.Delete(Options.IndexOfName('ydata')) end;
 finally A.Free end;
end;
destructor TEditorSeries.Destroy;
begin Options.Free; inherited end;
function TEditorSeries.Source:string;
var I:Integer; K,V:string;
begin
 if Kind='line' then begin with SplitArguments(Arguments) do try if Count<>2 then raise Exception.Create('Line data requires two expressions: X, Y. Example: [0 1], [0 1].'); if (Trim(Strings[0])='') or (Trim(Strings[1])='') then raise Exception.Create('Line data requires both X and Y expressions. Example: [0 1], [0 1].'); Result:='line("xdata", '+Strings[0]+', "ydata", '+Strings[1] finally Free end end
 else begin Result:=Kind+'('+Arguments; if Kind='fill' then begin V:=Options.Values['facecolor']; if V='' then V:='"blue"'; Result+=', '+V end end;
 for I:=0 to Options.Count-1 do begin
 K:=Options.Names[I]; V:=Options.ValueFromIndex[I]; if (V='') or ((Kind='fill') and (K='facecolor')) then Continue;
 Result+=', '+PlotQuote(K)+', '+V;
 end;
 Result+=');';
end;
function TEditorSeries.Clone:TEditorSeries;
begin Result:=TEditorSeries.Create(Source); Result.Line:=-1 end;
constructor TEditorGraph.Create;
begin inherited; Series:=TObjectList.Create(True); Owned:=TStringList.Create; ParameterData:=TStringList.Create; StartLine:=-1; EndLine:=-1; BlockEnd:=-1; Grid:=True; LegendPosition:='northeast'; Size:='180, 110' end;
destructor TEditorGraph.Destroy;
begin ParameterData.Free; Series.Free; Owned.Free; inherited end;
function TEditorGraph.Controls:TStringList;
var I:Integer; S:string;
begin
 Result:=TStringList.Create;
 if Grid then Result.Add('grid on;') else Result.Add('grid off;');
 Result.Add('title('+PlotQuote(TitleText)+');'); Result.Add('xlabel('+PlotQuote(XLabel)+');'); Result.Add('ylabel('+PlotQuote(YLabel)+');');
 if XUnit<>'' then Result.Add('xunit('+PlotQuote(XUnit)+');'); if YUnit<>'' then Result.Add('yunit('+PlotQuote(YUnit)+');');
 if XScaleMode<>'' then Result.Add('xscale('+PlotQuote(XScaleMode)+');'); if YScaleMode<>'' then Result.Add('yscale('+PlotQuote(YScaleMode)+');');
 if XLimits<>'' then Result.Add('xlim('+XLimits+');'); if YLimits<>'' then Result.Add('ylim('+YLimits+');');
 if Equal then Result.Add('axis("equal");') else Result.Add('axis("normal");');
 if Legend then Result.Add('legend("location", '+PlotQuote(LegendPosition)+');') else Result.Add('legend("off");');
 if ColorBar then Result.Add('colorbar on;') else Result.Add('colorbar off;');
 Result.Add('plotsize('+Size+');');
end;
constructor TPlotEditModel.Create(const Source:string; Line:Integer);
var I,J,P,Depth,CaretDepth,BlockStart,ParameterStart,ParameterEnd,ParameterFigure,MetadataEnd:Integer; PendingParams:TStringList; S,W,B:string; InMath,Hidden,Hold,GridState:Boolean; G:TEditorGraph; A:TStringList;
 procedure Finish(Last:Integer);
 begin if G<>nil then begin G.EndLine:=Last; G.BlockEnd:=Last end; G:=nil end;
begin
 inherited Create; Lines:=TStringList.Create; Lines.Text:=Source; Graphs:=TObjectList.Create(True); Definitions:=TStringList.Create; Selected:=-1;
 CaretLine:=EnsureRange(Line,0,Max(0,Lines.Count-1)); InsertLine:=CaretLine; Inside:=False; InMath:=False; G:=nil; Depth:=0; CaretDepth:=0; Hold:=False; GridState:=False; MetadataEnd:=-1; BlockStart:=-1; ParameterStart:=-1; ParameterEnd:=-1; ParameterFigure:=-1; PendingParams:=TStringList.Create;
 if (Lines.Count>0) and (Trim(StringReplace(Lines[0],#$EF#$BB#$BF,'',[]))='---') then for I:=1 to Lines.Count-1 do if Trim(Lines[I])='---' then begin MetadataEnd:=I; Break end;
 for I:=0 to Lines.Count-1 do begin
 S:=Strip(Lines[I]);
 if IsCalculationBlockStart(S,Hidden) then begin Finish(I); InMath:=True; Depth:=0; Hold:=False; GridState:=False; BlockStart:=I; Continue end;
 if S='<<' then begin
 if InMath and (CaretLine>I-1) and (CaretLine<=I) then begin Inside:=True; InsertLine:=I end;
 Finish(I); InMath:=False; Continue end;
 if not InMath then Continue;
 if I=CaretLine then begin Inside:=True; InsertLine:=I; CaretDepth:=Depth end;
 if (StartsStr('% @plot-parameter:',S) or StartsStr('% @plot-function:',S)) then begin
 Finish(I); if ParameterStart<0 then ParameterStart:=I; PendingParams.Add(Lines[I]); ParameterEnd:=I+1; Continue end;
 if (ParameterStart>=0) and (I=ParameterEnd) then begin PendingParams.Add(Lines[I]); Continue end;
 if (S='') or StartsStr('%',S) then Continue; W:=PlotHead(S);
 if AnsiMatchStr(W,['if','for','while','function']) or StartsStr('function ',S) or StartsStr('if ',S) or StartsStr('for ',S) or StartsStr('while ',S) then begin Inc(Depth); Continue end;
 if AnsiMatchStr(W,['end','endif','endfor','endwhile','endfunction']) then begin Dec(Depth); if (I>CaretLine) and (CaretDepth>0) and (Depth=0) then begin InsertLine:=I+1; CaretDepth:=0 end; Finish(I); Continue end;
 if W='figure' then begin if ParameterStart>=0 then ParameterFigure:=I; Finish(I); Hold:=False; GridState:=False; Continue end;
 if IsPlotDataCommand(W) then begin
 if (G<>nil) and (W<>'line') and not Hold then Finish(I);
 if G=nil then begin G:=TEditorGraph.Create; G.StartLine:=I; G.Grid:=GridState; G.ColorBar:=AnsiMatchStr(W,['imagesc','contour']); G.Equal:=W='polar'; Graphs.Add(G);
 if ParameterStart>=0 then begin G.StartLine:=ParameterStart; G.ParameterData.Assign(PendingParams); for J:=ParameterStart to ParameterEnd do G.Owned.Add(IntToStr(J)); if ParameterFigure>=0 then begin G.Owned.Add(IntToStr(ParameterFigure)); for J:=ParameterFigure+1 to I-1 do if PlotHead(Lines[J])='hold' then G.Owned.Add(IntToStr(J)) end; PendingParams.Clear; ParameterStart:=-1; ParameterFigure:=-1 end; end;
 // Own the adjacent graph prologue as well as its commands, so Apply replaces
 // figure/hold rather than growing a new pair on every save.
 if (Depth=0) and (ParameterStart<0) and (G.Series.Count=0) and (G.StartLine=I) then begin
 J:=I-1;
 while (J>BlockStart) and AnsiMatchStr(PlotHead(Lines[J]),['figure','hold']) do Dec(J);
 G.StartLine:=J+1;
 for P:=J+1 to I-1 do G.Owned.Add(IntToStr(P));
 end;
 if Depth>0 then begin G.Locked:=True; G.Diagnostic:='This plot is generated inside a programming block. Edit its commands in the worksheet, or create a new plot after the block.' end;
 if G.Interleaved then begin G.Locked:=True; G.Diagnostic:='This graph has calculations interleaved with its series. Edit the source commands, or create a separate plot.' end;
 try G.Series.Add(TEditorSeries.Create(S,I)) except on E:Exception do begin G.Locked:=True; G.Diagnostic:=Format('Line %d: %s',[I+1,E.Message]) end end;
 end;
 if W='grid' then GridState:=Pos('on',S)>0;
 if (G=nil) and (W='hold') then Hold:=Pos('on',S)>0;
 if G=nil then Continue;
 if not IsPlotCommand(W) then G.Interleaved:=True;
 if IsPlotCommand(W) then G.Owned.Add(IntToStr(I));
 if W='hold' then begin Hold:=Pos('on',S)>0; Continue end;
 P:=Pos('(',S); B:=''; if P>0 then B:=Copy(S,P+1,Length(S)-P-1);
 try
 if W='title' then G.TitleText:=StringArgument(B) else if W='xlabel' then G.XLabel:=StringArgument(B) else if W='ylabel' then G.YLabel:=StringArgument(B)
 else if W='grid' then G.Grid:=Pos('on',S)>0 else if W='colorbar' then G.ColorBar:=Pos('off',S)=0
 else if W='xunit' then G.XUnit:=StringArgument(B) else if W='yunit' then G.YUnit:=StringArgument(B)
 else if W='xscale' then G.XScaleMode:=StringArgument(B) else if W='yscale' then G.YScaleMode:=StringArgument(B)
 else if W='xlim' then G.XLimits:=B else if W='ylim' then G.YLimits:=B else if W='plotsize' then G.Size:=B
 else if W='axis' then G.Equal:=Pos('equal',B)>0
 else if W='legend' then begin
 A:=SplitArguments(B); try G.Legend:=(A.Count<>1) or (StringArgument(A[0])<>'off'); J:=0; P:=0;
 while G.Legend and (P<A.Count) do begin B:=StringArgument(A[P]); Inc(P); if B='location' then begin if P<A.Count then G.LegendPosition:=StringArgument(A[P]); Inc(P) end
 else if J<G.Series.Count then begin TEditorSeries(G.Series[J]).Options.Values['displayname']:=PlotQuote(B); Inc(J) end end;
 finally A.Free end;
 end;
 except on E:Exception do begin G.Locked:=True; G.Diagnostic:=E.Message end end;
 end;
 Finish(Lines.Count); PendingParams.Free;
 if Inside then for I:=0 to Graphs.Count-1 do begin G:=TEditorGraph(Graphs[I]); if (CaretLine>=G.StartLine) and (CaretLine<G.EndLine) then begin Selected:=I; Break end end;
 if not Inside then begin
 if (MetadataEnd>=0) and (CaretLine<=MetadataEnd) then begin InsertLine:=MetadataEnd+1; Exit end;
 InsertLine:=CaretLine; if (InsertLine<Lines.Count) and (Trim(Lines[InsertLine])<>'') then begin
 Inc(InsertLine); while (InsertLine<Lines.Count) and (Trim(Lines[InsertLine])<>'') and not IsCalculationBlockStart(Lines[InsertLine],Hidden) and not StartsStr('#',Trim(Lines[InsertLine])) do Inc(InsertLine);
 end;
 end;
end;
destructor TPlotEditModel.Destroy;
begin Definitions.Free; Graphs.Free; Lines.Free; inherited end;
function TPlotEditModel.NewGraph:TEditorGraph;
begin Result:=TEditorGraph.Create; Result.StartLine:=-1; Result.EndLine:=InsertLine; Result.Series.Add(TEditorSeries.Create); Graphs.Add(Result); Selected:=Graphs.Count-1 end;
procedure TPlotEditModel.ReplaceLines(First,Last:Integer; Replacement:TStrings);
var Delta,I,J,N:Integer; G:TEditorGraph; S:TEditorSeries;
begin
 if (First<0) or (Last<First) or (Last>=Lines.Count) then raise Exception.Create('Invalid definition range');
 Delta:=Replacement.Count-(Last-First+1);
 for I:=Last downto First do Lines.Delete(I); for I:=Replacement.Count-1 downto 0 do Lines.Insert(First,Replacement[I]);
 if InsertLine>Last then Inc(InsertLine,Delta); if CaretLine>Last then Inc(CaretLine,Delta);
 for I:=0 to Graphs.Count-1 do begin
 G:=TEditorGraph(Graphs[I]); if G.StartLine>Last then Inc(G.StartLine,Delta); if G.EndLine>Last then Inc(G.EndLine,Delta); if G.BlockEnd>Last then Inc(G.BlockEnd,Delta);
 for J:=G.Owned.Count-1 downto 0 do begin N:=StrToInt(G.Owned[J]); if (N>=First) and (N<=Last) then G.Owned.Delete(J) else if N>Last then G.Owned[J]:=IntToStr(N+Delta) end;
 for J:=0 to G.Series.Count-1 do begin S:=TEditorSeries(G.Series[J]); if S.Line>Last then Inc(S.Line,Delta) end;
 end;
end;
function TPlotEditModel.FindDefinition(const Name:string; Index:Integer):Integer;
var I,N,Depth:Integer; S,W:string; InMath,Hidden:Boolean;
begin
 Result:=-1; InMath:=False; Depth:=0; N:=InsertLine; if (Index>=0) and (TEditorGraph(Graphs[Index]).StartLine>=0) then N:=TEditorGraph(Graphs[Index]).StartLine;
 for I:=0 to Min(N,Lines.Count)-1 do begin
 S:=Trim(Lines[I]); if IsCalculationBlockStart(S,Hidden) then begin InMath:=True; Continue end; if S='<<' then begin InMath:=False; Continue end;
 if not InMath or (S='') or StartsStr('%',S) then Continue; W:=PlotHead(S);
 if AnsiMatchStr(W,['if','for','while','function']) then begin Inc(Depth); Continue end;
 if AnsiMatchStr(W,['end','endif','endfor','endwhile','endfunction']) then begin Dec(Depth); Continue end;
 if (Depth=0) and (Pos('=',S)>0) and (Trim(Copy(S,1,Pos('=',S)-1))=Name) then Result:=I;
 end;
end;
function TPlotEditModel.Prefix(Index:Integer):string;
var I,N:Integer; G:TEditorGraph;
begin
 N:=InsertLine; if (Index>=0) and (Index<Graphs.Count) then begin G:=TEditorGraph(Graphs[Index]); if G.StartLine>=0 then N:=G.StartLine end;
 Result:=''; for I:=0 to Min(N,Lines.Count)-1 do Result+=Lines[I]+LineEnding;
end;
function TPlotEditModel.Updated(Index:Integer):string;
var G:TEditorGraph; O,C:TStringList; I,J,N:Integer; S:string; IsNew:Boolean;
 procedure AddDefinitions;
 var K:Integer;
 begin for K:=0 to Definitions.Count-1 do O.Add(Definitions[K]); O.AddStrings(G.ParameterData) end;
 procedure AddSeries(NewOnly:Boolean);
 var K:Integer;
 begin
 if NewOnly and (G.Series.Count=0) then Exit;
 for K:=0 to G.Series.Count-1 do if not NewOnly or (TEditorSeries(G.Series[K]).Line<0) then O.Add(TEditorSeries(G.Series[K]).Source);
 end;
begin
 G:=TEditorGraph(Graphs[Index]); if G.Locked then raise Exception.Create(G.Diagnostic);
 O:=TStringList.Create; C:=G.Controls;
 try
 IsNew:=G.StartLine<0; N:=InsertLine; if not IsNew then N:=G.StartLine;
 for I:=0 to Lines.Count do begin
 if IsNew and (I=N) then begin
 if not Inside then O.Add('>>'); AddDefinitions; O.Add('figure;'); O.Add('hold on;'); AddSeries(False); O.AddStrings(C); O.Add('hold off;'); if not Inside then O.Add('<<');
 end;
 if not IsNew and (I=G.StartLine) then begin AddDefinitions; O.Add('figure;'); O.Add('hold on;') end;
 if not IsNew and (I=G.EndLine) then begin AddSeries(True); O.AddStrings(C); O.Add('hold off;') end;
 if I=Lines.Count then Break;
 S:=Lines[I];
 if not IsNew and (G.Owned.IndexOf(IntToStr(I))>=0) then begin
 for J:=0 to G.Series.Count-1 do if TEditorSeries(G.Series[J]).Line=I then begin S:=TEditorSeries(G.Series[J]).Source; O.Add(S); Break end;
 Continue;
 end;
 O.Add(S);
 end;
 Result:=O.Text;
 finally C.Free; O.Free end;
end;
end.
