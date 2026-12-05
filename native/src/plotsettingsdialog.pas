unit PlotSettingsDialog;
{$mode objfpc}{$H+}
interface
uses Classes, SysUtils, Forms, Controls, StdCtrls, Graphics, PlotSyntax;
type
 TPlotSettingsDialog=class(TForm)
 private
  Model:TPlotSource; CurrentGraph,CurrentSeries:Integer; FLoadingPlot:Boolean; ErrorLabel:TLabel;
  function Capture:Boolean;
  procedure LoadGraph(Index:Integer);
  procedure LoadSeries(Index:Integer);
  procedure GraphChanged(Sender:TObject);
  procedure SeriesChanged(Sender:TObject);
  procedure ApplyClick(Sender:TObject);
 public
  GraphCombo,SeriesCombo,ColorCombo,StyleCombo:TComboBox;
  TitleEdit,XLabelEdit,YLabelEdit,WidthEdit,DataEdit:TEdit; GridCheck:TCheckBox;
  constructor Create(AOwner:TComponent); override;
  procedure LoadSource(Source:TPlotSource; CaretLine:Integer);
  function UpdatedSource:string;
 end;
implementation
uses CalcPlot;
constructor TPlotSettingsDialog.Create(AOwner:TComponent);
var LabelControl:TLabel; ApplyButton,CancelButton:TButton; I:Integer;
 function EditField(const Text:string; Y:Integer):TEdit;
 begin
 LabelControl:=TLabel.Create(Self); LabelControl.Parent:=Self; LabelControl.SetBounds(20,Y,150,24); LabelControl.Caption:=Text;
 Result:=TEdit.Create(Self); Result.Parent:=Self; Result.SetBounds(178,Y-3,440,29);
 end;
begin
 inherited CreateNew(AOwner); Caption:='Plot Settings'; Position:=poOwnerFormCenter; BorderStyle:=bsDialog; ClientWidth:=640; ClientHeight:=510; Font.Name:='DejaVu Sans'; Font.Size:=10;
 LabelControl:=TLabel.Create(Self); LabelControl.Parent:=Self; LabelControl.SetBounds(20,20,150,24); LabelControl.Caption:='Graph';
 GraphCombo:=TComboBox.Create(Self); GraphCombo.Parent:=Self; GraphCombo.SetBounds(178,16,440,29); GraphCombo.Style:=csDropDownList; GraphCombo.OnChange:=@GraphChanged;
 TitleEdit:=EditField('Title',61); XLabelEdit:=EditField('X-axis label',101); YLabelEdit:=EditField('Y-axis label',141);
 GridCheck:=TCheckBox.Create(Self); GridCheck.Parent:=Self; GridCheck.SetBounds(178,176,440,25); GridCheck.Caption:='Show grid';
 LabelControl:=TLabel.Create(Self); LabelControl.Parent:=Self; LabelControl.SetBounds(20,222,150,24); LabelControl.Caption:='Series';
 SeriesCombo:=TComboBox.Create(Self); SeriesCombo.Parent:=Self; SeriesCombo.SetBounds(178,218,440,29); SeriesCombo.Style:=csDropDownList; SeriesCombo.OnChange:=@SeriesChanged;
 DataEdit:=EditField('Data (source)',263); DataEdit.ReadOnly:=True;
 LabelControl:=TLabel.Create(Self); LabelControl.Parent:=Self; LabelControl.SetBounds(20,303,150,24); LabelControl.Caption:='Color';
 ColorCombo:=TComboBox.Create(Self); ColorCombo.Parent:=Self; ColorCombo.SetBounds(178,299,150,29); ColorCombo.Style:=csDropDownList;
 for I:=Low(PlotColorNames) to High(PlotColorNames) do ColorCombo.Items.Add(PlotColorNames[I]);
 LabelControl:=TLabel.Create(Self); LabelControl.Parent:=Self; LabelControl.SetBounds(350,303,80,24); LabelControl.Caption:='Line style';
 StyleCombo:=TComboBox.Create(Self); StyleCombo.Parent:=Self; StyleCombo.SetBounds(450,299,168,29); StyleCombo.Style:=csDropDownList;
 for I:=Low(PlotStyleNames) to High(PlotStyleNames) do StyleCombo.Items.Add(PlotStyleNames[I]);
 WidthEdit:=EditField('Line width',343);
 LabelControl:=TLabel.Create(Self); LabelControl.Parent:=Self; LabelControl.AutoSize:=False; LabelControl.WordWrap:=True; LabelControl.SetBounds(20,380,598,43);
 LabelControl.Caption:='Apply updates the worksheet commands. Line width: greater than 0 and at most 20, or an existing worksheet expression. Add data, hold and line commands in the source editor.';
 ErrorLabel:=TLabel.Create(Self); ErrorLabel.Parent:=Self; ErrorLabel.AutoSize:=False; ErrorLabel.WordWrap:=True; ErrorLabel.Font.Color:=clMaroon; ErrorLabel.SetBounds(20,426,598,35);
 ApplyButton:=TButton.Create(Self); ApplyButton.Parent:=Self; ApplyButton.SetBounds(370,466,112,32); ApplyButton.Caption:='Apply'; ApplyButton.Default:=True; ApplyButton.OnClick:=@ApplyClick;
 CancelButton:=TButton.Create(Self); CancelButton.Parent:=Self; CancelButton.SetBounds(500,466,118,32); CancelButton.Caption:='Cancel'; CancelButton.Cancel:=True; CancelButton.ModalResult:=mrCancel;
 CurrentGraph:=-1; CurrentSeries:=-1;
end;
function TPlotSettingsDialog.Capture:Boolean;
var G:TPlotSettings; Item:TPlotSeriesSettings;
begin
 Result:=False; if FLoadingPlot or (CurrentGraph<0) then Exit(True);
 try
 ValidatePlotWidth(WidthEdit.Text);
 if (ColorCombo.ItemIndex<0) or (StyleCombo.ItemIndex<0) then raise Exception.Create('Choose a color and line style.');
 G:=TPlotSettings(Model.Graphs[CurrentGraph]); Item:=TPlotSeriesSettings(G.Series[CurrentSeries]);
 G.Changed:=G.Changed or (G.TitleText<>TitleEdit.Text) or (G.XLabel<>XLabelEdit.Text) or (G.YLabel<>YLabelEdit.Text) or (G.Grid<>GridCheck.Checked) or (Item.Color<>ColorCombo.Text) or (Item.Style<>StyleCombo.Text) or (Item.Width<>Trim(WidthEdit.Text));
 G.TitleText:=TitleEdit.Text; G.XLabel:=XLabelEdit.Text; G.YLabel:=YLabelEdit.Text; G.Grid:=GridCheck.Checked;
 Item.Color:=ColorCombo.Text; Item.Style:=StyleCombo.Text; Item.Width:=Trim(WidthEdit.Text);
 ErrorLabel.Caption:=''; Result:=True;
 except on E:Exception do begin ErrorLabel.Caption:=E.Message; ActiveControl:=WidthEdit end end;
end;
procedure TPlotSettingsDialog.LoadSource(Source:TPlotSource; CaretLine:Integer);
var I:Integer; G:TPlotSettings;
begin
 Model:=Source; FLoadingPlot:=True;
 try
 GraphCombo.Items.Clear;
 for I:=0 to Model.Graphs.Count-1 do begin G:=TPlotSettings(Model.Graphs[I]); GraphCombo.Items.Add('Graph '+IntToStr(I+1)+' · line '+IntToStr(G.StartLine+1)) end;
 finally FLoadingPlot:=False end;
 LoadGraph(Model.ClosestGraph(CaretLine));
end;
procedure TPlotSettingsDialog.LoadGraph(Index:Integer);
var G:TPlotSettings; I:Integer; Item:TPlotSeriesSettings;
begin
 FLoadingPlot:=True;
 try
 CurrentGraph:=Index; GraphCombo.ItemIndex:=Index; G:=TPlotSettings(Model.Graphs[Index]); TitleEdit.Text:=G.TitleText; XLabelEdit.Text:=G.XLabel; YLabelEdit.Text:=G.YLabel; GridCheck.Checked:=G.Grid;
 SeriesCombo.Items.Clear;
 for I:=0 to G.Series.Count-1 do begin Item:=TPlotSeriesSettings(G.Series[I]); SeriesCombo.Items.Add(IntToStr(I+1)+' · '+Item.Command+' · line '+IntToStr(Item.LineIndex+1)) end;
 finally FLoadingPlot:=False end;
 LoadSeries(0);
end;
procedure TPlotSettingsDialog.LoadSeries(Index:Integer);
var Item:TPlotSeriesSettings;
begin
 FLoadingPlot:=True;
 try
 CurrentSeries:=Index; SeriesCombo.ItemIndex:=Index; Item:=TPlotSeriesSettings(TPlotSettings(Model.Graphs[CurrentGraph]).Series[Index]);
 DataEdit.Text:=Item.DataArguments; DataEdit.Hint:=Item.DataArguments; DataEdit.ShowHint:=True;
 ColorCombo.ItemIndex:=ColorCombo.Items.IndexOf(Item.Color); StyleCombo.ItemIndex:=StyleCombo.Items.IndexOf(Item.Style); WidthEdit.Text:=Item.Width;
 finally FLoadingPlot:=False end;
end;
procedure TPlotSettingsDialog.GraphChanged(Sender:TObject);
begin
 if FLoadingPlot then Exit;
 if Capture then LoadGraph(GraphCombo.ItemIndex) else begin FLoadingPlot:=True; try GraphCombo.ItemIndex:=CurrentGraph finally FLoadingPlot:=False end end;
end;
procedure TPlotSettingsDialog.SeriesChanged(Sender:TObject);
begin
 if FLoadingPlot then Exit;
 if Capture then LoadSeries(SeriesCombo.ItemIndex) else begin FLoadingPlot:=True; try SeriesCombo.ItemIndex:=CurrentSeries finally FLoadingPlot:=False end end;
end;
procedure TPlotSettingsDialog.ApplyClick(Sender:TObject);
begin if Capture then ModalResult:=mrOK end;
function TPlotSettingsDialog.UpdatedSource:string;
begin Result:=Model.UpdatedText(CurrentGraph) end;
end.
