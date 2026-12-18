unit PlotEditorDialog;
{$mode objfpc}{$H+}
interface
uses Classes,SysUtils,Forms,Controls,StdCtrls,ExtCtrls,ComCtrls,Grids,Contnrs,Graphics,Buttons,
 PlotEditModel,PlotWorkspace;
type
 TPlotChoice=class(TComboBox)
 private
  Tokens:TStringList;
  function GetValue:string; procedure SetValue(const AValue:string);
 public
  constructor Create(AOwner:TComponent); override; destructor Destroy; override;
  procedure AddChoice(const ACaption,Token:string);
  property Value:string read GetValue write SetValue;
 end;
 TPlotEditorDialog=class(TForm)
 private
  Model:TPlotEditModel; FileName,AppliedText,CacheKey:string; Cache:IPlotContext;
  Job:TPlotEditorJob; Timer:TTimer; FLoadingEditor,PreviewValid,FPanning,GraphDirty,LastApplySucceeded:Boolean; Revision,JobRevision,CurrentSeries:Integer;
  EditorTabs:TPageControl; Catalog:TObjectList; Variables:TListView; Search:TEdit; Values:TStringGrid; Description,ErrorLabel,ZoomLabel:TLabel;
  GraphCombo,TypeCombo,MatrixCombo:TComboBox; SeriesList:TListBox;
  ArgumentsEdit,NameEdit,ColorEdit,WidthEdit,MarkerSizeEdit,FaceEdit,AlphaEdit,CountEdit,SamplesEdit,LayoutEdit,MarkerFaceEdit:TEdit;
  TitleEdit,XLabelEdit,YLabelEdit,XUnitEdit,YUnitEdit,XLimitsEdit,YLimitsEdit,SizeEdit:TEdit;
  StyleChoice,MarkerChoice,LocationChoice:TPlotChoice;
  XScaleCombo,YScaleCombo:TComboBox; GridCheck,LegendCheck,EqualCheck,ColorBarCheck:TCheckBox;
  DataEditButton,InsertDataButton,UseXButton,UseYButton:TButton;
  Commands:TMemo; Scroll:TScrollBox; Image:TImage; ApplyButton,OKButton:TButton;
  ParameterName,ParameterMin,ParameterMax,ParameterStep,ParameterValue,ParameterUnit:TEdit; ParameterSlider:TTrackBar; FitPreview:Boolean; CancelButton:TButton;
  Parameters:TMemo; PreviewZoom:Double; DragX,DragY:Integer;
  procedure ShowError(const Context,Detail:string);
  procedure Changed(Sender:TObject); procedure PreviewTick(Sender:TObject); procedure JobDone(Sender:TObject);
  procedure LoadGraph(Index:Integer); procedure LoadSeries(Index:Integer); function Capture:Boolean;
  procedure GraphChanged(Sender:TObject); procedure SeriesChanged(Sender:TObject); procedure SeriesAction(Sender:TObject);
  procedure NewPlot(Sender:TObject); procedure VariableSelected(Sender:TObject; Item:TListItem; Selected:Boolean);
  procedure UpdateDataActions; procedure UpdateApplicableControls;
  procedure FilterVariables(Sender:TObject); procedure InsertVariable(Sender:TObject); procedure NewData(Sender:TObject); procedure EditData(Sender:TObject);
  procedure ApplyClick(Sender:TObject); procedure OKClick(Sender:TObject);
  procedure FooterResized(Sender:TObject);
  procedure FieldsResized(Sender:TObject); procedure PickColor(Sender:TObject);
  procedure AddColorPicker(Edit:TEdit; const ComponentName:string);
  procedure PreviewResized(Sender:TObject);
  procedure ViewZoom(Sender:TObject); procedure Wheel(Sender:TObject; Shift:TShiftState; WheelDelta:Integer; MousePos:TPoint; var Handled:Boolean);
  procedure PanDown(Sender:TObject; Button:TMouseButton; Shift:TShiftState; X,Y:Integer); procedure PanMove(Sender:TObject; Shift:TShiftState; X,Y:Integer); procedure PanUp(Sender:TObject; Button:TMouseButton; Shift:TShiftState; X,Y:Integer);
  procedure ParameterChanged(Sender:TObject); procedure SetParameter(Sender:TObject);
  function ParameterCode:string;
  function PlotScript:string; function DataScript:string; procedure Rebase(const NewSource:string);
 protected
  function ExecuteColorPicker(var SelectedColor:TColor):Boolean; virtual;
  procedure LoadPreviewImage(const Path:string); virtual;
 public
  OnApply:TNotifyEvent;
  constructor Create(AOwner:TComponent); override; destructor Destroy; override;
  procedure LoadDocument(const Source,SourceFile:string; CaretLine:Integer);
  function UpdatedSource:string;
 end;
implementation
uses Math,StrUtils,Dialogs,CalcCore,CalcPlot,PlotDataDialog;
constructor TPlotChoice.Create(AOwner:TComponent);
begin inherited; Tokens:=TStringList.Create; Tokens.CaseSensitive:=True; Style:=csDropDownList end;
destructor TPlotChoice.Destroy;
begin Tokens.Free; inherited end;
procedure TPlotChoice.AddChoice(const ACaption,Token:string);
begin Items.Add(ACaption); Tokens.Add(Token) end;
function TPlotChoice.GetValue:string;
begin Result:=''; if (ItemIndex>=0) and (ItemIndex<Tokens.Count) then Result:=Tokens[ItemIndex] end;
procedure TPlotChoice.SetValue(const AValue:string);
var I:Integer;
begin I:=Tokens.IndexOf(AValue); if I<0 then begin AddChoice('Current: '+AValue,AValue); I:=Tokens.Count-1 end; ItemIndex:=I end;
constructor TPlotEditorDialog.Create(AOwner:TComponent);
var Area:TScrollBox; Header:TLabel; LeftPane,Center,Right,Bar,Bottom:TPanel; Tabs,PreviewTabs:TPageControl; Page:TTabSheet; Split:TSplitter; L:TLabel; B:TButton; I:Integer; Names:array[0..5] of string;
 function Field(Parent:TWinControl; const Caption:string; Y:Integer):TEdit;
 begin L:=TLabel.Create(Self); L.Parent:=Parent; L.AutoSize:=False; L.WordWrap:=True; L.SetBounds(12,Y+4,132,26); L.Caption:=Caption; Result:=TEdit.Create(Self); Result.Parent:=Parent; Result.SetBounds(152,Y,240,28); Result.Tag:=731; L.FocusControl:=Result; Parent.OnResize:=@FieldsResized; Result.OnChange:=@Changed end;
 function Choice(Parent:TWinControl; const Caption,ComponentName:string; Y:Integer):TPlotChoice;
 begin
 L:=TLabel.Create(Self); L.Parent:=Parent; L.AutoSize:=False; L.SetBounds(12,Y+4,132,26); L.Caption:=Caption;
 Result:=TPlotChoice.Create(Self); Result.Parent:=Parent; Result.SetBounds(152,Y,240,28); Result.Tag:=731; Result.Name:=ComponentName;
 L.FocusControl:=Result; Parent.OnResize:=@FieldsResized; Result.OnChange:=@Changed;
 end;
 function Button(Parent:TWinControl; const Caption:string; X,Y,W,TagValue:Integer; Action:TNotifyEvent):TButton;
 begin Result:=TButton.Create(Self); Result.Parent:=Parent; Result.Caption:=Caption; Result.SetBounds(X,Y,W,28); Result.Tag:=TagValue; Result.OnClick:=Action end;
 function Tab(Parent:TPageControl; const Caption:string):TTabSheet;
 begin Result:=TTabSheet.Create(Self); Result.PageControl:=Parent; Result.Caption:=Caption end;
 procedure Check(Parent:TWinControl; const Caption:string; Y:Integer; out C:TCheckBox);
 begin C:=TCheckBox.Create(Self); C.Parent:=Parent; C.SetBounds(152,Y,260,24); C.Tag:=731; C.Caption:=Caption; C.OnChange:=@Changed end;
begin
 inherited CreateNew(AOwner); Caption:='Plot Editor'; Name:='PlotEditorDialog'; Position:=poOwnerFormCenter; Width:=1370; Height:=850; Constraints.MinWidth:=1160; Constraints.MinHeight:=760; Font.Name:='DejaVu Sans'; Font.Size:=10;
 Catalog:=TObjectList.Create(True); PreviewZoom:=100; FitPreview:=True;
 Bottom:=TPanel.Create(Self); Bottom.Parent:=Self; Bottom.Align:=alBottom; Bottom.Height:=78; Bottom.Caption:=''; Bottom.BevelOuter:=bvNone;
 ErrorLabel:=TLabel.Create(Self); ErrorLabel.Name:='PlotStatus'; ErrorLabel.Parent:=Bottom; ErrorLabel.SetBounds(12,4,1000,36); ErrorLabel.AutoSize:=False; ErrorLabel.WordWrap:=True; ErrorLabel.Anchors:=[akTop,akLeft,akRight];
 ApplyButton:=Button(Bottom,'Apply',1010,42,100,0,@ApplyClick); ApplyButton.Name:='ApplyPlot'; ApplyButton.Anchors:=[akRight,akBottom];
 OKButton:=Button(Bottom,'OK',1120,42,100,0,@OKClick); OKButton.Anchors:=[akRight,akBottom];
 B:=Button(Bottom,'Cancel',1230,42,100,0,nil); B.Anchors:=[akRight,akBottom]; B.ModalResult:=mrCancel; B.Cancel:=True; CancelButton:=B; Bottom.OnResize:=@FooterResized; FooterResized(Bottom);
 Bar:=TPanel.Create(Self); Bar.Parent:=Self; Bar.Align:=alTop; Bar.Height:=42; Bar.Caption:=''; Bar.BevelOuter:=bvNone;
 L:=TLabel.Create(Self); L.Parent:=Bar; L.Caption:='Graph'; L.SetBounds(12,12,55,20);
 GraphCombo:=TComboBox.Create(Self); GraphCombo.Parent:=Bar; GraphCombo.SetBounds(70,7,480,28); GraphCombo.Style:=csDropDownList; GraphCombo.OnChange:=@GraphChanged; GraphCombo.Name:='PlotGraphSelector';
 Button(Bar,'New Plot',565,7,110,0,@NewPlot);
 LeftPane:=TPanel.Create(Self); LeftPane.Parent:=Self; LeftPane.Align:=alLeft; LeftPane.Width:=300; LeftPane.BorderSpacing.Left:=12; LeftPane.BorderSpacing.Bottom:=8; LeftPane.BevelOuter:=bvNone; LeftPane.Caption:=''; LeftPane.Constraints.MinWidth:=300;
 Search:=TEdit.Create(Self); Search.Parent:=LeftPane; Search.Align:=alTop; Search.TextHint:='Search worksheet data'; Search.BorderSpacing.Around:=8; Search.OnChange:=@FilterVariables;
 Bar:=TPanel.Create(Self); Bar.Parent:=LeftPane; Bar.Align:=alTop; Bar.Height:=104; Bar.Caption:=''; Bar.BevelOuter:=bvNone; Bar.BorderSpacing.Left:=8; Bar.BorderSpacing.Right:=8;
 B:=Button(Bar,'New Data',6,3,122,0,@NewData); B.Name:='CreateWorksheetData'; B.Hint:='Create a vector, matrix, sequence or anonymous function'; B.ShowHint:=True; B:=Button(Bar,'Edit Definition',136,3,132,0,@EditData); DataEditButton:=B; B.Enabled:=False; B.Hint:='Edit the selected data definition; Apply saves it to the worksheet'; B.ShowHint:=True; InsertDataButton:=Button(Bar,'Insert Reference',6,36,262,0,@InsertVariable); UseXButton:=Button(Bar,'Use as X',6,68,122,1,@InsertVariable); UseYButton:=Button(Bar,'Use as Y',136,68,132,2,@InsertVariable); InsertDataButton.Enabled:=False; UseXButton.Enabled:=False; UseYButton.Enabled:=False;
 Header:=TLabel.Create(Self); Header.Parent:=LeftPane; Header.Caption:='Worksheet Data'; Header.Font.Style:=[fsBold]; Header.Align:=alTop; Header.Top:=0; Header.BorderSpacing.Around:=8;
 Description:=TLabel.Create(Self); Description.Parent:=LeftPane; Description.Align:=alBottom; Description.Height:=72; Description.AutoSize:=False; Description.WordWrap:=True; Description.BorderSpacing.Around:=8; Description.Caption:='Select data to inspect its values and description. Use New Data to create a definition.';
 Values:=TStringGrid.Create(Self); Values.Parent:=LeftPane; Values.Align:=alBottom; Values.Height:=190; Values.Options:=Values.Options+[goColSizing,goRowSizing]; Values.DefaultColWidth:=82; Values.BorderSpacing.Around:=8; Values.Hint:='Read-only values. Select Edit Definition to change the data.'; Values.ShowHint:=True;
 Variables:=TListView.Create(Self); Variables.Parent:=LeftPane; Variables.Align:=alClient; Variables.BorderSpacing.Around:=8; Variables.ViewStyle:=vsReport; Variables.ReadOnly:=True; Variables.RowSelect:=True; Variables.OnSelectItem:=@VariableSelected; Variables.OnDblClick:=@InsertVariable;
 Names[0]:='Name'; Names[1]:='Shape'; Names[2]:='Units'; Names[3]:='Description'; for I:=0 to 3 do with Variables.Columns.Add do begin Caption:=Names[I]; Width:=90 end;
 Split:=TSplitter.Create(Self); Split.Parent:=Self; Split.Align:=alLeft; Split.Left:=LeftPane.Width; Split.Width:=5;
 Center:=TPanel.Create(Self); Center.Parent:=Self; Center.Align:=alLeft; Center.Width:=450; Center.BevelOuter:=bvNone; Center.Caption:=''; Center.Constraints.MinWidth:=440; Center.Left:=LeftPane.Width+5;
 Tabs:=TPageControl.Create(Self); EditorTabs:=Tabs; Tabs.Parent:=Center; Tabs.Align:=alClient;
 Page:=Tab(Tabs,'Series'); Area:=TScrollBox.Create(Self); Area.Parent:=Page; Area.Align:=alClient; SeriesList:=TListBox.Create(Self); SeriesList.Parent:=Area; SeriesList.SetBounds(10,8,385,100); SeriesList.Tag:=732; SeriesList.OnClick:=@SeriesChanged;
 Button(Area,'Add',10,114,66,0,@SeriesAction); Button(Area,'Copy',81,114,66,1,@SeriesAction); Button(Area,'Remove',152,114,85,2,@SeriesAction); Button(Area,'Up',242,114,66,3,@SeriesAction); Button(Area,'Down',313,114,78,4,@SeriesAction);
 TypeCombo:=TComboBox.Create(Self); TypeCombo.Parent:=Area; TypeCombo.SetBounds(152,152,240,28); TypeCombo.Tag:=731; TypeCombo.Style:=csDropDownList; TypeCombo.Items.CommaText:='plot,scatter,stem,stairs,bar,barh,area,fill,hist,errorbar,semilogx,semilogy,loglog,fplot,tmparametric,polar,imagesc,contour,line'; TypeCombo.OnChange:=@Changed; TypeCombo.Name:='PlotType';
 L:=TLabel.Create(Self); L.Parent:=Area; L.Caption:='Plot type'; L.SetBounds(10,156,115,20);
 ArgumentsEdit:=Field(Area,'Data / arguments',188); ArgumentsEdit.Hint:='Vectors: x, y | Matrix field: x, y, Z or Z | Function: f, [a b] | Parametric: fx, fy, [a b] | Error: x, y, e'; ArgumentsEdit.ShowHint:=True; ArgumentsEdit.Name:='PlotArguments';
 MatrixCombo:=TComboBox.Create(Self); MatrixCombo.Parent:=Area; MatrixCombo.SetBounds(152,222,240,28); MatrixCombo.Tag:=731; MatrixCombo.Name:='PlotMatrixOrientation'; MatrixCombo.Style:=csDropDownList; MatrixCombo.Items.Add('Automatic matrix orientation'); MatrixCombo.Items.Add('Transpose Y (plot rows)'); MatrixCombo.ItemIndex:=0; MatrixCombo.OnChange:=@Changed;
 NameEdit:=Field(Area,'Legend name',256); ColorEdit:=Field(Area,'Color / #RRGGBB',290); StyleChoice:=Choice(Area,'Line style','PlotLineStyle',324);
 StyleChoice.AddChoice('Solid (-)','-'); StyleChoice.AddChoice('Dashed (--)','--'); StyleChoice.AddChoice('Dotted (:)',':'); StyleChoice.AddChoice('Dash-dot (-.)','-.'); StyleChoice.AddChoice('None','none'); WidthEdit:=Field(Area,'Line width',358);
 MarkerChoice:=Choice(Area,'Marker','PlotMarker',392);
 MarkerChoice.AddChoice('None','none'); MarkerChoice.AddChoice('Circle (o)','o'); MarkerChoice.AddChoice('Square (s)','s'); MarkerChoice.AddChoice('Diamond (d)','d');
 MarkerChoice.AddChoice('Triangle up (^)','^'); MarkerChoice.AddChoice('Triangle down (v)','v'); MarkerChoice.AddChoice('Triangle left (<)','<'); MarkerChoice.AddChoice('Triangle right (>)','>');
 MarkerChoice.AddChoice('Cross (x)','x'); MarkerChoice.AddChoice('Plus (+)','+'); MarkerChoice.AddChoice('Star (*)','*'); MarkerChoice.AddChoice('Point (.)','.'); MarkerSizeEdit:=Field(Area,'Marker size',426); FaceEdit:=Field(Area,'Fill color',460); AlphaEdit:=Field(Area,'Opacity (0–1)',494); CountEdit:=Field(Area,'Bins / levels',528); SamplesEdit:=Field(Area,'Function samples',562);
 LayoutEdit:=Field(Area,'Bars layout',596); LayoutEdit.Hint:='grouped or stacked'; LayoutEdit.ShowHint:=True; MarkerFaceEdit:=Field(Area,'Marker fill color',630);
 AddColorPicker(ColorEdit,'PickLineColor'); AddColorPicker(FaceEdit,'PickFillColor'); AddColorPicker(MarkerFaceEdit,'PickMarkerColor');
 Page:=Tab(Tabs,'Axes');
 TitleEdit:=Field(Page,'Title',12); TitleEdit.Name:='PlotTitle'; XLabelEdit:=Field(Page,'X label',46); YLabelEdit:=Field(Page,'Y label',80); XUnitEdit:=Field(Page,'X unit',114); YUnitEdit:=Field(Page,'Y unit',148); XLimitsEdit:=Field(Page,'X limits [a b]',182); YLimitsEdit:=Field(Page,'Y limits [a b]',216); SizeEdit:=Field(Page,'Size mm (W, H)',250); LocationChoice:=Choice(Page,'Legend position','PlotLegendPosition',284);
 LocationChoice.AddChoice('Top right (northeast)','northeast'); LocationChoice.AddChoice('Top left (northwest)','northwest'); LocationChoice.AddChoice('Bottom right (southeast)','southeast'); LocationChoice.AddChoice('Bottom left (southwest)','southwest');
 XScaleCombo:=TComboBox.Create(Self); XScaleCombo.Parent:=Page; XScaleCombo.SetBounds(152,322,240,28); XScaleCombo.Tag:=731; XScaleCombo.Style:=csDropDownList; XScaleCombo.Items.CommaText:='"X scale from plot type",linear,log'; XScaleCombo.OnChange:=@Changed;
 YScaleCombo:=TComboBox.Create(Self); YScaleCombo.Parent:=Page; YScaleCombo.SetBounds(152,356,240,28); YScaleCombo.Tag:=731; YScaleCombo.Style:=csDropDownList; YScaleCombo.Items.CommaText:='"Y scale from plot type",linear,log'; YScaleCombo.OnChange:=@Changed;
 Check(Page,'Show grid',394,GridCheck); Check(Page,'Show legend',424,LegendCheck); Check(Page,'Equal axis proportions',454,EqualCheck); Check(Page,'Show color scale',484,ColorBarCheck); LegendCheck.Name:='PlotShowLegend'; ColorBarCheck.Name:='PlotShowColorScale'; EqualCheck.Name:='PlotEqualAxes';
 Page:=Tab(Tabs,'Parameters');
 ParameterName:=Field(Page,'Variable name',12); ParameterMin:=Field(Page,'Minimum',46); ParameterMax:=Field(Page,'Maximum',80); ParameterStep:=Field(Page,'Step',114); ParameterValue:=Field(Page,'Value',148); ParameterUnit:=Field(Page,'Unit (optional)',182);
 ParameterName.Name:='PlotParameterName'; ParameterMin.Name:='PlotParameterMin'; ParameterMax.Name:='PlotParameterMax'; ParameterStep.Name:='PlotParameterStep'; ParameterValue.Name:='PlotParameterValue'; ParameterUnit.Name:='PlotParameterUnit'; ParameterName.Text:=''; ParameterUnit.Text:='';
 ParameterMin.Text:='0'; ParameterMax.Text:='10'; ParameterStep.Text:='0.1'; ParameterValue.Text:='1';
 ParameterSlider:=TTrackBar.Create(Self); ParameterSlider.Parent:=Page; ParameterSlider.SetBounds(12,224,380,42); ParameterSlider.Tag:=732; ParameterSlider.Min:=0; ParameterSlider.Max:=100; ParameterSlider.OnChange:=@ParameterChanged;
 B:=Button(Page,'Add / Update Parameter',12,276,380,0,@SetParameter); B.Tag:=732;
 Parameters:=TMemo.Create(Self); Parameters.Parent:=Page; Parameters.SetBounds(12,320,380,200); Parameters.Tag:=732; Parameters.Name:='PlotParameters'; Parameters.Clear; Parameters.OnChange:=@Changed; Parameters.Hint:='Parameter assignments are saved before the plot when applied. One assignment per line.'; Parameters.ShowHint:=True;
 L:=TLabel.Create(Self); L.Parent:=Page; L.SetBounds(12,540,380,60); L.Tag:=732; L.AutoSize:=False; L.WordWrap:=True; L.Caption:='Select a scalar in Worksheet Data to start a slider. Slider values remain temporary until Apply. Parameter assignments below can also be edited directly.';
 Split:=TSplitter.Create(Self); Split.Parent:=Self; Split.Align:=alLeft; Split.Left:=LeftPane.Width+Center.Width+5; Split.Width:=5;
 Right:=TPanel.Create(Self); Right.Parent:=Self; Right.Align:=alClient; Right.Caption:=''; Right.BevelOuter:=bvNone; Right.BorderSpacing.Right:=12; Right.BorderSpacing.Bottom:=8;
 PreviewTabs:=TPageControl.Create(Self); PreviewTabs.Parent:=Right; PreviewTabs.Align:=alClient;
 Page:=Tab(PreviewTabs,'Preview'); Bar:=TPanel.Create(Self); Bar.Parent:=Page; Bar.Align:=alTop; Bar.Height:=40; Bar.Caption:=''; Bar.BevelOuter:=bvNone;
 Button(Bar,'−',8,5,40,-1,@ViewZoom); Button(Bar,'+',54,5,40,1,@ViewZoom); Button(Bar,'Reset View',100,5,110,0,@ViewZoom);
 ZoomLabel:=TLabel.Create(Self); ZoomLabel.Parent:=Bar; ZoomLabel.SetBounds(220,12,130,20); ZoomLabel.Caption:='100%';
 Scroll:=TScrollBox.Create(Self); Scroll.Parent:=Page; Scroll.Align:=alClient; Scroll.OnMouseWheel:=@Wheel; Scroll.OnResize:=@PreviewResized;
 Image:=TImage.Create(Self); Image.Parent:=Scroll; Image.Stretch:=True; Image.Proportional:=True; Image.OnMouseWheel:=@Wheel; Image.OnMouseDown:=@PanDown; Image.OnMouseMove:=@PanMove; Image.OnMouseUp:=@PanUp;
 Page:=Tab(PreviewTabs,'Commands'); Commands:=TMemo.Create(Self); Commands.Parent:=Page; Commands.Align:=alClient; Commands.BorderSpacing.Around:=8; Commands.ReadOnly:=True; Commands.Name:='PlotCommands'; Commands.ScrollBars:=ssBoth; Commands.WordWrap:=False; Commands.Font.Name:='DejaVu Sans Mono';
 for I:=0 to ComponentCount-1 do if (Components[I] is TTabSheet) then TTabSheet(Components[I]).OnResize:=@FieldsResized;
 for I:=0 to ComponentCount-1 do if (Components[I] is TWinControl) then FieldsResized(Components[I]);
 ColorEdit.Name:='PlotColor'; WidthEdit.Name:='PlotLineWidth'; MarkerSizeEdit.Name:='PlotMarkerSize'; FaceEdit.Name:='PlotFillColor'; AlphaEdit.Name:='PlotOpacity'; CountEdit.Name:='PlotCount'; SamplesEdit.Name:='PlotSamples'; LayoutEdit.Name:='PlotBarLayout'; MarkerFaceEdit.Name:='PlotMarkerFill';
 Timer:=TTimer.Create(Self); Timer.Enabled:=False; Timer.Interval:=450; Timer.OnTimer:=@PreviewTick;
end;
procedure TPlotEditorDialog.FieldsResized(Sender:TObject);
var P:TWinControl; I,J,W:Integer;
begin
 P:=TWinControl(Sender);
 for I:=0 to P.ControlCount-1 do if P.Controls[I].Tag=732 then P.Controls[I].Width:=Max(100,P.ClientWidth-P.Controls[I].Left-12);
 for I:=0 to P.ControlCount-1 do if P.Controls[I].Tag=731 then begin
 W:=P.ClientWidth-P.Controls[I].Left-12;
 for J:=0 to P.ControlCount-1 do if (P.Controls[J] is TSpeedButton) and (TSpeedButton(P.Controls[J]).Tag=PtrInt(P.Controls[I])) then begin
 P.Controls[J].SetBounds(P.ClientWidth-44,P.Controls[I].Top,32,28); Dec(W,38);
 end;
 P.Controls[I].Width:=Max(90,W);
 end;
end;
procedure TPlotEditorDialog.AddColorPicker(Edit:TEdit; const ComponentName:string);
var B:TSpeedButton;
begin
 B:=TSpeedButton.Create(Self); B.Parent:=Edit.Parent; B.Name:=ComponentName;
 B.Glyph.SetSize(18,18); B.Glyph.Canvas.Brush.Color:=clRed; B.Glyph.Canvas.FillRect(1,1,9,9); B.Glyph.Canvas.Brush.Color:=clLime; B.Glyph.Canvas.FillRect(9,1,17,9); B.Glyph.Canvas.Brush.Color:=clBlue; B.Glyph.Canvas.FillRect(1,9,9,17); B.Glyph.Canvas.Brush.Color:=clYellow; B.Glyph.Canvas.FillRect(9,9,17,17); B.Tag:=PtrInt(Edit); B.Hint:='Choose RGB color (or enter #RRGGBB)'; B.ShowHint:=True; B.OnClick:=@PickColor;
 Edit.Hint:='Named color or #RRGGBB. Use the adjacent button for the RGB color picker.'; Edit.ShowHint:=True;
end;
function TPlotEditorDialog.ExecuteColorPicker(var SelectedColor:TColor):Boolean;
var D:TColorDialog;
begin D:=TColorDialog.Create(Self); try D.Title:='Choose RGB Color'; D.Options:=[cdFullOpen,cdAnyColor]; D.Color:=SelectedColor; Result:=D.Execute; if Result then SelectedColor:=D.Color finally D.Free end end;
procedure TPlotEditorDialog.PickColor(Sender:TObject);
var E:TEdit; C:TColor; S:string;
begin
 E:=TEdit(TSpeedButton(Sender).Tag); C:=clBlue;
 try S:=PlotColorHex(Trim(E.Text)); C:=RGBToColor(StrToInt('$'+Copy(S,2,2)),StrToInt('$'+Copy(S,4,2)),StrToInt('$'+Copy(S,6,2))) except end;
 if ExecuteColorPicker(C) then E.Text:='#'+IntToHex(Red(C),2)+IntToHex(Green(C),2)+IntToHex(Blue(C),2);
end;
procedure TPlotEditorDialog.ShowError(const Context,Detail:string);
begin
 PreviewValid:=False; ApplyButton.Enabled:=False; OKButton.Enabled:=False;
 ErrorLabel.Font.Color:=clMaroon; ErrorLabel.Caption:=Context+': '+Detail;
end;
procedure TPlotEditorDialog.LoadPreviewImage(const Path:string);
begin Image.Picture.LoadFromFile(Path) end;
destructor TPlotEditorDialog.Destroy;
begin Timer.Enabled:=False; if Job<>nil then begin Job.OnTerminate:=nil; Job.FreeOnTerminate:=False; Job.Terminate; Job.WaitFor; Job.Free; Job:=nil end; Cache:=nil; Catalog.Free; Model.Free; inherited end;
procedure TPlotEditorDialog.LoadDocument(const Source,SourceFile:string; CaretLine:Integer);
var I:Integer; G:TEditorGraph;
begin
 FileName:=SourceFile; FreeAndNil(Model); Model:=TPlotEditModel.Create(Source,CaretLine);
 if Model.Selected<0 then Model.NewGraph;
 FLoadingEditor:=True;
 try GraphCombo.Clear; for I:=0 to Model.Graphs.Count-1 do begin G:=TEditorGraph(Model.Graphs[I]); if G.StartLine<0 then GraphCombo.Items.Add('New plot at cursor') else GraphCombo.Items.Add('Graph '+IntToStr(I+1)+' · line '+IntToStr(G.StartLine+1)) end finally FLoadingEditor:=False end;
 LoadGraph(Model.Selected);
end;
procedure TPlotEditorDialog.LoadGraph(Index:Integer);
var G:TEditorGraph; I:Integer;
begin
 FLoadingEditor:=True;
 try
 Model.Selected:=Index; GraphCombo.ItemIndex:=Index; G:=TEditorGraph(Model.Graphs[Index]); EditorTabs.Enabled:=not G.Locked;
 TitleEdit.Text:=G.TitleText; XLabelEdit.Text:=G.XLabel; YLabelEdit.Text:=G.YLabel; XUnitEdit.Text:=G.XUnit; YUnitEdit.Text:=G.YUnit; XLimitsEdit.Text:=G.XLimits; YLimitsEdit.Text:=G.YLimits; SizeEdit.Text:=G.Size; LocationChoice.Value:=G.LegendPosition;
 GridCheck.Checked:=G.Grid; LegendCheck.Checked:=G.Legend; EqualCheck.Checked:=G.Equal; ColorBarCheck.Checked:=G.ColorBar;
 XScaleCombo.ItemIndex:=0; YScaleCombo.ItemIndex:=0;
 if G.XScaleMode<>'' then XScaleCombo.ItemIndex:=XScaleCombo.Items.IndexOf(G.XScaleMode); if G.YScaleMode<>'' then YScaleCombo.ItemIndex:=YScaleCombo.Items.IndexOf(G.YScaleMode);
 SeriesList.Clear; for I:=0 to G.Series.Count-1 do SeriesList.Items.Add(IntToStr(I+1)+' · '+TEditorSeries(G.Series[I]).Kind);
 CurrentSeries:=-1;
 finally FLoadingEditor:=False end;
 FLoadingEditor:=True; Parameters.Clear; I:=0; while I<G.ParameterData.Count do begin if StartsStr('% @plot-function:',Trim(G.ParameterData[I])) then Inc(I,2) else begin Parameters.Lines.Add(G.ParameterData[I]); Inc(I) end end; FLoadingEditor:=False; if G.Series.Count>0 then LoadSeries(0); GraphDirty:=False; Changed(nil);
 if G.Locked then begin ErrorLabel.Caption:=G.Diagnostic; ApplyButton.Enabled:=False; OKButton.Enabled:=False end;
end;
procedure TPlotEditorDialog.LoadSeries(Index:Integer);
var S:TEditorSeries;
 function Option(const Key,Default:string; Quoted:Boolean=False):string;
 begin Result:=S.Options.Values[Key]; if Result='' then Result:=Default; if Quoted then Result:=StringArgument(Result) end;
begin
 S:=TEditorSeries(TEditorGraph(Model.Graphs[Model.Selected]).Series[Index]); FLoadingEditor:=True;
 try
 CurrentSeries:=Index; SeriesList.ItemIndex:=Index; EqualCheck.Enabled:=S.Kind<>'polar'; if S.Kind='polar' then EqualCheck.Checked:=True; TypeCombo.ItemIndex:=TypeCombo.Items.IndexOf(S.Kind); ArgumentsEdit.Text:=S.Arguments; MatrixCombo.ItemIndex:=0;
 NameEdit.Text:=Option('displayname','""',True); ColorEdit.Text:=Option('color','"blue"',True); StyleChoice.Value:=Option('linestyle','"-"',True); WidthEdit.Text:=Option('linewidth','1.5');
 MarkerChoice.Value:=Option('marker','"none"',True); MarkerSizeEdit.Text:=Option('markersize','6'); FaceEdit.Text:=Option('facecolor','"blue"',True); AlphaEdit.Text:=Option('facealpha','1'); CountEdit.Text:=Option('bins',''); if S.Kind='contour' then CountEdit.Text:=Option('levels',''); SamplesEdit.Text:=Option('samples',''); LayoutEdit.Text:=Option('layout','"grouped"',True); MarkerFaceEdit.Text:=Option('markerfacecolor','"white"',True);
 finally FLoadingEditor:=False end;
 UpdateApplicableControls;
end;
procedure TPlotEditorDialog.UpdateApplicableControls;
var K,N:string; HasPolar,HasField,HasLegend,FunctionData,Markers,Stroke,Filled:Boolean; I:Integer; G:TEditorGraph; A:TStringList;
 procedure Enable(C:TControl; Active:Boolean);
 var J:Integer;
 begin
 C.Enabled:=Active;
 for J:=0 to C.Parent.ControlCount-1 do if C.Parent.Controls[J] is TLabel then
 if TLabel(C.Parent.Controls[J]).FocusControl=C then C.Parent.Controls[J].Enabled:=Active;
 end;
 procedure Picker(const ComponentName:string; Active:Boolean);
 begin TControl(FindComponent(ComponentName)).Enabled:=Active end;
begin
 if (Model=nil) or (Model.Selected<0) then Exit;
 K:=TypeCombo.Text; G:=TEditorGraph(Model.Graphs[Model.Selected]);
 HasPolar:=False; HasField:=False; HasLegend:=False;
 for I:=0 to G.Series.Count-1 do begin
 N:=TEditorSeries(G.Series[I]).Kind; if I=CurrentSeries then N:=K;
 HasPolar:=HasPolar or (N='polar'); HasField:=HasField or AnsiMatchStr(N,['imagesc','contour']); HasLegend:=HasLegend or (N<>'imagesc');
 end;
 FunctionData:=AnsiMatchStr(K,['fplot','tmparametric']);
 if AnsiMatchStr(K,['plot','polar']) then begin
 A:=nil;
 try
 A:=SplitArguments(ArgumentsEdit.Text);
 if A.Count>0 then begin
 N:=Trim(A[0]); FunctionData:=StartsStr('@(',N);
 I:=Model.FindDefinition(N,Model.Selected); if I>=0 then FunctionData:=FunctionData or (Pos('@(',Model.Lines[I])>0);
 for I:=0 to Catalog.Count-1 do if (TPlotVariable(Catalog[I]).Name=N) and TPlotVariable(Catalog[I]).IsFunction then FunctionData:=True;
 end;
 except // Incomplete arguments are validated by Capture, not by control layout.
 end;
 A.Free;
 end;
 Markers:=AnsiMatchStr(K,['plot','scatter','stem','stairs','errorbar','semilogx','semilogy','loglog','fplot','tmparametric','polar','line']);
 Filled:=AnsiMatchStr(K,['bar','barh','area','hist','fill']);
 Enable(StyleChoice,not AnsiMatchStr(K,['scatter','imagesc','contour']));
 Enable(MarkerChoice,Markers);
 Markers:=Markers and (MarkerChoice.Value<>'none');
 Stroke:=(StyleChoice.Enabled and (StyleChoice.Value<>'none')) or Markers;
 Enable(ColorEdit,not AnsiMatchStr(K,['imagesc','contour']) and Stroke); Picker('PickLineColor',ColorEdit.Enabled);
 Enable(WidthEdit,Stroke or (K='contour'));
 Enable(MarkerSizeEdit,Markers); Enable(MarkerFaceEdit,Markers and not AnsiMatchStr(MarkerChoice.Value,['x','+','*'])); Picker('PickMarkerColor',MarkerFaceEdit.Enabled);
 Enable(FaceEdit,Filled); Picker('PickFillColor',Filled); Enable(AlphaEdit,Filled or (K='imagesc'));
 Enable(CountEdit,AnsiMatchStr(K,['hist','contour'])); Enable(SamplesEdit,FunctionData);
 Enable(LayoutEdit,AnsiMatchStr(K,['bar','barh'])); Enable(MatrixCombo,not FunctionData and AnsiMatchStr(K,['plot','scatter','stem','stairs','bar','barh','area','errorbar','semilogx','semilogy','loglog','polar']));
 Enable(NameEdit,K<>'imagesc'); Enable(LegendCheck,HasLegend); Enable(LocationChoice,HasLegend and LegendCheck.Checked);
 Enable(ColorBarCheck,HasField); Enable(EqualCheck,not HasPolar); if HasPolar then EqualCheck.Checked:=True;
 Enable(XScaleCombo,not HasPolar); Enable(YScaleCombo,not HasPolar);
 for I:=0 to CountEdit.Parent.ControlCount-1 do if CountEdit.Parent.Controls[I] is TLabel then
 if TLabel(CountEdit.Parent.Controls[I]).FocusControl=CountEdit then begin
 if K='hist' then TLabel(CountEdit.Parent.Controls[I]).Caption:='Histogram bins'
 else if K='contour' then TLabel(CountEdit.Parent.Controls[I]).Caption:='Contour levels'
 else TLabel(CountEdit.Parent.Controls[I]).Caption:='Bins / levels';
 end;
end;
function TPlotEditorDialog.Capture:Boolean;
var G:TEditorGraph; S:TEditorSeries; A:TStringList; I:Integer; Validator:TEditorSeries;
 procedure SetOption(const Key,Value:string; Active:Boolean);
 begin if Active then S.Options.Values[Key]:=Value else S.Options.Values[Key]:='' end;
begin
 Result:=False; if (Model=nil) or FLoadingEditor then Exit;
 try
 G:=TEditorGraph(Model.Graphs[Model.Selected]); if G.Locked then raise Exception.Create(G.Diagnostic);
 if (CurrentSeries>=0) and (CurrentSeries<G.Series.Count) then begin
 S:=TEditorSeries(G.Series[CurrentSeries]); S.Kind:=TypeCombo.Text; S.Arguments:=Trim(ArgumentsEdit.Text);
 if MatrixCombo.Enabled and (MatrixCombo.ItemIndex=1) then begin A:=SplitArguments(S.Arguments); try if A.Count<2 then raise Exception.Create('Choose X and matrix Y before transposing'); A[1]:='('+A[1]+').'+chr(39); S.Arguments:=A[0]; for I:=1 to A.Count-1 do S.Arguments+=', '+A[I]; FLoadingEditor:=True; try ArgumentsEdit.Text:=S.Arguments; MatrixCombo.ItemIndex:=0 finally FLoadingEditor:=False end finally A.Free end end;
 SetOption('displayname',PlotQuote(NameEdit.Text),NameEdit.Enabled); SetOption('color',PlotQuote(ColorEdit.Text),ColorEdit.Enabled);
 SetOption('linestyle',PlotQuote(StyleChoice.Value),StyleChoice.Enabled); SetOption('linewidth',WidthEdit.Text,WidthEdit.Enabled);
 SetOption('marker',PlotQuote(MarkerChoice.Value),MarkerChoice.Enabled); SetOption('markersize',MarkerSizeEdit.Text,MarkerSizeEdit.Enabled);
 SetOption('facecolor',PlotQuote(FaceEdit.Text),FaceEdit.Enabled); SetOption('facealpha',AlphaEdit.Text,AlphaEdit.Enabled);
 SetOption('bins',CountEdit.Text,CountEdit.Enabled and (S.Kind='hist')); SetOption('levels',CountEdit.Text,CountEdit.Enabled and (S.Kind='contour'));
 SetOption('samples',SamplesEdit.Text,SamplesEdit.Enabled); SetOption('layout',PlotQuote(LayoutEdit.Text),LayoutEdit.Enabled); SetOption('markerfacecolor',PlotQuote(MarkerFaceEdit.Text),MarkerFaceEdit.Enabled);
 // Validate serialization before starting workers, switching series or cloning them.
 Validator:=TEditorSeries.Create(S.Source); Validator.Free;
 end;
 G.TitleText:=TitleEdit.Text; G.XLabel:=XLabelEdit.Text; G.YLabel:=YLabelEdit.Text; G.XUnit:=XUnitEdit.Text; G.YUnit:=YUnitEdit.Text; G.XLimits:=XLimitsEdit.Text; G.YLimits:=YLimitsEdit.Text; G.Size:=SizeEdit.Text; G.LegendPosition:=LocationChoice.Value;
 G.Grid:=GridCheck.Checked; G.Legend:=LegendCheck.Enabled and LegendCheck.Checked; G.Equal:=EqualCheck.Checked; G.ColorBar:=ColorBarCheck.Enabled and ColorBarCheck.Checked;
 G.XScaleMode:=''; G.YScaleMode:=''; if XScaleCombo.Enabled and (XScaleCombo.ItemIndex>0) then G.XScaleMode:=XScaleCombo.Text; if YScaleCombo.Enabled and (YScaleCombo.ItemIndex>0) then G.YScaleMode:=YScaleCombo.Text;
 G.ParameterData.Text:=ParameterCode; Result:=True;
 except on E:Exception do ShowError('Invalid plot settings',E.Message) end;
end;
function TPlotEditorDialog.ParameterCode:string;
var G:TEditorGraph; I,J,K,Index:Integer; Args,Done:TStringList; N,S:string;
begin
 Result:=Parameters.Text; if Trim(Result)='' then Exit; G:=TEditorGraph(Model.Graphs[Model.Selected]); Done:=TStringList.Create;
 try
 for I:=0 to G.Series.Count-1 do begin
 if not AnsiMatchStr(TEditorSeries(G.Series[I]).Kind,['fplot','plot','polar','tmparametric']) then Continue;
 Args:=SplitArguments(TEditorSeries(G.Series[I]).Arguments);
 try
 K:=1; if TEditorSeries(G.Series[I]).Kind='tmparametric' then K:=2;
 for J:=0 to Min(K,Args.Count)-1 do begin
 N:=Trim(Args[J]); if Done.IndexOf(N)>=0 then Continue; Done.Add(N); Index:=Model.FindDefinition(N,Model.Selected);
 if Index>=0 then begin S:=Model.Lines[Index]; if Pos('@(',S)>0 then begin Result+='% @plot-function: '+N+LineEnding; if not EndsStr(';',Trim(S)) then S+=';'; Result+=S+LineEnding end end;
 end;
 finally Args.Free end;
 end;
 finally Done.Free end;
end;
function TPlotEditorDialog.PlotScript:string;
var G:TEditorGraph; I:Integer; C:TStringList;
begin G:=TEditorGraph(Model.Graphs[Model.Selected]); Result:='figure;'+LineEnding+'hold on;'+LineEnding; for I:=0 to G.Series.Count-1 do Result+=TEditorSeries(G.Series[I]).Source+LineEnding;
 C:=G.Controls; try Result+=C.Text finally C.Free end; Result+='hold off;'+LineEnding end;
function TPlotEditorDialog.DataScript:string;
begin Result:=Model.Definitions.Text+ParameterCode end;
procedure TPlotEditorDialog.Changed(Sender:TObject);
begin if FLoadingEditor or (Model=nil) then Exit;
 if Sender=TypeCombo then begin
 FLoadingEditor:=True;
 try
 if AnsiMatchStr(TypeCombo.Text,['imagesc','contour']) then ColorBarCheck.Checked:=True;
 if TypeCombo.Text='scatter' then if MarkerChoice.Value='none' then MarkerChoice.Value:='o';
 finally FLoadingEditor:=False end;
 end;
 UpdateApplicableControls;
 if Sender<>nil then GraphDirty:=True; Inc(Revision); PreviewValid:=False; ApplyButton.Enabled:=False; OKButton.Enabled:=False; Timer.Enabled:=False; Timer.Enabled:=True; if Job<>nil then Job.Terminate; ErrorLabel.Font.Color:=clWindowText; ErrorLabel.Caption:='Preview out of date — recalculation pending'; end;
procedure TPlotEditorDialog.PreviewTick(Sender:TObject);
var Key,PreparedScript,PreparedDefinitions,PreparedPrefix:string;
begin
 Timer.Enabled:=False; if Job<>nil then begin Timer.Enabled:=True; Exit end;
 if not Capture then Exit;
 // All user-input-dependent serialization must succeed before creating a suspended thread.
 try
 PreparedScript:=PlotScript; PreparedDefinitions:=DataScript; PreparedPrefix:=Model.Prefix(Model.Selected);
 except on E:Exception do begin
 PreviewValid:=False; ApplyButton.Enabled:=False; OKButton.Enabled:=False;
 ErrorLabel.Font.Color:=clMaroon; ErrorLabel.Caption:='Invalid plot settings: '+E.Message; Exit;
 end end;
 Key:=PreparedPrefix+#1+Model.Lines.Text;
 Job:=TPlotEditorJob.Create; JobRevision:=Revision; Job.Source:=Model.Lines.Text; Job.Prefix:=PreparedPrefix; Job.FileName:=FileName; Job.Script:=PreparedScript; Job.Definitions:=PreparedDefinitions; Job.ContextKey:=Key;
 if Key=CacheKey then Job.Context:=Cache;
 Commands.Text:=PreparedDefinitions+PreparedScript; ErrorLabel.Font.Color:=clWindowText; ErrorLabel.Caption:='Calculating plot preview…'; Job.OnTerminate:=@JobDone; Job.Start;
end;
procedure TPlotEditorDialog.JobDone(Sender:TObject);
var Finished:TPlotEditorJob; I:Integer;
begin
 Finished:=TPlotEditorJob(Sender); Job:=nil;
 if JobRevision<>Revision then begin Timer.Enabled:=True; Exit end;
 if Finished.Context<>nil then begin Cache:=Finished.Context; CacheKey:=Finished.ContextKey end;
 Catalog.Clear; while Finished.Variables.Count>0 do Catalog.Add(Finished.Variables.Extract(Finished.Variables[0])); FilterVariables(nil); UpdateApplicableControls;
 PreviewValid:=Finished.ErrorText=''; ApplyButton.Enabled:=PreviewValid; OKButton.Enabled:=PreviewValid;
 if not PreviewValid then begin ErrorLabel.Font.Color:=clMaroon; ErrorLabel.Caption:='Cannot preview plot: '+Finished.ErrorText; Exit end;
 try LoadPreviewImage(Finished.PNGPath); ViewZoom(nil)
 except on E:Exception do begin ShowError('Cannot load plot preview',E.Message); Exit end end; ErrorLabel.Font.Color:=clWindowText; ErrorLabel.Caption:='Preview is up to date. Apply saves the commands in the worksheet.';
end;
procedure TPlotEditorDialog.GraphChanged(Sender:TObject);
begin
 if FLoadingEditor then Exit;
 if GraphDirty and not TEditorGraph(Model.Graphs[Model.Selected]).Locked then begin
 FLoadingEditor:=True; try GraphCombo.ItemIndex:=Model.Selected finally FLoadingEditor:=False end;
 ErrorLabel.Caption:='Apply the current plot before switching graphs. Cancel discards changes since the last Apply.'; Exit;
 end;
 if Capture then LoadGraph(GraphCombo.ItemIndex)
 else if TEditorGraph(Model.Graphs[Model.Selected]).Locked then LoadGraph(GraphCombo.ItemIndex)
 else begin FLoadingEditor:=True; try GraphCombo.ItemIndex:=Model.Selected finally FLoadingEditor:=False end end;
end;
procedure TPlotEditorDialog.SeriesChanged(Sender:TObject);
begin if FLoadingEditor then Exit; if SeriesList.ItemIndex<0 then begin SeriesList.ItemIndex:=CurrentSeries; Exit end; if Capture then LoadSeries(SeriesList.ItemIndex) else SeriesList.ItemIndex:=CurrentSeries end;
procedure TPlotEditorDialog.SeriesAction(Sender:TObject);
var G:TEditorGraph; I,J,Line:Integer; Obj:TObject;
begin
 if not Capture then Exit; G:=TEditorGraph(Model.Graphs[Model.Selected]); I:=CurrentSeries;
 case TButton(Sender).Tag of
 0:begin G.Series.Add(TEditorSeries.Create); I:=G.Series.Count-1 end;
 1:begin G.Series.Add(TEditorSeries(G.Series[I]).Clone); I:=G.Series.Count-1 end;
 2:begin if G.Series.Count<=1 then Exit; G.Series.Delete(I); I:=Min(I,G.Series.Count-1) end;
 3,4:begin J:=I-1; if TButton(Sender).Tag=4 then J:=I+1; if (J<0) or (J>=G.Series.Count) then Exit;
 Line:=TEditorSeries(G.Series[I]).Line; TEditorSeries(G.Series[I]).Line:=TEditorSeries(G.Series[J]).Line; TEditorSeries(G.Series[J]).Line:=Line; G.Series.Exchange(I,J); I:=J end;
 end;
 LoadGraph(Model.Selected); LoadSeries(I); GraphDirty:=True; Changed(nil);
end;
procedure TPlotEditorDialog.NewPlot(Sender:TObject);
begin
 if Model=nil then Exit; if GraphDirty and not TEditorGraph(Model.Graphs[Model.Selected]).Locked then begin ErrorLabel.Caption:='Apply the current plot before creating another plot, or Cancel to discard changes.'; Exit end; if Model.Selected>=0 then begin if TEditorGraph(Model.Graphs[Model.Selected]).StartLine>=0 then begin Model.InsertLine:=TEditorGraph(Model.Graphs[Model.Selected]).EndLine; if TEditorGraph(Model.Graphs[Model.Selected]).Locked then begin while (Model.InsertLine<Model.Lines.Count) and (Trim(Model.Lines[Model.InsertLine])<>'<<') do Inc(Model.InsertLine); if Model.InsertLine<Model.Lines.Count then Inc(Model.InsertLine); Model.Inside:=False end end end; Model.NewGraph; GraphCombo.Items.Add('New plot at cursor'); LoadGraph(Model.Selected);
end;
procedure TPlotEditorDialog.FilterVariables(Sender:TObject);
var I:Integer; V:TPlotVariable; Item,Restored:TListItem; Shape,SelectedName:string;
begin
 SelectedName:=''; if Variables.Selected<>nil then SelectedName:=Variables.Selected.Caption; Restored:=nil;
 Variables.Items.BeginUpdate;
 try Variables.Items.Clear;
 for I:=0 to Catalog.Count-1 do begin V:=TPlotVariable(Catalog[I]); if (Search.Text<>'') and (Pos(LowerCase(Search.Text),LowerCase(V.Name+' '+V.Description))=0) then Continue;
 if V.IsFunction then Shape:='Function' else if V.Value.IsVector then Shape:=IntToStr(V.Value.Rows)+' × '+IntToStr(V.Value.Cols) else Shape:='Scalar';
 Item:=Variables.Items.Add; Item.Caption:=V.Name; Item.SubItems.Add(Shape); Item.SubItems.Add(V.Units); Item.SubItems.Add(V.Description); Item.Data:=V; if V.Name=SelectedName then Restored:=Item;
 end;
 finally Variables.Items.EndUpdate end;
 if Restored<>nil then begin Variables.Selected:=Restored; VariableSelected(Variables,Restored,True) end
 else begin Values.Clean; Description.Caption:='Select data to inspect its values and description. Use New Data to create a definition.' end;
 UpdateDataActions;
end;
procedure TPlotEditorDialog.UpdateDataActions;
var HasSelection:Boolean;
begin
 HasSelection:=Variables.Selected<>nil;
 InsertDataButton.Enabled:=HasSelection; UseXButton.Enabled:=HasSelection; UseYButton.Enabled:=HasSelection;
 DataEditButton.Enabled:=HasSelection and (Model<>nil);
 if DataEditButton.Enabled then DataEditButton.Enabled:=Model.FindDefinition(Variables.Selected.Caption,Model.Selected)>=0;
 if HasSelection and not DataEditButton.Enabled then DataEditButton.Hint:='Definition is in an included file or programming block. Open its source to edit it.'
 else DataEditButton.Hint:='Edit selected data. Save Changes stages it; Apply updates the worksheet.';
end;
procedure TPlotEditorDialog.VariableSelected(Sender:TObject; Item:TListItem; Selected:Boolean);
var V:TPlotVariable; I,J,R,C:Integer; A:TStringList;
begin
 UpdateDataActions; if not Selected or (Item=nil) then Exit; V:=TPlotVariable(Item.Data); Values.Clean; Description.Caption:=V.Description;
 if V.Value.IsVector and (Length(V.Value.Items)=0) then begin Values.FixedCols:=0; Values.FixedRows:=0; Values.ColCount:=1; Values.RowCount:=1; Values.Cells[0,0]:='Empty array'; Exit end;
 if V.IsFunction then begin Description.Caption:=V.Signature+' '+V.Description; Values.ColCount:=2; Values.RowCount:=2; Values.Cells[1,1]:='Function'; Exit end;
 R:=1; C:=1; if V.Value.IsVector then begin R:=Min(100,V.Value.Rows); C:=Min(30,V.Value.Cols) end;
 Values.ColCount:=C+1; Values.RowCount:=R+1; Values.FixedRows:=1; Values.FixedCols:=1;
 for I:=1 to R do begin Values.Cells[0,I]:=IntToStr(I); for J:=1 to C do begin Values.Cells[J,0]:=IntToStr(J); if V.Value.IsVector then Values.Cells[J,I]:=QuantityText(V.Value.Items[(I-1)*V.Value.Cols+J-1],V.Scale) else Values.Cells[J,I]:=QuantityText(V.Value,V.Scale) end end;
 if not V.Value.IsVector then begin
 try
 FLoadingEditor:=True;
 try
 ParameterName.Text:=V.Name; ParameterValue.Text:=QuantityText(V.Value,V.Scale); ParameterUnit.Text:=V.Units;
 for I:=0 to Parameters.Lines.Count-1 do if StartsStr('% @plot-parameter:',Trim(Parameters.Lines[I])) then begin
 A:=SplitArguments(Trim(Copy(Trim(Parameters.Lines[I]),Length('% @plot-parameter:')+1,MaxInt)));
 try if (A.Count=6) and (A[0]=V.Name) then begin ParameterMin.Text:=A[1]; ParameterMax.Text:=A[2]; ParameterStep.Text:=A[3]; ParameterValue.Text:=A[4]; ParameterUnit.Text:=StringArgument(A[5]) end finally A.Free end;
 end;
 finally FLoadingEditor:=False end;
 except on E:Exception do ShowError('Invalid parameter metadata',E.Message) end;
 end;
end;
procedure TPlotEditorDialog.InsertVariable(Sender:TObject);
var V:TPlotVariable; A:TStringList; Role:Integer; IsDefault:Boolean; X,Y,Domain:string;
begin
 if Variables.Selected=nil then Exit;
 try
 V:=TPlotVariable(Variables.Selected.Data); Role:=0; if Sender is TButton then Role:=TButton(Sender).Tag;
 IsDefault:=(Trim(ArgumentsEdit.Text)='') or (Trim(ArgumentsEdit.Text)='[0 1], [0 1]'); A:=SplitArguments(ArgumentsEdit.Text);
 try
 if V.IsFunction then begin
 Domain:='[-10 10]'; if (TypeCombo.Text='fplot') and (A.Count>1) then Domain:=A[1];
 if TypeCombo.Text='tmparametric' then begin
 X:=V.Name; Y:=V.Name; Domain:='[0 2*pi]'; if not IsDefault and (A.Count>=3) then begin X:=A[0]; Y:=A[1]; Domain:=A[2] end;
 if Role=2 then Y:=V.Name else X:=V.Name; ArgumentsEdit.Text:=X+', '+Y+', '+Domain;
 end else begin TypeCombo.ItemIndex:=TypeCombo.Items.IndexOf('fplot'); Changed(TypeCombo); ArgumentsEdit.Text:=V.Name+', '+Domain end;
 end else if Role=1 then begin
 Y:=V.Name; if not IsDefault and (A.Count>0) then begin Y:=A[0]; if A.Count>1 then Y:=A[1] end; ArgumentsEdit.Text:=V.Name+', '+Y;
 end else if Role=2 then begin
 if IsDefault or (A.Count=0) then ArgumentsEdit.Text:=V.Name else ArgumentsEdit.Text:=A[0]+', '+V.Name;
 end else if IsDefault then ArgumentsEdit.Text:=V.Name else ArgumentsEdit.SelText:=V.Name;
 finally A.Free end;
 ArgumentsEdit.SetFocus;
 except on E:Exception do ShowError('Cannot insert variable; correct Data / arguments',E.Message) end;
end;
procedure TPlotEditorDialog.NewData(Sender:TObject);
var D:TPlotDataDialog; I:Integer; NewLines:TStringList;
begin
 D:=TPlotDataDialog.Create(Self); try
 for I:=0 to Catalog.Count-1 do D.ExistingNames.Add(TPlotVariable(Catalog[I]).Name);
 if D.ShowModal<>mrOK then Exit;
 for I:=0 to Catalog.Count-1 do if TPlotVariable(Catalog[I]).Name=D.VariableName then raise Exception.Create('This variable already exists. Use Edit Definition.');
 NewLines:=TStringList.Create; try NewLines.Text:=D.Definition; Model.Definitions.AddStrings(NewLines) finally NewLines.Free end; GraphDirty:=True; Changed(nil);
 except on E:Exception do ErrorLabel.Caption:=E.Message end; D.Free;
end;
procedure TPlotEditorDialog.EditData(Sender:TObject);
var D:TPlotDataDialog; V:TPlotVariable; I,K,First,Last:Integer; S:string; NewLines:TStringList;
begin
 if Variables.Selected=nil then Exit; V:=TPlotVariable(Variables.Selected.Data); K:=-1;
 K:=Model.FindDefinition(V.Name,Model.Selected);
 if K<0 then begin ErrorLabel.Caption:='Definition is in an included file or programming block. Open its source to edit it.'; Exit end;
 D:=TPlotDataDialog.Create(Self); try
 D.LoadVariable(V); D.LoadDefinition(Model.Lines[K]); if D.ShowModal=mrOK then begin First:=K; Last:=K;
 if (K>0) and (Trim(Model.Lines[K-1])='% @plot-data-begin '+V.Name) then begin First:=K-1; I:=K; while (I<Model.Lines.Count) and (Trim(Model.Lines[I])<>'% @plot-data-end '+V.Name) do Inc(I); if I>=Model.Lines.Count then raise Exception.Create('The generated data section is missing its end marker'); Last:=I end;
 NewLines:=TStringList.Create; try NewLines.Text:=D.Definition; Model.ReplaceLines(First,Last,NewLines) finally NewLines.Free end; GraphDirty:=True; Changed(nil) end;
 except on E:Exception do ErrorLabel.Caption:=E.Message end; D.Free;
end;
procedure TPlotEditorDialog.ApplyClick(Sender:TObject);
var PreviousText:string; Notified:Boolean;
begin
 LastApplySucceeded:=False;
 if not PreviewValid or (Job<>nil) or not Capture then Exit;
 PreviousText:=AppliedText; Notified:=False;
 try
 AppliedText:=Model.Updated(Model.Selected);
 if Assigned(OnApply) then OnApply(Self); Notified:=True;
 Rebase(AppliedText); LastApplySucceeded:=True;
 except on E:Exception do begin
 if not Notified then AppliedText:=PreviousText;
 ShowError('Cannot apply plot',E.Message);
 end end;
end;
procedure TPlotEditorDialog.Rebase(const NewSource:string);
var Line:Integer;
begin Line:=TEditorGraph(Model.Graphs[Model.Selected]).StartLine; if Line<0 then Line:=Model.InsertLine; Line+=Model.Definitions.Count+Parameters.Lines.Count+3; Parameters.Clear; LoadDocument(NewSource,FileName,Line) end;
procedure TPlotEditorDialog.OKClick(Sender:TObject);
begin if PreviewValid then begin ApplyClick(nil); if LastApplySucceeded then ModalResult:=mrOK end end;
function TPlotEditorDialog.UpdatedSource:string;
begin Result:=AppliedText end;
procedure TPlotEditorDialog.FooterResized(Sender:TObject);
var W:Integer;
begin if CancelButton=nil then Exit; W:=TWinControl(Sender).ClientWidth; ApplyButton.Left:=W-342; OKButton.Left:=W-230; CancelButton.Left:=W-118; ErrorLabel.Width:=Max(100,W-24) end;
procedure TPlotEditorDialog.PreviewResized(Sender:TObject);
begin if (Image<>nil) and FitPreview then ViewZoom(nil) end;
procedure TPlotEditorDialog.ViewZoom(Sender:TObject);
begin
 if Sender<>nil then if TButton(Sender).Tag=0 then begin FitPreview:=True; PreviewZoom:=100; Scroll.HorzScrollBar.Position:=0; Scroll.VertScrollBar.Position:=0 end else begin FitPreview:=False; PreviewZoom:=EnsureRange(PreviewZoom*Power(1.2,TButton(Sender).Tag),10,800) end;
 if FitPreview and (Image.Picture.Width>0) then PreviewZoom:=EnsureRange(Min((Scroll.ClientWidth-12)/Image.Picture.Width,(Scroll.ClientHeight-12)/Image.Picture.Height)*100,10,800);
 if Image.Picture.Width>0 then begin Image.Width:=Round(Image.Picture.Width*PreviewZoom/100); Image.Height:=Round(Image.Picture.Height*PreviewZoom/100) end;
 ZoomLabel.Caption:=IntToStr(Round(PreviewZoom))+'%';
end;
procedure TPlotEditorDialog.Wheel(Sender:TObject; Shift:TShiftState; WheelDelta:Integer; MousePos:TPoint; var Handled:Boolean);
begin FitPreview:=False; PreviewZoom:=EnsureRange(PreviewZoom*Power(1.2,Sign(WheelDelta)),10,800); ViewZoom(nil); Handled:=True end;
procedure TPlotEditorDialog.PanDown(Sender:TObject; Button:TMouseButton; Shift:TShiftState; X,Y:Integer);
begin FPanning:=Button=mbLeft; DragX:=Mouse.CursorPos.X+Scroll.HorzScrollBar.Position; DragY:=Mouse.CursorPos.Y+Scroll.VertScrollBar.Position end;
procedure TPlotEditorDialog.PanMove(Sender:TObject; Shift:TShiftState; X,Y:Integer);
begin if not (ssLeft in Shift) then FPanning:=False; if FPanning then begin Scroll.HorzScrollBar.Position:=DragX-Mouse.CursorPos.X; Scroll.VertScrollBar.Position:=DragY-Mouse.CursorPos.Y end end;
procedure TPlotEditorDialog.PanUp(Sender:TObject; Button:TMouseButton; Shift:TShiftState; X,Y:Integer);
begin FPanning:=False end;
procedure TPlotEditorDialog.ParameterChanged(Sender:TObject);
var A,B,Step:Double; F:TFormatSettings; Steps:Integer; NewValue:Extended;
begin
 if FLoadingEditor then Exit;
 try
 F:=DefaultFormatSettings; F.DecimalSeparator:='.';
 if not TryStrToFloat(ParameterMin.Text,A,F) or not TryStrToFloat(ParameterMax.Text,B,F) or not TryStrToFloat(ParameterStep.Text,Step,F) or (Step<=0) or (A>=B) then Exit;
 Steps:=PlotSliderSteps(A,B,Step); FLoadingEditor:=True;
 try
 ParameterSlider.Max:=Steps;
 NewValue:=Extended(A)+Extended(Step)*ParameterSlider.Position;
 if NewValue>B then NewValue:=B; if NewValue<A then NewValue:=A;
 ParameterValue.Text:=Num(NewValue);
 finally FLoadingEditor:=False end;
 SetParameter(nil);
 except on E:Exception do ShowError('Invalid plot parameter',E.Message) end;
end;
procedure TPlotEditorDialog.SetParameter(Sender:TObject);
var I,Found:Integer; S,N,Meta:string; F:TFormatSettings; A,B,Step,V:Double; Validator:TCalcEngine;
begin
 try
 N:=Trim(ParameterName.Text); if N='' then Exit; Validator:=TCalcEngine.Create; try Validator.Define(N,Scalar(0)) finally Validator.Free end;
 F:=DefaultFormatSettings; F.DecimalSeparator:='.';
 if not TryStrToFloat(ParameterMin.Text,A,F) or not TryStrToFloat(ParameterMax.Text,B,F) or not TryStrToFloat(ParameterStep.Text,Step,F) or not TryStrToFloat(ParameterValue.Text,V,F) or (A>=B) or (Step<=0) or (V<A) or (V>B) or IsNan(A) or IsNan(B) or IsNan(Step) or IsNan(V) or IsInfinite(A) or IsInfinite(B) or IsInfinite(Step) or IsInfinite(V) then raise Exception.Create('Enter an increasing parameter range, positive step and value within the range');
 PlotSliderSteps(A,B,Step);
 Meta:='% @plot-parameter: '+N+', '+Num(A)+', '+Num(B)+', '+Num(Step)+', '+Num(V)+', '+PlotQuote(ParameterUnit.Text);
 S:=N+' = '+Num(V); if ParameterUnit.Text<>'' then S+=' % '+ParameterUnit.Text+' % Plot parameter'; S+=';'; Found:=-1;
 for I:=0 to Parameters.Lines.Count-1 do if Trim(Copy(Parameters.Lines[I],1,Pos('=',Parameters.Lines[I])-1))=N then Found:=I;
 FLoadingEditor:=True;
 try
 if Found<0 then begin Parameters.Lines.Add(Meta); Parameters.Lines.Add(S) end else begin Parameters.Lines[Found]:=S; if (Found>0) and StartsStr('% @plot-parameter:',Parameters.Lines[Found-1]) then Parameters.Lines[Found-1]:=Meta end;
 finally FLoadingEditor:=False end; GraphDirty:=True; Changed(nil);
 except on E:Exception do ShowError('Invalid plot parameter',E.Message) end;
end;
end.
