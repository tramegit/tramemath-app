unit PlotSyntax;
{$mode objfpc}{$H+}
interface
uses Classes, SysUtils, CalcPlot;
type
 TPlotSeriesSettings=class
  LineIndex:Integer; Command,DataArguments,OtherOptions,Color,Style,Width:string;
  constructor Create(const Source:string; ALine:Integer);
  function SourceLine:string;
 end;
 TPlotSettings=class
  StartLine,EndLine:Integer; TitleText,XLabel,YLabel:string; Grid,OriginalGrid,Changed:Boolean;
  Series:TList; Decorations:array of Integer;
  constructor Create; destructor Destroy; override;
 end;
 TPlotSource=class
 private
  Source:TStringList;
 public
  Graphs:TList;
  constructor Create(Lines:TStrings); destructor Destroy; override;
  function ClosestGraph(LineIndex:Integer):Integer;
  function UpdatedText(GraphIndex:Integer):string;
 end;
function PlotCommandName(const Source:string):string;
function PlotString(const Value:string):string;
function FullPlotColor(const Value:string):string;
procedure ValidatePlotWidth(const Value:string);
implementation
uses StrUtils, Math, CalcMath, CalcSyntax;
function Clean(const S:string):string;
begin Result:=Trim(S); if EndsStr(';',Result) then Result:=Trim(Copy(Result,1,Length(Result)-1)) end;
function PlotString(const Value:string):string;
begin Result:='"'+StringReplace(Value,'"','""',[rfReplaceAll])+'"' end;
function PlotCommandName(const Source:string):string;
var S:string; P:Integer;
begin
 S:=Clean(Source); P:=Pos('(',S); if P=0 then P:=Pos(' ',S); if P=0 then Exit(S); Result:=Trim(Copy(S,1,P-1));
end;
function FullPlotColor(const Value:string):string;
begin
 case LowerCase(Value) of
 'b','blue':Result:='blue'; 'r','red':Result:='red'; 'g','green':Result:='green'; 'k','black':Result:='black';
 'm','magenta':Result:='magenta'; 'c','cyan':Result:='cyan'; 'y','yellow':Result:='yellow';
 else raise Exception.Create('Unsupported plot color: '+Value) end;
end;
procedure ValidatePlotWidth(const Value:string);
var V:Double; F:TFormatSettings;
begin
 if Trim(Value)='' then raise Exception.Create('Enter a line width.');
 F:=DefaultFormatSettings; F.DecimalSeparator:='.';
 if TryStrToFloat(Trim(Value),V,F) then begin
 if IsNan(V) or IsInfinite(V) or (V<=0) or (V>20) then raise Exception.Create('Line width must be greater than 0 and at most 20.');
 end else begin
 { Existing worksheet expressions are retained; dimensions and values are
   evaluated in the document context by the normal renderer. }
 MathExpression(Value);
 end;
end;
constructor TPlotSeriesSettings.Create(const Source:string; ALine:Integer);
var A:TStringList; S,Key,Value:string; P,I,DataCount:Integer;
begin
 LineIndex:=ALine; Command:=PlotCommandName(Source); Color:='blue'; Style:='-'; Width:='1.5'; S:=Clean(Source); P:=Pos('(',S);
 if (P=0) or not EndsStr(')',S) then raise Exception.Create('Use a parenthesized plot or line command.');
 A:=SplitArguments(Copy(S,P+1,Length(S)-P-1));
 try
 I:=0;
 if (Command='plot') or (Command='fill') then begin
 if A.Count=0 then raise Exception.Create('Plot data is missing.');
 DataCount:=1; if (A.Count>1) and (A[1]<>'') and not (A[1][1] in ['"',chr(39)]) then DataCount:=2;
 if (Command='fill') and ((DataCount<>2) or (A.Count<3)) then raise Exception.Create('Use fill(x, y, "blue").');
 DataArguments:=A[0]; if DataCount=2 then DataArguments+=', '+A[1]; I:=DataCount;
 if Command='fill' then begin Color:=FullPlotColor(StringArgument(A[I])); Inc(I); Style:='none' end
 else if (A.Count-I) mod 2=1 then begin
 Value:=StringArgument(A[I]); Inc(I); if Value='' then raise Exception.Create('Empty line style.');
 if Value[1] in ['b','r','g','k','m','c','y'] then begin Color:=FullPlotColor(Value[1]); Delete(Value,1,1) end;
 P:=Pos('o',Value); if P>0 then begin Delete(Value,P,1); OtherOptions:='"marker", "o"'; if Value='' then Style:='none' end;
 if Value<>'' then Style:=Value;
 end;
 end;
 if (A.Count-I) mod 2<>0 then raise Exception.Create('Plot options require name/value pairs.');
 while I<A.Count do begin
 Key:=LowerCase(StringArgument(A[I])); Value:=A[I+1];
 case Key of
 'color':Color:=FullPlotColor(StringArgument(Value)); 'linestyle':Style:=StringArgument(Value); 'linewidth':Width:=Value;
 'marker','xdata','ydata','facealpha','edgecolor':begin
 if ((Key='facealpha') or (Key='edgecolor')) and (Command<>'fill') then raise Exception.Create(Key+' is an option for fill.');
 if Key='edgecolor' then begin
 S:=StringArgument(Value); if LowerCase(S)='none' then Style:='none' else begin FullPlotColor(S); Style:='-' end;
 end;
 if OtherOptions<>'' then OtherOptions+=', '; OtherOptions+=A[I]+', '+Value;
 if (Command='line') and ((Key='xdata') or (Key='ydata')) then begin if DataArguments<>'' then DataArguments+='; '; DataArguments+=Key+' = '+Value end;
 end;
 else raise Exception.Create('Unsupported plot option: '+Key) end;
 Inc(I,2);
 end;
 if not AnsiMatchStr(Style,['-','--',':','-.','none']) then raise Exception.Create('Unsupported line style: '+Style);
 ValidatePlotWidth(Width);
 finally A.Free end;
end;
function TPlotSeriesSettings.SourceLine:string;
var Head:string;
begin
 if (Command='plot') or (Command='fill') then begin
 { DataArguments also serves as a readable summary for line() only. }
 Head:=DataArguments;
 end else Head:='';
 if Command='fill' then Head+=', '+PlotString(Color);
 if OtherOptions<>'' then begin if Head<>'' then Head+=', '; Head+=OtherOptions end;
 if Head<>'' then Head+=', ';
 if Command='fill' then Result:=Command+'('+Head+'"linestyle", '+PlotString(Style)+', "linewidth", '+Width+');'
 else Result:=Command+'('+Head+'"color", '+PlotString(Color)+', "linestyle", '+PlotString(Style)+', "linewidth", '+Width+');';
end;
constructor TPlotSettings.Create;
begin Series:=TList.Create end;
destructor TPlotSettings.Destroy;
var I:Integer;
begin for I:=0 to Series.Count-1 do TObject(Series[I]).Free; Series.Free; inherited end;
function ControlBoundary(const S:string):Boolean;
var W:string; I:Integer;
begin
 I:=1; while (I<=Length(S)) and (S[I] in ['a'..'z','A'..'Z','_']) do Inc(I); W:=Copy(S,1,I-1);
 Result:=AnsiMatchStr(W,['if','else','elseif','for','while','function','end','endif','endfor','endwhile','endfunction','break','continue','return']);
end;
constructor TPlotSource.Create(Lines:TStrings);
var I,P,J:Integer; S,W,TextValue,TitleState,XState,YState:string; InBlock,GridState,HoldState,HiddenBlock:Boolean; Current:TPlotSettings; Item:TPlotSeriesSettings; A:TStringList;
 procedure Finish(Index:Integer);
 begin if Current<>nil then begin Current.EndLine:=Index; Current.OriginalGrid:=Current.Grid end; Current:=nil end;
begin
 Source:=TStringList.Create; Source.Assign(Lines); Graphs:=TList.Create; Current:=nil; InBlock:=False; GridState:=False; HoldState:=False;
 for I:=0 to Source.Count-1 do begin
 S:=Clean(Source[I]);
 if IsCalculationBlockStart(S,HiddenBlock) then begin Finish(I); InBlock:=True; GridState:=False; HoldState:=False; TitleState:=''; XState:=''; YState:=''; Continue end;
 if S='<<' then begin Finish(I); InBlock:=False; Continue end;
 if not InBlock or (S='') or StartsStr('%',S) then Continue;
 if ControlBoundary(S) then begin Finish(I); Continue end;
 W:=PlotCommandName(S);
 if W='figure' then begin Finish(I); HoldState:=False; GridState:=False; TitleState:=''; XState:=''; YState:=''; Continue end;
 if (W='plot') or (W='line') or (W='fill') then begin
 if ((W='plot') or (W='fill')) and not HoldState then begin Finish(I); TitleState:=''; XState:=''; YState:='' end;
 if Current=nil then begin
 Current:=TPlotSettings.Create; Current.StartLine:=I; Current.EndLine:=Source.Count; Current.Grid:=GridState;
 Current.TitleText:=TitleState; Current.XLabel:=XState; Current.YLabel:=YState; Graphs.Add(Current);
 end;
 try Item:=TPlotSeriesSettings.Create(S,I) except on E:Exception do raise Exception.CreateFmt('Plot at line %d: %s',[I+1,E.Message]) end;
 Current.Series.Add(Item);
 end else if (W='grid') or (W='hold') then begin
 P:=Pos(' ',S); TextValue:=Trim(Copy(S,P+1,MaxInt));
 if not AnsiMatchStr(TextValue,['on','off']) then raise Exception.Create(W+' requires on or off.');
 if W='hold' then HoldState:=TextValue='on' else begin
 GridState:=TextValue='on'; if Current<>nil then begin Current.Grid:=GridState; J:=Length(Current.Decorations); SetLength(Current.Decorations,J+1); Current.Decorations[J]:=I end;
 end;
 end else if AnsiMatchStr(W,['title','xlabel','ylabel']) then begin
 P:=Pos('(',S); if (P=0) or not EndsStr(')',S) then raise Exception.Create('Missing label command parenthesis.');
 A:=SplitArguments(Copy(S,P+1,Length(S)-P-1));
 try if A.Count<>1 then raise Exception.Create('A plot label requires one quoted string.'); TextValue:=StringArgument(A[0]) finally A.Free end;
 case W of 'title':TitleState:=TextValue; 'xlabel':XState:=TextValue; 'ylabel':YState:=TextValue end;
 if Current<>nil then begin
 case W of 'title':Current.TitleText:=TextValue; 'xlabel':Current.XLabel:=TextValue; 'ylabel':Current.YLabel:=TextValue end;
 J:=Length(Current.Decorations); SetLength(Current.Decorations,J+1); Current.Decorations[J]:=I;
 end;
 end;
 end;
 Finish(Source.Count);
end;
destructor TPlotSource.Destroy;
var I:Integer;
begin if Graphs<>nil then begin for I:=0 to Graphs.Count-1 do TObject(Graphs[I]).Free; Graphs.Free end; Source.Free; inherited end;
function TPlotSource.ClosestGraph(LineIndex:Integer):Integer;
var I,Distance,Best:Integer; G:TPlotSettings;
begin
 Result:=-1; Best:=MaxInt;
 for I:=0 to Graphs.Count-1 do begin
 G:=TPlotSettings(Graphs[I]); if (LineIndex>=G.StartLine) and (LineIndex<G.EndLine) then Exit(I);
 Distance:=Abs(LineIndex-G.StartLine); if Distance<Best then begin Best:=Distance; Result:=I end;
 end;
end;
function TPlotSource.UpdatedText(GraphIndex:Integer):string;
var G:TPlotSettings; Output:TStringList; I,J,K:Integer; Indent,S:string; Skip,Eligible,GridChanged:Boolean; Item:TPlotSeriesSettings;
 function Prefix(LineNo:Integer):string;
 var T:string; N:Integer;
 begin T:=Source[LineNo]; N:=1; while (N<=Length(T)) and (T[N] in [' ',#9]) do Inc(N); Result:=Copy(T,1,N-1) end;
 procedure GridLine(Value:Boolean; const Spaces:string);
 begin if Value then Output.Add(Spaces+'grid on;') else Output.Add(Spaces+'grid off;') end;
begin
 if (GraphIndex<0) or (GraphIndex>=Graphs.Count) then raise Exception.Create('Choose a graph.');
 Output:=TStringList.Create;
 try
 GridChanged:=False;
 for J:=0 to Graphs.Count-1 do begin G:=TPlotSettings(Graphs[J]); if ((J=GraphIndex) or G.Changed) and (G.Grid<>G.OriginalGrid) then GridChanged:=True end;
 for I:=0 to Source.Count do begin
 for J:=0 to Graphs.Count-1 do begin
 G:=TPlotSettings(Graphs[J]); if not ((J=GraphIndex) or G.Changed) then Continue;
 if I=G.EndLine then begin
 Indent:=Prefix(G.StartLine); GridLine(G.Grid,Indent);
 Output.Add(Indent+'title('+PlotString(G.TitleText)+');'); Output.Add(Indent+'xlabel('+PlotString(G.XLabel)+');'); Output.Add(Indent+'ylabel('+PlotString(G.YLabel)+');');
 end;
 end;
 if I=Source.Count then Break;
 S:=Source[I]; Skip:=False;
 for J:=0 to Graphs.Count-1 do begin
 G:=TPlotSettings(Graphs[J]); Eligible:=(J=GraphIndex) or G.Changed; if not Eligible then Continue;
 for K:=0 to High(G.Decorations) do if G.Decorations[K]=I then begin Skip:=True; Break end;
 if Skip then Break;
 for K:=0 to G.Series.Count-1 do begin Item:=TPlotSeriesSettings(G.Series[K]); if Item.LineIndex=I then begin S:=Prefix(I)+Item.SourceLine; Break end end;
 end;
 if Skip then Continue; Output.Add(S);
 { Grid state persists between figures in the runtime. Anchor untouched figures
   explicitly when a previous figure's grid changes. }
 if GridChanged then for J:=0 to Graphs.Count-1 do begin G:=TPlotSettings(Graphs[J]); if (I=G.StartLine) and (J<>GraphIndex) and not G.Changed then GridLine(G.Grid,Prefix(I)) end;
 end;
 Result:=Output.Text;
 finally Output.Free end;
end;
end.
