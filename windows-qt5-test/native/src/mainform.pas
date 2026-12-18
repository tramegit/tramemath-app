unit MainForm;
{$mode objfpc}{$H+}
interface
uses Classes, SysUtils, Forms, Controls, StdCtrls, ExtCtrls, Dialogs,
 Graphics, Menus, LCLType, FPReadPNG, IntfGraphics, Process, CalcDoc, FileUtil, DarkControls, WorkspaceBrowser, SynEdit, SynEditHighlighter, SynEditMiscClasses, CalcHighlighter, CalcRegions, Spin, FunctionBrowser, FunctionLibrary, PDFPreview, PreviewCompiler, ApplicationState, CalcCompletion;
type
 TPreviewZoomMode=(pzManual,pzWidth,pzPage);
 TDarkCommand = DarkControls.TDarkCommand;
 TPreviewPage=class(TPaintBox)
 public
 DarkPage:Boolean; Picture:TPicture; PageSize:TPDFPageSize; RasterDPI:Integer;
 constructor Create(AOwner:TComponent); override;
 destructor Destroy; override;
 procedure Paint; override;
 end;
 TRenderJob=class(TThread)
 public
 Language:string; Source,FileName,OutDir,TypstPath,ErrorText,PDFPath:string; ShowValues,RasterOnly:Boolean;
 Compiler:TPreviewCompiler; DPI,InitialPage:Integer; PageSizes:TPDFPageSizes; Pages:array of Integer;
 procedure Execute; override;
 end;
 TOfficeExportJob=class(TThread)
 public
 Language:string; Source,SourceFile,Destination,PandocPath,ErrorText:string; ShowValues:Boolean;
 procedure Execute; override;
 end;
 TCalcForm=class(TForm)
 private
 Toolbar:TFlowPanel; HeaderPanel,WorkspaceBody,LeftPane,EditorPane,OptionsPanel:TPanel;
 Completion:TCalcCompletion;
 DarkPageCheck,AutocompleteCheck:TCheckBox;
 SideSplit,PaneSplit:TSplitter; SideCheck:TCheckBox; FolderMenu:TPopupMenu;
 InFullScreen:Boolean; PreviousState:TWindowState; PreviousWidth,ErrorLine:Integer;
 FunctionPanel:TFunctionBrowser; Browser:TWorkspaceBrowser; HideSettingsCheck,SubstituteCheck,LineNumbersCheck,DarkEditorCheck:TCheckBox; Editor:TSynEdit; Syntax:TCalcHighlighter; Preview:TScrollBox; Status:TLabel;
 ThemeIcon:TImage; ThemeReady:Boolean;
 FolderLabel:TLabel; Timer,ResizeTimer:TTimer; DecimalCombo:TComboBox; UpdatingDecimals:Boolean; CurrentFile,Workspace,LastPDF,RenderDir:string;
 ZoomMode:TPreviewZoomMode; PreviewZoom:Double; ZoomCombo:TComboBox; EditorZoomCombo:TComboBox; ApplyingZoom:Boolean;
 SinglePageCheck:TCheckBox; PageSelect:TSpinEdit; PageCountLabel:TLabel; PreviousPageButton,NextPageButton:TButton;
 RequestedPage,RenderedPageCount:Integer; UpdatingPageControls:Boolean;
 Dirty,FLoading:Boolean; Job:TRenderJob; Revision,JobRevision:Integer;
 OfficeJob:TOfficeExportJob; ExportButton:TDarkCommand; ExportMenu:TPopupMenu;
 AutoRenderCheck:TCheckBox; ManualRenderPending:Boolean;
 Compiler:TPreviewCompiler; RasterTimer:TTimer; QualityCombo:TComboBox; LastPreviewDir:string; RenderSerial:Integer;
 PageSizes:TPDFPageSizes; SavedState:TApplicationState;
 procedure LoadVisiblePages(Sender:TObject);
 function EffectiveDPI:Integer;
 procedure QualityChanged(Sender:TObject);
 procedure RestoreProgramState;
 procedure SaveProgramState;
 procedure OpenCatalogFunction(Sender:TObject; Entry:TFunctionEntry);
 private
 Regions:TCalcRegions; RegionTimer:TTimer;
 OrientationCombo:TComboBox; UpdatingOrientation:Boolean;
 procedure OrientationChanged(Sender:TObject);
 procedure SyncPageOrientation;
 procedure PreviewWheel(Sender:TObject; Shift:TShiftState; WheelDelta:Integer; MousePos:TPoint; var Handled:Boolean);
 procedure ScheduleRender;
 procedure AutomaticCalculationChanged(Sender:TObject);
 procedure UpdateEditorRegions(Sender:TObject);
 procedure EditorLineMarkup(Sender:TObject; Line:Integer; var Special:Boolean; Markup:TSynSelectedColor);
 procedure SetEditorZoom(Value:Integer);
 procedure EditorZoomClick(Sender:TObject);
 procedure EditorZoomSelected(Sender:TObject);
 procedure EditorZoomKey(Sender:TObject; var Key:Word; Shift:TShiftState);
 procedure PageChoiceChanged(Sender:TObject);
 procedure PageNavigate(Sender:TObject);
 procedure UpdatePageControls;
 procedure ClearPreview;
 procedure SwitchTheme(Sender:TObject);
 procedure EditorOptionsChanged(Sender:TObject);
 procedure FoldSettings(Sender:TObject);
 procedure EditorWheel(Sender:TObject; Shift:TShiftState; WheelDelta:Integer; MousePos:TPoint; var Handled:Boolean);
 procedure PreviewZoomClick(Sender:TObject);
 procedure PreviewZoomSelected(Sender:TObject);
 procedure PreviewZoomKey(Sender:TObject; var Key:Word; Shift:TShiftState);
 procedure PreviewResized(Sender:TObject);
 procedure FinishPreviewResize(Sender:TObject);
 procedure DecimalPlacesChanged(Sender:TObject);
 procedure SyncDecimalPlaces;
 procedure ApplyPreviewZoom;
 procedure ApplySystem;
 procedure FormVisibility(Sender:TObject; Form:TCustomForm);
 procedure Shortcut(Sender:TObject; var Key:Word; Shift:TShiftState);
 procedure HelpClick(Sender:TObject);
 procedure AboutClick(Sender:TObject);
 procedure ExitClick(Sender:TObject);
 procedure MetadataClick(Sender:TObject);
 procedure DocumentOptionsClick(Sender:TObject);
 procedure PasteImageClick(Sender:TObject);
 procedure FileActionRequested(Sender:TObject; const Path,ActionName:string);
 procedure ImageSizeClick(Sender:TObject);
 procedure PlotSettingsClick(Sender:TObject);
 procedure PlotEditorApplied(Sender:TObject);
 procedure TableClick(Sender:TObject);
 procedure SidebarResized(Sender:TObject);
 procedure InsertCatalogFunction(Sender:TObject; Entry:TFunctionEntry);
 procedure AddUserFunction(Sender:TObject);
 procedure ScanFiles;
 procedure OpenFile(const F:string);
 procedure FileRequested(Sender:TObject; const Path:string);
 procedure DirectoryRequested(Sender:TObject; const Path:string);
 procedure OptionsChanged(Sender:TObject);
 procedure Changed(Sender:TObject);
 procedure SaveClick(Sender:TObject);
 procedure SaveAsClick(Sender:TObject);
 procedure NewClick(Sender:TObject);
 procedure SizeHeader(Sender:TObject);
 procedure DarkPageChanged(Sender:TObject);
 procedure LayoutPanes(Sender:TObject);
 procedure ToggleFullScreen(Sender:TObject);
 procedure BuildFoldersMenu(Sender:TObject);
 procedure SelectFolder(Sender:TObject);
 procedure AddFavorite(Sender:TObject);
 procedure GoToError(Sender:TObject);
 procedure MarkError(const Diagnostic:string);
 procedure FolderClick(Sender:TObject);
 procedure RenderClick(Sender:TObject);
 procedure ExportClick(Sender:TObject);
 procedure OfficeExportDone(Sender:TObject);
 procedure Tick(Sender:TObject);
 procedure RenderDone(Sender:TObject);
 procedure Closing(Sender:TObject; var CanClose:Boolean);
 function MayLeave:Boolean;
 public
 procedure PasteImage(Picture:TPicture=nil);
 constructor Create(AOwner:TComponent); override;
 destructor Destroy; override;
 end;
implementation
{$R ../assets/tramemath.res}
uses SystemSettings,InterfaceText,LCLProc,CalcSyntax,Qt5,QtObjects,QtTheme,UIIcons,Math, CalcMetadata, MetadataDialog, DocumentOptions, OptionsDialog, ClipboardImages, ImageSyntax, ImageSizeDialog, Buttons,PlotEditorDialog, TableSyntax,TableDialog,WorkspaceFiles,CalculationFiles, ImportFileDialog, AppPaths, LCLIntf,OfficeExport,AboutDialog;
constructor TPreviewPage.Create(AOwner:TComponent);
begin inherited; Picture:=TPicture.Create end;
destructor TPreviewPage.Destroy;
begin Picture.Free; inherited end;
procedure TPreviewPage.Paint;
var Painter:QPainterH;
begin
 Canvas.Brush.Color:=clWhite; Canvas.FillRect(ClientRect);
 if Picture.Graphic<>nil then Canvas.StretchDraw(ClientRect,Picture.Graphic)
 else begin Canvas.Font.Color:=clGray; Canvas.TextOut(14,14,'Rendering page '+IntToStr(Tag)+'…') end;
 // Difference with opaque white inverts RGB on screen, leaving the cached raster intact.
 if DarkPage then begin
  Painter:=TQtDeviceContext(Canvas.Handle).Widget;
  QPainter_save(Painter);
  try
   QPainter_setCompositionMode(Painter,QPainterCompositionMode_Difference);
   QPainter_fillRect(Painter,0,0,Width,Height,Qtwhite);
  finally QPainter_restore(Painter) end;
 end;
end;
procedure TRenderJob.Execute;
var PDF:TPDFPreview; I,N:Integer; SourceText,Path:string;
begin
 try
 if not RasterOnly then begin
 RenderLanguage:=Language; SourceText:=BuildDocument(Source,FileName,ShowValues);
 Compiler.Compile(TypstPath,SourceText,FileName,OutDir,Self); PDFPath:=OutDir+'document.pdf';
 end;
 PDF:=TPDFPreview.Create(PDFPath);
 try
 PageSizes:=PDF.Sizes;
 if not RasterOnly then begin
 N:=EnsureRange(InitialPage,1,Max(1,Length(PageSizes))); SetLength(Pages,0);
 for I:=Max(1,N-1) to Min(Length(PageSizes),N+1) do begin SetLength(Pages,Length(Pages)+1); Pages[High(Pages)]:=I end;
 end;
 for I:=0 to High(Pages) do begin
 if Terminated then Exit;
 Path:=OutDir+'page-'+IntToStr(DPI)+'-'+IntToStr(Pages[I])+'.png';
 if not FileExists(Path) then PDF.RenderPage(Pages[I],DPI,Path);
 end;
 finally PDF.Free end;
 except on E:Exception do ErrorText:=E.Message end;
end;
procedure TOfficeExportJob.Execute;
begin
 RenderLanguage:=Language; try ExportOfficeDocument(Source,SourceFile,Destination,PandocPath,ShowValues,Self)
 except on E:Exception do ErrorText:=E.Message end;
end;
constructor TCalcForm.Create(AOwner:TComponent);
var OptionIndex:Integer; EditorBar,ZoomBar,ClosingCommands:TFlowPanel; ButtonParent:TWinControl; PreviewPane,PageBar:TPanel; Divider:TBevel; ExportItem:TMenuItem; InitialFile:string; ZoomButton:TButton; BarLabel:TLabel; Split:TSplitter; B:TDarkCommand;
 procedure Button(const CaptionText:string; Kind:Integer; Handler:TNotifyEvent; const Tip:string);
 begin
 B:=TDarkCommand.Create(Self); B.Parent:=ButtonParent; B.SetBounds(0,0,Max(54,Canvas.TextWidth(CaptionText)+14),Max(52,Canvas.TextHeight(CaptionText)+36)); B.CaptionBelow:=True; B.Caption:=CaptionText; B.SetIcon(Kind); B.OnClick:=Handler; B.Hint:=Tip; B.ShowHint:=True; B.AccessibleName:=CaptionText;
 B.BorderSpacing.Around:=2;
 end;
 procedure Separator;
 begin Divider:=TBevel.Create(Self); Divider.Parent:=Toolbar; Divider.SetBounds(0,0,2,30); Divider.Shape:=bsLeftLine; Divider.BorderSpacing.Left:=5; Divider.BorderSpacing.Right:=5; Divider.BorderSpacing.Top:=5 end;
 procedure ClearPanelCaptions(Control:TControl);
 var I:Integer;
 begin
 if (Control is TCustomPanel) then TCustomPanel(Control).Caption:='';
 if Control is TWinControl then for I:=0 to TWinControl(Control).ControlCount-1 do ClearPanelCaptions(TWinControl(Control).Controls[I]);
 end;
begin
 inherited CreateNew(AOwner); Icon.Assign(Application.Icon); Caption:='TRAME Math — Calculation workspace'; Width:=1440; Height:=900; Position:=poScreenCenter; Constraints.MinWidth:=1200; Constraints.MinHeight:=600; Color:=clBtnFace; Font.Color:=clWindowText; Font.Name:='DejaVu Sans'; Font.Size:=10;
 Canvas.Font.Assign(Font);
 HeaderPanel:=TPanel.Create(Self); HeaderPanel.Parent:=Self; HeaderPanel.Align:=alTop;
 HeaderPanel.BevelOuter:=bvNone; HeaderPanel.Height:=100;
 Toolbar:=TFlowPanel.Create(Self); Toolbar.Name:='MainToolbar'; Toolbar.Parent:=HeaderPanel; Toolbar.Align:=alTop; Toolbar.Height:=48; Toolbar.AutoSize:=True; Toolbar.AutoWrap:=True; Toolbar.BevelOuter:=bvNone; Toolbar.Color:=clBtnFace;
 Toolbar.BorderSpacing.Left:=6; Toolbar.BorderSpacing.Right:=6; Toolbar.BorderSpacing.Top:=3;
 ButtonParent:=Toolbar;
 FolderMenu:=TPopupMenu.Create(Self); FolderMenu.Name:='FoldersMenu'; FolderMenu.OnPopup:=@BuildFoldersMenu;
 Button('Folders',0,@FolderClick,'Open a recent, favorite or other folder'); B.Name:='FoldersButton'; Button('New .calc',1,@NewClick,'Create a calculation in the workspace'); Button('Options',21,@DocumentOptionsClick,'Configure page margins, headers, footers and document fonts'); Button('Save',2,@SaveClick,'Save the current calculation (Ctrl+S)'); Button('Save as…',20,@SaveAsClick,'Save under another name or folder with associated images (Ctrl+Shift+S)'); Separator;
 Button('Paste Image',18,@PasteImageClick,'Save a clipboard image and insert its reference'); Button('Image',17,@ImageSizeClick,'Edit the image filename, description, width and position'); Button('Plot Editor',8,@PlotSettingsClick,'Create or edit 2D plots using worksheet data and functions'); Separator;
 Button('Table',19,@TableClick,'Create or edit the Markdown table nearest the cursor');
 Button('Render',3,@RenderClick,'Recalculate and update the preview (Ctrl+Enter)'); Button('Export…',4,@ExportClick,'Export PDF, Word DOCX, OpenDocument ODT or Octave .m'); ExportButton:=B;
 ExportMenu:=TPopupMenu.Create(Self); ExportMenu.Name:='ExportFormats';
 for OptionIndex:=0 to 5 do begin ExportItem:=TMenuItem.Create(ExportMenu); ExportItem.Tag:=OptionIndex; case OptionIndex of 0:ExportItem.Caption:='PDF…'; 1:ExportItem.Caption:='Word (DOCX)…'; 2:ExportItem.Caption:='OpenDocument (ODT)…'; 3:ExportItem.Caption:='Octave (.m)…'; 4:ExportItem.Caption:='Data (CSV)…'; 5:ExportItem.Caption:='Data (TSV)…' end; ExportItem.OnClick:=@ExportClick; ExportMenu.Items.Add(ExportItem) end; Separator;
 Button('Full Screen',25,@ToggleFullScreen,'Toggle full screen (F11). Press Esc to return.'); B.Name:='FullScreenButton';
 ClosingCommands:=TFlowPanel.Create(Self); ClosingCommands.Parent:=Toolbar; ClosingCommands.AutoWrap:=False; ClosingCommands.AutoSize:=False; ClosingCommands.BevelOuter:=bvNone; ClosingCommands.Caption:=''; ClosingCommands.Height:=B.Height+4;
 ButtonParent:=ClosingCommands;
 Button('Help',9,@HelpClick,'Open the offline tutorial (F1)'); Button('About',22,@AboutClick,'About TRAME Math, its author, source code and third-party credits'); B.Name:='AboutButton'; Button('Close',5,@ExitClick,'Close TRAME Math'); B.Name:='ExitCommand';
 ClosingCommands.Width:=ClosingCommands.Controls[0].Width+ClosingCommands.Controls[1].Width+ClosingCommands.Controls[2].Width+12;
 Status:=TLabel.Create(Self); Status.Name:='StatusMessage'; Status.OnClick:=@GoToError; Status.Parent:=Self; Status.Align:=alBottom; Status.AutoSize:=False; Status.Height:=42; Status.BorderSpacing.Left:=8; Status.BorderSpacing.Right:=8; Status.BorderSpacing.Top:=4; Status.WordWrap:=True; Status.Caption:=UIString('Ready'); Status.Color:=clBtnFace; Status.Transparent:=False;
 WorkspaceBody:=TPanel.Create(Self); WorkspaceBody.Parent:=Self; WorkspaceBody.Align:=alClient; WorkspaceBody.BevelOuter:=bvNone; WorkspaceBody.Color:=clBtnFace;
 LeftPane:=TPanel.Create(Self); LeftPane.Name:='WorkspacePane'; LeftPane.Parent:=WorkspaceBody; LeftPane.Align:=alLeft; LeftPane.Width:=250; LeftPane.Left:=0; LeftPane.BevelOuter:=bvNone; LeftPane.Color:=clBtnFace;
 FolderLabel:=TLabel.Create(Self); FolderLabel.Parent:=LeftPane; FolderLabel.Align:=alTop; FolderLabel.AutoSize:=False; FolderLabel.Height:=65; FolderLabel.WordWrap:=True;
 Browser:=TWorkspaceBrowser.Create(Self); Browser.FavoriteButton.OnClick:=@AddFavorite; Browser.Parent:=LeftPane; Browser.Align:=alTop; Browser.Height:=320; Browser.Constraints.MinHeight:=120;
 Split:=TSplitter.Create(Self); Split.Name:='LibrarySplitter'; Split.Parent:=LeftPane; Split.Align:=alTop; Split.Top:=320; Split.Height:=6; Split.MinSize:=120; Split.ResizeStyle:=rsLine; Split.AutoSnap:=False; Split.Color:=$E2E2E2;
 FunctionPanel:=TFunctionBrowser.Create(Self); FunctionPanel.Parent:=LeftPane; FunctionPanel.Align:=alClient; FunctionPanel.OnInsert:=@InsertCatalogFunction; FunctionPanel.OnAdd:=@AddUserFunction; FunctionPanel.OnOpen:=@OpenCatalogFunction; LeftPane.OnResize:=@SidebarResized;
 Browser.OnFileAction:=@FileActionRequested; Browser.OnOpenFile:=@FileRequested; Browser.OnDirectoryRequest:=@DirectoryRequested;
 Split:=TSplitter.Create(Self); Split.Parent:=WorkspaceBody; Split.Align:=alLeft; SideSplit:=Split; Split.Left:=250; Split.Color:=$E2E2E2; Split.Width:=6; Split.MinSize:=250; Split.ResizeStyle:=rsLine; Split.AutoSnap:=False;
 EditorPane:=TPanel.Create(Self); EditorPane.Name:='SourcePane'; EditorPane.Parent:=WorkspaceBody; EditorPane.Align:=alLeft; EditorPane.Left:=258; EditorPane.Width:=500; EditorPane.BevelOuter:=bvNone; EditorPane.Constraints.MinWidth:=320;
 EditorBar:=TFlowPanel.Create(Self); EditorBar.AutoWrap:=True; EditorBar.AutoSize:=True; EditorBar.BorderSpacing.Top:=2; EditorBar.BorderSpacing.Bottom:=2; EditorBar.Parent:=EditorPane; EditorBar.Align:=alTop; EditorBar.Height:=36; EditorBar.BevelOuter:=bvNone;
 EditorBar.Name:='EditorToolbar';
 ZoomButton:=TButton.Create(Self); ZoomButton.Name:='EditorZoomOut'; ZoomButton.Parent:=EditorBar; ZoomButton.SetBounds(90,3,24,29); ZoomButton.Caption:='−'; ZoomButton.Tag:=-1; ZoomButton.OnClick:=@EditorZoomClick; ZoomButton.ShowHint:=True; ZoomButton.Hint:='Editor font: '+ZoomButton.Caption;
 EditorZoomCombo:=TComboBox.Create(Self); EditorZoomCombo.Name:='EditorZoom'; EditorZoomCombo.Parent:=EditorBar; EditorZoomCombo.SetBounds(124,4,62,29); EditorZoomCombo.Items.CommaText:='6pt,8pt,9pt,10pt,11pt,12pt,14pt,16pt,20pt,24pt,32pt,40pt'; EditorZoomCombo.Text:='11 pt'; EditorZoomCombo.OnSelect:=@EditorZoomSelected; EditorZoomCombo.OnKeyDown:=@EditorZoomKey;
 ZoomButton:=TButton.Create(Self); ZoomButton.Name:='EditorZoomIn'; ZoomButton.Parent:=EditorBar; ZoomButton.SetBounds(204,3,24,29); ZoomButton.Caption:='+'; ZoomButton.Tag:=1; ZoomButton.OnClick:=@EditorZoomClick; ZoomButton.ShowHint:=True; ZoomButton.Hint:='Editor font: '+ZoomButton.Caption;
 ZoomButton:=TButton.Create(Self); ZoomButton.Name:='EditorZoomReset'; ZoomButton.Parent:=EditorBar; ZoomButton.SetBounds(240,3,28,29); ZoomButton.Caption:='↺'; ZoomButton.AccessibleName:='Reset editor zoom'; ZoomButton.Tag:=0; ZoomButton.OnClick:=@EditorZoomClick; ZoomButton.ShowHint:=True; ZoomButton.Hint:='Reset editor zoom';
 EditorZoomCombo.Hint:='Ctrl+wheel to zoom'; EditorZoomCombo.ShowHint:=True;
 Editor:=TSynEdit.Create(Self); Editor.Parent:=EditorPane; Editor.Align:=alClient; Editor.Color:=clWindow; Editor.Font.Color:=clWindowText; Editor.ScrollBars:=ssBoth;  Editor.Font.Name:='DejaVu Sans Mono'; Editor.Font.Size:=11; Editor.OnChange:=@Changed; Editor.OnMouseWheel:=@EditorWheel; Editor.Gutter.Visible:=True; Editor.Hint:='Calculation source · Ctrl+M inserts a math field · Ctrl+S saves · Ctrl+Enter renders · Ctrl+wheel changes font size'; Editor.ShowHint:=True;
 Syntax:=TCalcHighlighter.Create(Self); Editor.Highlighter:=Syntax;
 Regions:=TCalcRegions.Create; Editor.OnSpecialLineMarkup:=@EditorLineMarkup;
 RegionTimer:=TTimer.Create(Self); RegionTimer.Enabled:=False; RegionTimer.Interval:=120; RegionTimer.OnTimer:=@UpdateEditorRegions;
 Split:=TSplitter.Create(Self); Split.Parent:=WorkspaceBody; Split.Align:=alLeft; PaneSplit:=Split; Split.Left:=765; Split.Color:=$E2E2E2; Split.Width:=6; Split.MinSize:=250; Split.ResizeStyle:=rsLine; Split.AutoSnap:=False;
 PreviewPane:=TPanel.Create(Self); PreviewPane.Parent:=WorkspaceBody; PreviewPane.Align:=alClient; PreviewPane.BevelOuter:=bvNone;
 ZoomBar:=TFlowPanel.Create(Self); ZoomBar.Name:='PreviewToolbar'; ZoomBar.Parent:=PreviewPane; ZoomBar.Align:=alTop; ZoomBar.Height:=36; ZoomBar.AutoSize:=True; ZoomBar.AutoWrap:=True; ZoomBar.BevelOuter:=bvNone;
 ZoomButton:=TButton.Create(Self); ZoomButton.Parent:=ZoomBar; ZoomButton.SetBounds(4,3,32,29); ZoomButton.Name:='PreviewZoomOut'; ZoomButton.Caption:='−'; ZoomButton.Tag:=-1; ZoomButton.OnClick:=@PreviewZoomClick; ZoomButton.ShowHint:=True; ZoomButton.Hint:=ZoomButton.Caption;
 ZoomCombo:=TComboBox.Create(Self); ZoomCombo.Name:='PreviewZoom'; ZoomCombo.Parent:=ZoomBar; ZoomCombo.SetBounds(40,4,86,29); ZoomCombo.Items.CommaText:='25%,50%,75%,100%,125%,150%,200%,300%,400%'; ZoomCombo.Text:='100%'; ZoomCombo.OnSelect:=@PreviewZoomSelected; ZoomCombo.OnKeyDown:=@PreviewZoomKey; ZoomCombo.Hint:='Preview magnification: 10% to 500%'; ZoomCombo.ShowHint:=True;
 ZoomButton:=TButton.Create(Self); ZoomButton.Parent:=ZoomBar; ZoomButton.SetBounds(130,3,32,29); ZoomButton.Name:='PreviewZoomIn'; ZoomButton.Caption:='+'; ZoomButton.Tag:=1; ZoomButton.OnClick:=@PreviewZoomClick; ZoomButton.ShowHint:=True; ZoomButton.Hint:=ZoomButton.Caption;
 ZoomButton:=TButton.Create(Self); ZoomButton.Parent:=ZoomBar; ZoomButton.SetBounds(170,3,94,29); ZoomButton.Caption:='Fit Width'; ZoomButton.Tag:=2; ZoomButton.OnClick:=@PreviewZoomClick; ZoomButton.ShowHint:=True; ZoomButton.Hint:=ZoomButton.Caption;
 ZoomButton:=TButton.Create(Self); ZoomButton.Parent:=ZoomBar; ZoomButton.SetBounds(270,3,94,29); ZoomButton.Caption:='Fit Page'; ZoomButton.Tag:=3; ZoomButton.OnClick:=@PreviewZoomClick; ZoomButton.ShowHint:=True; ZoomButton.Hint:=ZoomButton.Caption;
 OrientationCombo:=TComboBox.Create(Self); OrientationCombo.Name:='PageOrientation'; OrientationCombo.Parent:=ZoomBar; OrientationCombo.SetBounds(370,4,118,29); OrientationCombo.Style:=csDropDownList;
 OrientationCombo.Items.Add('Portrait'); OrientationCombo.Items.Add('Landscape'); OrientationCombo.ItemIndex:=0;
 OrientationCombo.Hint:='Page orientation for this document, its preview and exported PDF'; OrientationCombo.ShowHint:=True; OrientationCombo.OnChange:=@OrientationChanged;
 QualityCombo:=TComboBox.Create(Self); QualityCombo.Name:='PreviewQuality'; QualityCombo.Parent:=ZoomBar; QualityCombo.Style:=csDropDownList; QualityCombo.SetBounds(495,4,155,29); QualityCombo.Items.Add('Draft (72 dpi)'); QualityCombo.Items.Add('Standard (96 dpi)'); QualityCombo.Items.Add('High (144 dpi)'); QualityCombo.ItemIndex:=1; QualityCombo.Hint:='Preview quality only. Exported PDF remains vector quality.'; QualityCombo.ShowHint:=True; QualityCombo.OnChange:=@QualityChanged;
 for OptionIndex:=0 to ZoomBar.ControlCount-1 do ZoomBar.Controls[OptionIndex].BorderSpacing.Around:=3;
 RequestedPage:=1;
 PageBar:=TPanel.Create(Self); PageBar.Parent:=PreviewPane; PageBar.Align:=alTop; PageBar.Top:=36; PageBar.Height:=36; PageBar.BevelOuter:=bvNone;
 SinglePageCheck:=TCheckBox.Create(Self); SinglePageCheck.Name:='SinglePage'; SinglePageCheck.Parent:=PageBar; SinglePageCheck.SetBounds(6,6,112,24); SinglePageCheck.Caption:='Single page'; SinglePageCheck.OnChange:=@PageChoiceChanged; SinglePageCheck.Hint:='Show only the requested page and keep it selected after rendering'; SinglePageCheck.ShowHint:=True;
 PreviousPageButton:=TButton.Create(Self); PreviousPageButton.Name:='PreviousPage'; PreviousPageButton.Parent:=PageBar; PreviousPageButton.SetBounds(120,3,28,29); PreviousPageButton.Caption:='‹'; PreviousPageButton.Tag:=-1; PreviousPageButton.OnClick:=@PageNavigate; PreviousPageButton.Hint:='Previous preview page'; PreviousPageButton.ShowHint:=True;
 BarLabel:=TLabel.Create(Self); BarLabel.Parent:=PageBar; BarLabel.SetBounds(154,10,54,20); BarLabel.Name:='PreviewPageLabel'; BarLabel.Caption:='Page';
 PageSelect:=TSpinEdit.Create(Self); PageSelect.Name:='PreviewPage'; PageSelect.Parent:=PageBar; PageSelect.SetBounds(210,4,60,29); PageSelect.MinValue:=1; PageSelect.MaxValue:=10000; PageSelect.Value:=1; PageSelect.OnChange:=@PageChoiceChanged; PageSelect.Hint:='Requested page; retained when the document is recalculated'; PageSelect.ShowHint:=True;
 NextPageButton:=TButton.Create(Self); NextPageButton.Name:='NextPage'; NextPageButton.Parent:=PageBar; NextPageButton.SetBounds(274,3,28,29); NextPageButton.Caption:='›'; NextPageButton.Tag:=1; NextPageButton.OnClick:=@PageNavigate; NextPageButton.Hint:='Next preview page'; NextPageButton.ShowHint:=True;
 PageCountLabel:=TLabel.Create(Self); PageCountLabel.Parent:=PageBar; PageCountLabel.SetBounds(310,10,65,20); PageCountLabel.Caption:='of 0'; PageCountLabel.ShowHint:=True;
 ZoomMode:=pzWidth; PreviewZoom:=100; UpdatePageControls;
 DarkPageCheck:=TCheckBox.Create(Self); DarkPageCheck.Name:='DarkPage'; DarkPageCheck.Parent:=PageBar;
 DarkPageCheck.SetBounds(380,6,115,24); DarkPageCheck.Caption:='Dark page'; DarkPageCheck.OnChange:=@DarkPageChanged;
 Preview:=TScrollBox.Create(Self); Preview.Parent:=PreviewPane; Preview.Align:=alClient; Preview.Color:=$DFE5E9; Preview.BorderStyle:=bsNone; Preview.OnResize:=@PreviewResized; Preview.OnMouseWheel:=@PreviewWheel;
 Preview.Hint:='Ctrl+wheel changes preview zoom · Ctrl+Up / Ctrl+Down changes the preview page'; Preview.ShowHint:=True;
 ResizeTimer:=TTimer.Create(Self); ResizeTimer.Enabled:=False; ResizeTimer.Interval:=80; ResizeTimer.OnTimer:=@FinishPreviewResize;
 Compiler:=TPreviewCompiler.Create;
 RasterTimer:=TTimer.Create(Self); RasterTimer.Interval:=90; RasterTimer.OnTimer:=@LoadVisiblePages;
 Timer:=TTimer.Create(Self); Timer.Enabled:=False; Timer.Interval:=700; Timer.OnTimer:=@Tick;
 OptionsPanel:=TPanel.Create(Self); OptionsPanel.Name:='MainOptions'; OptionsPanel.Parent:=HeaderPanel; OptionsPanel.Align:=alBottom; OptionsPanel.Height:=36; OptionsPanel.BevelOuter:=bvNone;
 Toolbar.OnResize:=@SizeHeader; SizeHeader(nil);
 SubstituteCheck:=TCheckBox.Create(Self); SubstituteCheck.Parent:=OptionsPanel; SubstituteCheck.SetBounds(12,5,125,24);
 SubstituteCheck.Caption:='Substitution'; SubstituteCheck.Checked:=True; SubstituteCheck.OnChange:=@OptionsChanged;
 SideCheck:=TCheckBox.Create(Self); SideCheck.Parent:=EditorBar; SideCheck.Name:='SidePanel'; SideCheck.Caption:='Side panel'; SideCheck.Checked:=True;
 SideCheck.OnChange:=@LayoutPanes;
 LineNumbersCheck:=TCheckBox.Create(Self); LineNumbersCheck.Parent:=EditorBar; LineNumbersCheck.Name:='LineNumbers'; LineNumbersCheck.SetBounds(440,5,115,24); LineNumbersCheck.Caption:='Line numbers'; LineNumbersCheck.Checked:=True; LineNumbersCheck.OnChange:=@EditorOptionsChanged;
 AutocompleteCheck:=TCheckBox.Create(Self); AutocompleteCheck.Parent:=EditorBar;
 AutocompleteCheck.Caption:='Autocomplete'; AutocompleteCheck.Name:='Autocomplete';
 Completion:=TCalcCompletion.CreateFor(Self,Editor,AutocompleteCheck,FunctionPanel.Functions);
 DarkEditorCheck:=TCheckBox.Create(Self); DarkEditorCheck.Parent:=OptionsPanel; DarkEditorCheck.SetBounds(390,5,112,24); DarkEditorCheck.Caption:='Dark mode'; DarkEditorCheck.Name:='DarkMode';
 ThemeIcon:=TImage.Create(Self); ThemeIcon.Parent:=OptionsPanel; ThemeIcon.SetBounds(505,6,21,21);
 ThemeIcon.Hint:='Switch application theme'; ThemeIcon.ShowHint:=True; ThemeIcon.Cursor:=crHandPoint;
 ThemeIcon.OnClick:=@SwitchTheme; DarkEditorCheck.OnChange:=@EditorOptionsChanged;
 BarLabel:=TLabel.Create(Self); BarLabel.Parent:=OptionsPanel; BarLabel.SetBounds(560,9,74,20); BarLabel.Name:='DecimalsLabel'; BarLabel.Caption:='Decimals';
 DecimalCombo:=TComboBox.Create(Self); DecimalCombo.Name:='ResultDecimals'; DecimalCombo.Parent:=OptionsPanel; DecimalCombo.SetBounds(640,3,85,28); DecimalCombo.Style:=csDropDownList;
 DecimalCombo.Items.Add('Auto'); for OptionIndex:=0 to 12 do DecimalCombo.Items.Add(IntToStr(OptionIndex)); DecimalCombo.ItemIndex:=0;
 DecimalCombo.Hint:='Displayed decimal places (0–12). Stored in this document; calculations keep full precision.'; DecimalCombo.ShowHint:=True; DecimalCombo.OnChange:=@DecimalPlacesChanged;
 AutoRenderCheck:=TCheckBox.Create(Self); AutoRenderCheck.Name:='AutomaticCalculation'; AutoRenderCheck.Parent:=OptionsPanel;
 AutoRenderCheck.SetBounds(760,5,205,24); AutoRenderCheck.Caption:='Auto calculate / render'; AutoRenderCheck.Checked:=True;
 AutoRenderCheck.Hint:='Automatically recalculate and render after edits. When disabled, use the Render command.'; AutoRenderCheck.ShowHint:=True; AutoRenderCheck.OnChange:=@AutomaticCalculationChanged;
 HideSettingsCheck:=TCheckBox.Create(Self); HideSettingsCheck.Parent:=OptionsPanel; HideSettingsCheck.SetBounds(150,5,235,24); HideSettingsCheck.Caption:='Hide document settings'; HideSettingsCheck.Name:='HideDocumentSettings'; HideSettingsCheck.Hint:='Collapse the front matter without changing, removing or excluding it from saves and rendering.'; HideSettingsCheck.ShowHint:=True; HideSettingsCheck.OnChange:=@FoldSettings;
 for OptionIndex:=0 to EditorBar.ControlCount-1 do EditorBar.Controls[OptionIndex].BorderSpacing.Around:=1;
 WorkspaceBody.OnResize:=@LayoutPanes;
 ClearPanelCaptions(Self);
 OnCloseQuery:=@Closing; KeyPreview:=True; OnKeyDown:=@Shortcut;
 RestoreProgramState; ApplySystem; Screen.AddHandlerFormVisibleChanged(@FormVisibility); InitialFile:=''; Workspace:='';
 if ParamCount>0 then begin
 if DirectoryExists(ParamStr(1)) then Workspace:=ExpandFileName(ParamStr(1))
 else if FileExists(ParamStr(1)) and (LowerCase(ExtractFileExt(ParamStr(1)))='.calc') then begin InitialFile:=ExpandFileName(ParamStr(1)); Workspace:=ExtractFilePath(InitialFile) end;
 end;
 if (Workspace='') and DirectoryExists(SavedState.Workspace) then Workspace:=SavedState.Workspace;
 if (InitialFile='') and (ParamCount=0) and FileExists(SavedState.CurrentFile) and (LowerCase(ExtractFileExt(SavedState.CurrentFile))='.calc') then InitialFile:=SavedState.CurrentFile;
 if Workspace='' then Workspace:=DefaultWorkspace;
 Workspace:=IncludeTrailingPathDelimiter(Workspace); ScanFiles;
 if InitialFile<>'' then OpenFile(InitialFile) else if Browser.FirstCalcFile<>'' then OpenFile(Browser.FirstCalcFile);
 if CurrentFile=SavedState.CurrentFile then begin RequestedPage:=SavedState.Page; Editor.LogicalCaretXY:=Point(SavedState.CaretX,Min(SavedState.CaretY,Max(1,Editor.Lines.Count))); Editor.TopLine:=SavedState.TopLine; UpdatePageControls end;
 // Restoring a caret inside the front matter can reopen its fold.
 FoldSettings(nil);
end;
destructor TCalcForm.Destroy;
begin Screen.RemoveHandlerFormVisibleChanged(@FormVisibility); FreeAndNil(Completion); if Assigned(OfficeJob) then begin OfficeJob.OnTerminate:=nil; OfficeJob.FreeOnTerminate:=False; OfficeJob.Terminate; OfficeJob.WaitFor; FreeAndNil(OfficeJob) end; if Assigned(Job) then begin Job.OnTerminate:=nil; Job.FreeOnTerminate:=False; Job.Terminate; Job.WaitFor; FreeAndNil(Job) end; FreeAndNil(Compiler); if LastPreviewDir<>'' then DeleteDirectory(LastPreviewDir,False); FreeAndNil(Regions); inherited end;
procedure TCalcForm.ScheduleRender;
begin Timer.Enabled:=False; Timer.Enabled:=AutoRenderCheck.Checked and (CurrentFile<>'') end;
procedure TCalcForm.AutomaticCalculationChanged(Sender:TObject);
begin
 ScheduleRender;
 if not AutoRenderCheck.Checked then Status.Caption:=UIString('Automatic calculation disabled')+' — '+UIString('Render')
 else if CurrentFile<>'' then Status.Caption:=UIString('Automatic calculation enabled — waiting for preview');
end;
procedure TCalcForm.UpdateEditorRegions(Sender:TObject);
begin RegionTimer.Enabled:=False; Regions.Update(Editor.Lines); if (HideSettingsCheck<>nil) and HideSettingsCheck.Checked then FoldSettings(nil); Editor.Invalidate end;
procedure TCalcForm.EditorLineMarkup(Sender:TObject; Line:Integer; var Special:Boolean; Markup:TSynSelectedColor);
begin
 if (Line=ErrorLine) and (ErrorLine>0) then begin
  Special:=True; Markup.Foreground:=clNone;
  if DarkEditorCheck.Checked then Markup.Background:=$35357C else Markup.Background:=$CECEFF;
  Exit
 end;
 if (Regions=nil) or not Regions.IsShaded(Line-1) then Exit;
 Special:=True; Markup.Foreground:=clNone;
 if DarkEditorCheck.Checked then Markup.Background:=$282828 else Markup.Background:=$F0F0F0;
end;
procedure TCalcForm.FoldSettings(Sender:TObject);
var I:Integer; Header:string;
begin
 if not HideSettingsCheck.Checked then begin Editor.UnfoldAll; Exit end;
 if Editor.Lines.Count=0 then Exit; Header:=Trim(Editor.Lines[0]);
 if Copy(Header,1,3)=#$EF#$BB#$BF then Delete(Header,1,3);
 if Header<>'---' then Exit;
 for I:=1 to Editor.Lines.Count-1 do if Trim(Editor.Lines[I])='---' then begin
 // Startup can reach this point before SynEdit's first paint/idle scan.
 // Scan pending changes only, so metadata folds are available immediately.
 Syntax.ScanRanges;
 if Editor.LogicalCaretXY.Y<=I+1 then Editor.LogicalCaretXY:=Point(1,1);
 Editor.FoldAll; Exit;
 end;
end;
procedure TCalcForm.SwitchTheme(Sender:TObject);
begin DarkEditorCheck.Checked:=not DarkEditorCheck.Checked end;
procedure TCalcForm.EditorOptionsChanged(Sender:TObject);
var I:Integer; Dark:Boolean;
begin
 Dark:=DarkEditorCheck.Checked;
 if not ThemeReady or (DarkIcons<>Dark) then begin
  ThemeReady:=True; DarkIcons:=Dark; ApplyPalette(Dark);
  if Dark then begin Preview.Color:=$161311; DrawAppIcon(ThemeIcon.Picture.Bitmap,23,21) end
  else begin Preview.Color:=$DFE5E9; DrawAppIcon(ThemeIcon.Picture.Bitmap,24,21) end;
  for I:=0 to ComponentCount-1 do begin
   if Components[I] is TDarkCommand then TDarkCommand(Components[I]).RefreshIcon;
   if Components[I] is TSplitter then TSplitter(Components[I]).Color:=clBtnShadow;
   if Components[I] is TControl then TControl(Components[I]).Invalidate;
  end;
  Browser.RefreshIcons; FunctionPanel.RefreshIcons;
 end;
 Editor.Gutter.Visible:=LineNumbersCheck.Checked; Syntax.SetDarkMode(DarkEditorCheck.Checked);
 if DarkEditorCheck.Checked then begin Editor.Color:=$251E19; Editor.Font.Color:=$E8E8E8; Editor.Gutter.Color:=$202020; Editor.Gutter.LineNumberPart.MarkupInfo.Background:=$202020; Editor.Gutter.LineNumberPart.MarkupInfoCurrentLine.Background:=$202020; Editor.Gutter.SeparatorPart.MarkupInfo.Background:=$202020; Editor.Gutter.LineNumberPart.MarkupInfo.Foreground:=$B0B0B0 end
 else begin Editor.Color:=clWhite; Editor.Font.Color:=$202020; Editor.Gutter.Color:=clBtnFace; Editor.Gutter.LineNumberPart.MarkupInfo.Background:=clBtnFace; Editor.Gutter.LineNumberPart.MarkupInfoCurrentLine.Background:=clBtnFace; Editor.Gutter.SeparatorPart.MarkupInfo.Background:=clBtnFace; Editor.Gutter.LineNumberPart.MarkupInfo.Foreground:=$606060 end;
 Editor.Invalidate;
end;
procedure TCalcForm.SetEditorZoom(Value:Integer);
begin
 Editor.Font.Size:=EnsureRange(Value,6,40); EditorZoomCombo.Text:=IntToStr(Editor.Font.Size)+'pt';
end;
procedure TCalcForm.EditorZoomClick(Sender:TObject);
begin if TControl(Sender).Tag=0 then SetEditorZoom(11) else SetEditorZoom(Editor.Font.Size+TControl(Sender).Tag) end;
procedure TCalcForm.EditorZoomSelected(Sender:TObject);
var Value:Integer;
begin
 if not TryStrToInt(Trim(StringReplace(LowerCase(EditorZoomCombo.Text),'pt','',[rfReplaceAll])),Value) or (Value<6) or (Value>40) then begin
 MessageDlg('Enter an editor font size between 6 pt and 40 pt.',mtInformation,[mbOK],0); SetEditorZoom(Editor.Font.Size); Exit end;
 SetEditorZoom(Value);
end;
procedure TCalcForm.EditorZoomKey(Sender:TObject; var Key:Word; Shift:TShiftState);
begin if Key=VK_RETURN then begin EditorZoomSelected(Sender); Key:=0 end end;
procedure TCalcForm.EditorWheel(Sender:TObject; Shift:TShiftState; WheelDelta:Integer; MousePos:TPoint; var Handled:Boolean);
begin
 if not (ssCtrl in Shift) then Exit;
 if WheelDelta>0 then SetEditorZoom(Editor.Font.Size+1) else if WheelDelta<0 then SetEditorZoom(Editor.Font.Size-1);
 Handled:=True;
end;
procedure TCalcForm.UpdatePageControls;
var Actual:Integer;
begin
 UpdatingPageControls:=True;
 try
 PageSelect.Value:=RequestedPage; PageSelect.Enabled:=RenderedPageCount>0;
 Actual:=Min(RequestedPage,RenderedPageCount); PageCountLabel.Caption:=UIString('of')+' '+IntToStr(RenderedPageCount); PageCountLabel.Hint:='Keep the selected page after recalculation';
 if (RenderedPageCount>0) and (RequestedPage>RenderedPageCount) then PageCountLabel.Hint:=PageCountLabel.Caption+' (showing '+IntToStr(Actual)+')';
 PreviousPageButton.Enabled:=(RenderedPageCount>0) and (RequestedPage>1); NextPageButton.Enabled:=RequestedPage<RenderedPageCount;
 finally UpdatingPageControls:=False end;
end;
procedure TCalcForm.PageChoiceChanged(Sender:TObject);
begin
 if UpdatingPageControls then Exit; RequestedPage:=PageSelect.Value; ApplyPreviewZoom;
end;
procedure TCalcForm.PageNavigate(Sender:TObject);
begin PageSelect.Value:=EnsureRange(RequestedPage+TControl(Sender).Tag,1,Max(1,RenderedPageCount)); PageChoiceChanged(PageSelect) end;
procedure TCalcForm.ClearPreview;
begin
 ApplyingZoom:=True; Preview.DisableAutoSizing; Preview.DisableAlign;
 try while Preview.ControlCount>0 do Preview.Controls[0].Free;
 finally Preview.EnableAlign; Preview.EnableAutoSizing; ApplyingZoom:=False end;
 RenderedPageCount:=0; UpdatePageControls;
end;
procedure TCalcForm.PreviewZoomClick(Sender:TObject);
var ZoomAction:Integer;
begin
 ZoomAction:=TControl(Sender).Tag;
 case ZoomAction of
 2:ZoomMode:=pzWidth;
 3:ZoomMode:=pzPage;
 else begin ZoomMode:=pzManual; PreviewZoom:=EnsureRange(PreviewZoom+ZoomAction*10,10.0,500.0) end end;
 Preview.HorzScrollBar.Position:=0; Preview.VertScrollBar.Position:=0; ApplyPreviewZoom;
end;
procedure TCalcForm.PreviewZoomSelected(Sender:TObject);
var Value:Double; F:TFormatSettings;
begin
 F:=DefaultFormatSettings; F.DecimalSeparator:='.';
 if not TryStrToFloat(StringReplace(Trim(ZoomCombo.Text),'%','',[rfReplaceAll]),Value,F) or (Value<10) or (Value>500) then begin
 MessageDlg('Enter a zoom percentage between 10% and 500%.',mtInformation,[mbOK],0); ApplyPreviewZoom; Exit end;
 ZoomMode:=pzManual; PreviewZoom:=Value; ApplyPreviewZoom;
end;
procedure TCalcForm.PreviewZoomKey(Sender:TObject; var Key:Word; Shift:TShiftState);
begin if Key=VK_RETURN then begin PreviewZoomSelected(Sender); Key:=0 end end;
procedure TCalcForm.PreviewWheel(Sender:TObject; Shift:TShiftState; WheelDelta:Integer; MousePos:TPoint; var Handled:Boolean);
var I,OldWidth,OldX,OldY,Steps:Integer; Local:TPoint; Ratio:Double; Reference:TControl;
begin
 if not (ssCtrl in Shift) or (WheelDelta=0) then Exit;
 Handled:=True; Reference:=nil;
 for I:=0 to Preview.ControlCount-1 do if Preview.Controls[I].Visible and (Preview.Controls[I].Width>0) then begin Reference:=Preview.Controls[I]; Break end;
 if Reference=nil then Exit;
 OldWidth:=Reference.Width; OldX:=Preview.HorzScrollBar.Position; OldY:=Preview.VertScrollBar.Position;
 Local:=Preview.ScreenToClient(MousePos); Steps:=Max(1,Abs(WheelDelta) div 120); if WheelDelta<0 then Steps:=-Steps;
 ZoomMode:=pzManual; PreviewZoom:=EnsureRange(PreviewZoom+Steps*10,10.0,500.0); ApplyPreviewZoom;
 Ratio:=Reference.Width/OldWidth;
 Preview.HorzScrollBar.Position:=Max(0,Round((OldX+Local.X)*Ratio-Local.X));
 Preview.VertScrollBar.Position:=Max(0,Round((OldY+Local.Y)*Ratio-Local.Y));
end;
procedure TCalcForm.SyncPageOrientation;
var Value:string;
begin
 try Value:=ReadPageOrientation(Editor.Text) except Exit end;
 UpdatingOrientation:=True;
 try if Value='landscape' then OrientationCombo.ItemIndex:=1 else OrientationCombo.ItemIndex:=0;
 finally UpdatingOrientation:=False end;
end;
procedure TCalcForm.OrientationChanged(Sender:TObject);
const Orientations:array[0..1] of string=('portrait','landscape');
var UpdatedSource:string; Caret:TPoint; TopRow:Integer;
begin
 if UpdatingOrientation or FLoading or (CurrentFile='') or (OrientationCombo.ItemIndex<0) then Exit;
 try
 UpdatedSource:=WithPageOrientation(Editor.Text,Orientations[OrientationCombo.ItemIndex]); Caret:=Editor.LogicalCaretXY; TopRow:=Editor.TopLine;
 Editor.BeginUndoBlock;
 try Editor.SelectAll;
 // SynEdit.Text includes a final line ending outside the editable selection.
 Editor.SelText:=Copy(UpdatedSource,1,Length(UpdatedSource)-Length(LineEnding)); Editor.LogicalCaretXY:=Caret; Editor.TopLine:=TopRow finally Editor.EndUndoBlock end;
 except on E:Exception do begin SyncPageOrientation; MessageDlg('Could not change page orientation: '+E.Message,mtError,[mbOK],0) end end;
end;
procedure TCalcForm.PreviewResized(Sender:TObject);
begin
 if ApplyingZoom or (ResizeTimer=nil) then Exit;
 ResizeTimer.Enabled:=False; ResizeTimer.Enabled:=True;
end;
procedure TCalcForm.FinishPreviewResize(Sender:TObject);
begin ResizeTimer.Enabled:=False; ApplyPreviewZoom end;
procedure TCalcForm.SyncDecimalPlaces;
var Value:Integer;
begin
 if DecimalCombo=nil then Exit;
 try Value:=ReadDecimalPlaces(Editor.Text) except Exit end;
 UpdatingDecimals:=True;
 try DecimalCombo.ItemIndex:=Value+1 finally UpdatingDecimals:=False end;
end;
procedure TCalcForm.DecimalPlacesChanged(Sender:TObject);
var UpdatedSource:string; Caret:TPoint; TopRow:Integer;
begin
 if UpdatingDecimals or FLoading or (DecimalCombo.ItemIndex<0) then Exit;
 try
 UpdatedSource:=WithDecimalPlaces(Editor.Text,DecimalCombo.ItemIndex-1);
 Caret:=Editor.LogicalCaretXY; TopRow:=Editor.TopLine;
 Editor.BeginUndoBlock;
 try Editor.SelectAll;
 // SynEdit.Text includes a final line ending outside the editable selection.
 Editor.SelText:=Copy(UpdatedSource,1,Length(UpdatedSource)-Length(LineEnding)); Editor.LogicalCaretXY:=Caret; Editor.TopLine:=TopRow finally Editor.EndUndoBlock end;
 except on E:Exception do begin SyncDecimalPlaces; MessageDlg('Could not change decimal places: '+E.Message,mtError,[mbOK],0) end end;
end;
procedure TCalcForm.ApplyPreviewZoom;
var I,Y,PageWidth,PageHeight,ActivePage,TargetY,Pass:Integer; Image,Reference:TPreviewPage; Scale:Double;
begin
 if ApplyingZoom or (Preview=nil) then Exit;
 if Preview.ControlCount=0 then begin UpdatePageControls; Exit end;
 ApplyingZoom:=True;
 try
 ActivePage:=EnsureRange(RequestedPage,1,Preview.ControlCount); Reference:=TPreviewPage(Preview.Controls[ActivePage-1]);
 if Reference.PageSize.Width<=0 then Exit;
 Preview.HorzScrollBar.Position:=0; Preview.VertScrollBar.Position:=0; TargetY:=0;
 for Pass:=1 to 2 do begin
 if ZoomMode=pzWidth then Scale:=Max(40,Preview.ClientWidth-40)/Reference.PageSize.Width
 else if ZoomMode=pzPage then Scale:=Min(Max(40,Preview.ClientWidth-40)/Reference.PageSize.Width,Max(40,Preview.ClientHeight-28)/Reference.PageSize.Height)
 else Scale:=PreviewZoom/100*Screen.PixelsPerInch/72;
 if ZoomMode<>pzManual then PreviewZoom:=Scale*72/Screen.PixelsPerInch*100;
 ZoomCombo.Text:=IntToStr(Round(PreviewZoom))+'%'; Y:=12;
 Preview.DisableAutoSizing; Preview.DisableAlign;
 try
 for I:=0 to Preview.ControlCount-1 do begin
 Image:=TPreviewPage(Preview.Controls[I]); Image.Visible:=not SinglePageCheck.Checked or (Image.Tag=ActivePage);
 if not Image.Visible then begin Image.SetBounds(0,0,0,0); Continue end;
 PageWidth:=Max(1,Round(Image.PageSize.Width*Scale)); PageHeight:=Max(1,Round(Image.PageSize.Height*Scale));
 if Image.Tag=ActivePage then TargetY:=Y-12;
 Image.SetBounds(12,Y,PageWidth,PageHeight); Inc(Y,PageHeight+16);
 end;
 finally Preview.EnableAlign; Preview.EnableAutoSizing end;
 end;
 Preview.VertScrollBar.Position:=TargetY; UpdatePageControls;
 finally ApplyingZoom:=False end;
end;
function TCalcForm.EffectiveDPI:Integer;
const Values:array[0..2] of Integer=(72,96,144);
begin Result:=EnsureRange(Round(Values[EnsureRange(QualityCombo.ItemIndex,0,2)]*Max(1,PreviewZoom/100)),36,288) end;
procedure TCalcForm.QualityChanged(Sender:TObject);
begin if not FLoading then begin Status.Caption:=UIString('Preview quality changed — PDF quality is unchanged'); LoadVisiblePages(nil) end end;
procedure TCalcForm.LoadVisiblePages(Sender:TObject);
var I,First,Last,DPI,RasterCount,ViewTop,ViewBottom:Integer; Image:TPreviewPage; Path:string;
begin
 if FLoading or ApplyingZoom or (LastPreviewDir='') or (RenderedPageCount=0) or Assigned(Job) or Timer.Enabled then Exit;
 // Qt keeps page bounds in document coordinates while the viewport scrolls.
 ViewTop:=Preview.VertScrollBar.Position;
 ViewBottom:=ViewTop+Preview.ClientHeight;
 First:=RenderedPageCount; Last:=1;
 for I:=0 to Preview.ControlCount-1 do begin
 Image:=TPreviewPage(Preview.Controls[I]);
 if Image.Visible and (Image.Top<ViewBottom) and (Image.Top+Image.Height>ViewTop) then begin First:=Min(First,I+1); Last:=Max(Last,I+1) end;
 end;
 if First>Last then Exit;
 First:=Max(1,First-1); Last:=Min(RenderedPageCount,Last+1); DPI:=EffectiveDPI; RasterCount:=0;
 // Keep bitmaps near the viewport; retain disk cache for inexpensive revisits.
 for I:=0 to Preview.ControlCount-1 do begin
 Image:=TPreviewPage(Preview.Controls[I]);
 if not Image.Visible or (I+1<First) or (I+1>Last) then begin if Image.Picture.Graphic<>nil then begin Image.Picture.Clear; Image.RasterDPI:=0; Image.Invalidate end; Continue end;
 if Image.RasterDPI=DPI then Continue;
 Path:=LastPreviewDir+'page-'+IntToStr(DPI)+'-'+IntToStr(I+1)+'.png';
 if FileExists(Path) then begin Image.Picture.LoadFromFile(Path); Image.RasterDPI:=DPI; Image.Invalidate; Continue end;
 if Job=nil then begin Job:=TRenderJob.Create(True); Job.FreeOnTerminate:=True; Job.RasterOnly:=True; Job.OutDir:=LastPreviewDir; Job.PDFPath:=LastPreviewDir+'document.pdf'; Job.DPI:=DPI; JobRevision:=Revision; Job.OnTerminate:=@RenderDone end;
 SetLength(Job.Pages,Length(Job.Pages)+1); Job.Pages[High(Job.Pages)]:=I+1; Inc(RasterCount);
 if RasterCount>=12 then Break;
 end;
 if Assigned(Job) then Job.Start;
end;
procedure TCalcForm.RestoreProgramState;
var Area:TRect;
begin
 SavedState:=LoadApplicationState; FLoading:=True;
 try
 Area:=Screen.WorkAreaRect;
 if (SavedState.Left<Screen.DesktopLeft-SavedState.Width+100) or (SavedState.Left>Screen.DesktopLeft+Screen.DesktopWidth-100) or (SavedState.Top<Screen.DesktopTop) or (SavedState.Top>Screen.DesktopTop+Screen.DesktopHeight-100) or (SavedState.Left=-1) then begin SavedState.Left:=Area.Left+Max(0,(Area.Right-Area.Left-SavedState.Width) div 2); SavedState.Top:=Area.Top+Max(0,(Area.Bottom-Area.Top-SavedState.Height) div 2) end;
 Position:=poDesigned; SetBounds(SavedState.Left,SavedState.Top,SavedState.Width,SavedState.Height);
 TPanel(FindComponent('WorkspacePane')).Width:=Min(SavedState.SidebarWidth,Width div 3);
 TPanel(FindComponent('SourcePane')).Width:=Min(SavedState.EditorWidth,Width div 2); Browser.Height:=SavedState.FileTreeHeight;
 AutoRenderCheck.Checked:=SavedState.AutoRender; SubstituteCheck.Checked:=SavedState.Substitution;
 DarkPageCheck.Checked:=SavedState.DarkPage; AutocompleteCheck.Checked:=SavedState.Autocomplete;
 SideCheck.Checked:=SavedState.SidePanel; LayoutPanes(nil);
 LineNumbersCheck.Checked:=SavedState.LineNumbers; DarkEditorCheck.Checked:=SavedState.DarkEditor; HideSettingsCheck.Checked:=SavedState.HideSettings;
 SetEditorZoom(SavedState.EditorSize); EditorOptionsChanged(nil); SinglePageCheck.Checked:=SavedState.SinglePage;
 ZoomMode:=TPreviewZoomMode(SavedState.ZoomMode); PreviewZoom:=SavedState.PreviewZoom; QualityCombo.ItemIndex:=SavedState.Quality;
 if SavedState.Maximized then WindowState:=wsMaximized;
 finally FLoading:=False end;
end;
procedure TCalcForm.SaveProgramState;
var S:TApplicationState; R:TRect;
begin
 S:=SavedState; R:=BoundsRect; if WindowState<>wsNormal then R:=Rect(RestoredLeft,RestoredTop,RestoredLeft+RestoredWidth,RestoredTop+RestoredHeight);
 S.Left:=R.Left; S.Top:=R.Top; S.Width:=R.Right-R.Left; S.Height:=R.Bottom-R.Top; S.Maximized:=WindowState=wsMaximized;
 S.Workspace:=Workspace; S.CurrentFile:=CurrentFile;
 S.SidebarWidth:=TPanel(FindComponent('WorkspacePane')).Width; S.EditorWidth:=TPanel(FindComponent('SourcePane')).Width; S.FileTreeHeight:=Browser.Height;
 S.DarkPage:=DarkPageCheck.Checked; S.Autocomplete:=AutocompleteCheck.Checked;
 S.SidePanel:=SideCheck.Checked;
 if InFullScreen then begin S.EditorWidth:=PreviousWidth; S.Maximized:=PreviousState=wsMaximized end;
 S.AutoRender:=AutoRenderCheck.Checked; S.Substitution:=SubstituteCheck.Checked; S.LineNumbers:=LineNumbersCheck.Checked; S.DarkEditor:=DarkEditorCheck.Checked; S.HideSettings:=HideSettingsCheck.Checked;
 S.EditorSize:=Editor.Font.Size; S.CaretX:=Editor.LogicalCaretXY.X; S.CaretY:=Editor.LogicalCaretXY.Y; S.TopLine:=Editor.TopLine;
 S.SinglePage:=SinglePageCheck.Checked; S.Page:=RequestedPage; S.PreviewZoom:=PreviewZoom; S.ZoomMode:=Ord(ZoomMode); S.Quality:=QualityCombo.ItemIndex;
 SaveApplicationState(S);
end;
procedure TCalcForm.OpenCatalogFunction(Sender:TObject; Entry:TFunctionEntry);
begin
 if (Entry=nil) or not Entry.IsUser or not FileExists(Entry.FileName) then Exit;
 if MayLeave then OpenFile(Entry.FileName);
end;
procedure TCalcForm.SizeHeader(Sender:TObject);
begin
 HeaderPanel.Height:=Toolbar.Height+Toolbar.BorderSpacing.Top+OptionsPanel.Height;
end;

procedure TCalcForm.DarkPageChanged(Sender:TObject);
var I:Integer;
begin
 for I:=0 to Preview.ControlCount-1 do with TPreviewPage(Preview.Controls[I]) do begin
  DarkPage:=DarkPageCheck.Checked; Invalidate
 end;
end;

procedure TCalcForm.LayoutPanes(Sender:TObject);
begin
 if InFullScreen then EditorPane.Width:=WorkspaceBody.ClientWidth div 2;
 if Sender=WorkspaceBody then Exit;
 SideCheck.Visible:=not InFullScreen;
 WorkspaceBody.DisableAlign;
 try
  LeftPane.Visible:=SideCheck.Checked and not InFullScreen;
  SideSplit.Visible:=LeftPane.Visible;
  LeftPane.Left:=0; SideSplit.Left:=LeftPane.Width;
  if LeftPane.Visible then EditorPane.Left:=LeftPane.Width+SideSplit.Width else EditorPane.Left:=0;
  PaneSplit.Left:=EditorPane.Left+EditorPane.Width;
 finally WorkspaceBody.EnableAlign end;
end;

procedure TCalcForm.ToggleFullScreen(Sender:TObject);
begin
 if not InFullScreen then begin
  PreviousWidth:=EditorPane.Width; PreviousState:=WindowState;
 end;
 InFullScreen:=not InFullScreen;
 HeaderPanel.Visible:=not InFullScreen; Toolbar.Visible:=not InFullScreen; OptionsPanel.Visible:=not InFullScreen;
 Status.Visible:=not InFullScreen; PaneSplit.Visible:=not InFullScreen;
 if InFullScreen then WindowState:=wsFullScreen
 else begin WindowState:=PreviousState; EditorPane.Width:=PreviousWidth end;
 LayoutPanes(nil);
 if Editor.CanFocus then Editor.SetFocus;
end;

procedure TCalcForm.FormVisibility(Sender:TObject; Form:TCustomForm);
begin
 if (Form=Self) or not Form.Visible or (UILanguage=0) then Exit;
 Form.Caption:=UIString(Form.Caption);
 TranslateControls(Form,0)
end;

procedure TCalcForm.ApplySystem;
var PriorLanguage,I:Integer; B:TDarkCommand; Cmd:TCommandId; Tip:string;
 procedure PlaceAfter(C,Before:TControl; MinLeft:Integer);
 var W:Integer;
 begin
  W:=Before.Width;
  if Before is TCheckBox then W:=Max(W,Canvas.TextWidth(Before.Caption)+24);
  if Before is TLabel then W:=Max(W,Canvas.TextWidth(Before.Caption));
  C.Left:=Max(MinLeft,Before.Left+W+6)
 end;
begin
 PriorLanguage:=UILanguage;
 UILanguage:=Max(0,SavedState.Prefs.Language);
 if SavedState.Prefs.Language<0 then RenderLanguage:='' else RenderLanguage:=LanguageCodes[UILanguage];
 TranslateControls(Self,PriorLanguage);
 PlaceAfter(HideSettingsCheck,SubstituteCheck,150);
 PlaceAfter(DarkEditorCheck,HideSettingsCheck,390);
 PlaceAfter(ThemeIcon,DarkEditorCheck,505);
 PlaceAfter(TLabel(FindComponent('DecimalsLabel')),ThemeIcon,560);
 PlaceAfter(DecimalCombo,TLabel(FindComponent('DecimalsLabel')),640);
 PlaceAfter(AutoRenderCheck,DecimalCombo,760);
 PlaceAfter(PreviousPageButton,SinglePageCheck,120);
 PlaceAfter(TLabel(FindComponent('PreviewPageLabel')),PreviousPageButton,154);
 PlaceAfter(PageSelect,TLabel(FindComponent('PreviewPageLabel')),210);
 PlaceAfter(NextPageButton,PageSelect,274);
 PlaceAfter(PageCountLabel,NextPageButton,310);
 PlaceAfter(DarkPageCheck,PageCountLabel,380);
 Browser.RefreshLanguage;
 UpdatingOrientation:=True;
 try
  OrientationCombo.Items[0]:=UIString('Portrait'); OrientationCombo.Items[1]:=UIString('Landscape');
  QualityCombo.Items[0]:=UIString('Draft (72 dpi)'); QualityCombo.Items[1]:=UIString('Standard (96 dpi)');
  QualityCombo.Items[2]:=UIString('High (144 dpi)')
 finally UpdatingOrientation:=False end;
 UpdatePageControls;
 for I:=0 to ComponentCount-1 do if Components[I] is TDarkCommand then begin
  B:=TDarkCommand(Components[I]); if not B.CaptionBelow then Continue;
  B.Width:=Max(54,Canvas.TextWidth(B.Caption)+14);
  B.AccessibleName:=B.Caption;
  for Cmd:=Low(Cmd) to High(Cmd) do if B.Caption=UIString(CommandNames[Cmd]) then begin
   Tip:=B.Caption;
   if SavedState.Prefs.Keys[Cmd]<>0 then Tip+=' ('+ShortCutToText(SavedState.Prefs.Keys[Cmd])+')';
   B.Hint:=Tip
  end;
  if B.Name='ExitCommand' then B.Parent.Width:=B.Parent.Controls[0].Width+B.Parent.Controls[1].Width+B.Width+12
 end;
 SizeHeader(nil)
end;

procedure TCalcForm.Shortcut(Sender:TObject; var Key:Word; Shift:TShiftState);
var Delta:Integer; Cmd:TCommandId; Value:Word;
begin
 Completion.HandleKey(Key,Shift); if Key=0 then Exit;
 if InFullScreen and (Key=VK_ESCAPE) then begin Key:=0; ToggleFullScreen(nil); Exit end;
 if (Shift=[ssCtrl]) and (Key in [VK_UP,VK_DOWN]) then begin
  if RenderedPageCount>0 then begin
   Delta:=1; if Key=VK_UP then Delta:=-1;
   PageSelect.Value:=EnsureRange(Min(RequestedPage,RenderedPageCount)+Delta,1,RenderedPageCount); PageChoiceChanged(PageSelect)
  end;
  Key:=0; Exit
 end;
 Value:=Menus.ShortCut(Key,Shift*[ssCtrl,ssShift,ssAlt]);
 for Cmd:=Low(Cmd) to High(Cmd) do if SavedState.Prefs.Keys[Cmd]=Value then begin
  Key:=0;
  case Cmd of
   cmdSide:SideCheck.Checked:=not SideCheck.Checked;
   cmdLines:LineNumbersCheck.Checked:=not LineNumbersCheck.Checked;
   cmdPasteImage:PasteImageClick(nil);
   cmdImage:ImageSizeClick(nil);
   cmdTable:TableClick(nil);
   cmdPlot:PlotSettingsClick(nil);
   cmdRender:RenderClick(nil);
   cmdDarkPage:DarkPageCheck.Checked:=not DarkPageCheck.Checked;
   cmdOptions:DocumentOptionsClick(nil);
   cmdFolders:FolderClick(FindComponent('FoldersButton'));
   cmdNew:NewClick(nil);
   cmdSave:SaveClick(nil);
   cmdSaveAs:SaveAsClick(nil);
   cmdExport:ExportClick(ExportButton);
   cmdFull:ToggleFullScreen(nil);
   cmdHelp:HelpClick(nil);
   cmdMath:begin
    Editor.SetFocus; Editor.BeginUndoBlock;
    try Editor.SelText:='>><<'; Editor.LogicalCaretXY:=Point(Editor.LogicalCaretXY.X-2,Editor.LogicalCaretXY.Y)
    finally Editor.EndUndoBlock end
   end;
   cmdDark:DarkEditorCheck.Checked:=not DarkEditorCheck.Checked
  end;
  Exit
 end
end;
procedure TCalcForm.PlotSettingsClick(Sender:TObject);
var D:TPlotEditorDialog;
begin
 D:=TPlotEditorDialog.Create(Self);
 try D.LoadDocument(Editor.Text,CurrentFile,Editor.LogicalCaretXY.Y-1); D.OnApply:=@PlotEditorApplied; D.ShowModal;
 finally D.Free end;
end;
procedure TCalcForm.PlotEditorApplied(Sender:TObject);
var PlotSourceText:string; Caret:TPoint; TopRow:Integer;
begin
 PlotSourceText:=TPlotEditorDialog(Sender).UpdatedSource; if PlotSourceText=Editor.Text then Exit;
 Caret:=Editor.LogicalCaretXY; TopRow:=Editor.TopLine; Editor.BeginUndoBlock;
 try Editor.SelectAll; Editor.SelText:=PlotSourceText; Caret.Y:=EnsureRange(Caret.Y,1,Editor.Lines.Count); Caret.X:=EnsureRange(Caret.X,1,Length(Editor.Lines[Caret.Y-1])+1); Editor.LogicalCaretXY:=Caret; Editor.TopLine:=TopRow;
 finally Editor.EndUndoBlock end;
 UpdateEditorRegions(nil); ScheduleRender;
end;

procedure TCalcForm.TableClick(Sender:TObject);
var Table:TMarkdownTable; D:TTableDialog; TableSource:string; FirstLine,LastLine:Integer; Caret:TPoint;
begin
 Table:=nil; D:=nil;
 try
 try
 if not TableInsertionAllowed(Editor.Lines,Editor.CaretY-1) then raise Exception.Create('Place the cursor outside the metadata and calculation blocks first.');
 Table:=FindNearbyTable(Editor.Lines,Editor.CaretY-1); D:=TTableDialog.Create(Self); D.LoadTable(Table);
 if D.ShowModal<>mrOK then Exit;
 TableSource:=D.MarkdownText; Caret:=Editor.LogicalCaretXY;
 Editor.BeginUndoBlock;
 try
 if (Table<>nil) and D.ReplacesExisting then begin
 FirstLine:=Table.StartLine+1; LastLine:=Table.EndLine+2;
 Editor.BlockBegin:=Point(1,FirstLine);
 if LastLine<=Editor.Lines.Count then Editor.BlockEnd:=Point(1,LastLine)
 else Editor.BlockEnd:=Point(Length(Editor.Lines[Editor.Lines.Count-1])+1,Editor.Lines.Count);
 end else begin
 if Table<>nil then begin
 TableSource:=LineEnding+TableSource;
 if Table.EndLine+1<Editor.Lines.Count then Caret:=Point(1,Table.EndLine+2)
 else Caret:=Point(Length(Editor.Lines[Editor.Lines.Count-1])+1,Editor.Lines.Count);
 end;
 Editor.LogicalCaretXY:=Caret;
 if Editor.CaretX>1 then TableSource:=LineEnding+TableSource;
 TableSource:=TableSource+LineEnding;
 end;
 Editor.SelText:=TableSource;
 finally Editor.EndUndoBlock end;
 Editor.SetFocus;
 except on E:Exception do MessageDlg('Could not edit table: '+E.Message,mtError,[mbOK],0) end;
 finally D.Free; Table.Free end;
end;
procedure TCalcForm.ImageSizeClick(Sender:TObject);
var Ref:TImageReference; D:TImageSizeDialog; Row,Column:Integer; Line,UpdatedLine,Folder,OldPath,NewPath,UpdatedSource:string;
begin
 Row:=Editor.CaretY; if (Row<1) or (Row>Editor.Lines.Count) then Exit;
 Line:=Editor.Lines[Row-1];
 try
 { SynEdit logical columns and string byte positions both use UTF-8 byte offsets. }
 Column:=Editor.LogicalCaretXY.X;
 if not FindImageReference(Line,Column,Ref) then begin MessageDlg('Place the cursor inside an image reference, or on a line containing a single image.',mtInformation,[mbOK],0); Exit end;
 D:=TImageSizeDialog.Create(Self);
 try
 Folder:=ExtractFilePath(CurrentFile); D.LoadImage(Folder,Ref,False);
 if D.ShowModal=mrOK then begin
 UpdatedLine:=Copy(Line,1,Ref.StartPos-1)+D.Reference+Copy(Line,Ref.EndPos+1,MaxInt);
 OldPath:=Folder+Ref.Target; NewPath:=Folder+D.Target;
 if OldPath<>NewPath then begin
  NewWorkspacePath(Folder,D.Target,LowerCase(ExtractFileExt(Ref.Target)));
  if not FileExists(OldPath) or not RenameFile(OldPath,NewPath) then raise Exception.Create('Could not rename the image file.');
 end;
 try
  Editor.BeginUndoBlock;
  try
   Editor.BlockBegin:=Point(1,Row); Editor.BlockEnd:=Point(Length(Line)+1,Row); Editor.SelText:=UpdatedLine;
   if OldPath<>NewPath then begin
    UpdatedSource:=StringReplace(Editor.Text,']('+Ref.Target+')',']('+D.Target+')',[rfReplaceAll]);
    if UpdatedSource<>Editor.Text then begin Editor.SelectAll; Editor.SelText:=UpdatedSource end;
   end;
   Editor.LogicalCaretXY:=Point(Ref.StartPos,Row);
  finally Editor.EndUndoBlock end;
 except
  if OldPath<>NewPath then RenameFile(NewPath,OldPath);
  raise
 end;
 if OldPath<>NewPath then Browser.Refresh(NewPath);
 Editor.SetFocus;
 end;
 finally D.Free end;
 except on E:Exception do MessageDlg(E.Message,mtError,[mbOK],0) end;
end;
procedure TCalcForm.PasteImageClick(Sender:TObject);
begin PasteImage end;
procedure TCalcForm.PasteImage(Picture:TPicture);
var D:TImageSizeDialog; Ref:TImageReference; Captured:TPicture;
begin
 if CurrentFile='' then begin MessageDlg('Create or open a .calc document before pasting an image.',mtInformation,[mbOK],0); Exit end;
 Captured:=TPicture.Create;
 try
 try
 // Snapshot before showing a modal dialog or changing clipboard ownership/focus.
 if Picture=nil then ReadClipboardImage(Captured) else Captured.Assign(Picture);
 if (Captured.Graphic=nil) or Captured.Graphic.Empty then
  raise Exception.Create('The clipboard image could not be read.');
 Ref:=Default(TImageReference); Ref.Target:=SuggestedImageName; Ref.Width:='85%'; Ref.Alignment:='center';
 D:=TImageSizeDialog.Create(Self);
 try
  D.LoadImage(ExtractFilePath(CurrentFile),Ref,True);
  if D.ShowModal<>mrOK then Exit;
  SaveClipboardImage(ExtractFilePath(CurrentFile),Captured,D.Target);
  Editor.SelText:=D.Reference; Browser.Refresh; Editor.SetFocus;
 finally D.Free end;
 except on E:Exception do MessageDlg('Could not paste image: '+E.Message,mtError,[mbOK],0) end;
 finally Captured.Free end;
end;
procedure TCalcForm.FileActionRequested(Sender:TObject; const Path,ActionName:string);
var Row,Opening:Integer; Hidden:Boolean; FileNameText,NewPath,OldRelative,NewRelative,UpdatedSource,Kind,Reference,Prompt,OldPrefix,NewPrefix:string; ImportDialog:TImportFileDialog; Confirmation,DlgComponentNo:Integer; ConfirmationDialog:TForm; IsCalculation,IsCurrent,IsFolder,DocumentMoved:Boolean;
begin
 try
 if ActionName='new_folder' then begin
 FileNameText:='New Folder';
 repeat
 if not InputQuery('Create New Folder','Folder name:',FileNameText) then Exit;
 try NewPath:=NewWorkspaceFolderPath(Path,Trim(FileNameText)); if not CreateDir(NewPath) then raise Exception.Create('Could not create the folder.'); Break except on E:Exception do MessageDlg(E.Message,mtError,[mbOK],0) end;
 until False;
 Browser.Refresh(NewPath); Status.Caption:=UIString('Folder created')+': '+ExtractFileName(NewPath); Exit;
 end;
 if ActionName='import' then begin
 ImportDialog:=TImportFileDialog.Create(Self);
 try ImportDialog.SetFolder(Path); if ImportDialog.ShowModal=mrOK then begin Browser.Refresh(ImportDialog.ImportedPath); if CurrentFile<>'' then OptionsChanged(nil); Status.Caption:=UIString('Imported')+': '+ExtractFileName(ImportDialog.ImportedPath) end finally ImportDialog.Free end;
 Exit;
 end;
 IsFolder:=DirectoryExists(Path); IsCalculation:=not IsFolder and (LowerCase(ExtractFileExt(Path))='.calc'); IsCurrent:=(CurrentFile<>'') and (ExpandFileName(Path)=ExpandFileName(CurrentFile));
 if IsFolder then Kind:='Folder' else if IsCalculation then Kind:='Calculation' else Kind:='Image';
 if IsFolder and ((ActionName='rename') or (ActionName='delete')) and (ExcludeTrailingPathDelimiter(ExpandFileName(Path))=ExcludeTrailingPathDelimiter(Workspace)) then raise Exception.Create('The current workspace root cannot be renamed or deleted here.');
 if ActionName='open' then begin if IsFolder then begin if ExcludeTrailingPathDelimiter(ExpandFileName(Path))<>ExcludeTrailingPathDelimiter(Workspace) then DirectoryRequested(Sender,Path) end else FileRequested(Sender,Path); Exit end;
 if ActionName='include' then begin
 if IsFolder then raise Exception.Create('Include accepts only .calc or .png files.');
 if CurrentFile='' then raise Exception.Create('Create or open a .calc document before including a file.');
 if IsCalculation then begin
 if IsCurrent then raise Exception.Create('A calculation cannot include itself.');
 if ExtractFilePath(ExpandFileName(Path))<>ExtractFilePath(ExpandFileName(CurrentFile)) then raise Exception.Create('Include accepts calculations from the same folder as the current document.');
 Reference:='@include "'+ExtractFileName(Path)+'"'+LineEnding;
 Opening:=0;
 for Row:=1 to Min(Editor.LogicalCaretXY.Y,Editor.Lines.Count) do begin
  if Opening=0 then begin
   if IsCalculationBlockStart(Trim(Editor.Lines[Row-1]),Hidden) then Opening:=Row
  end else if (Trim(Editor.Lines[Row-1])='<<') and (Row<Editor.LogicalCaretXY.Y) then Opening:=0;
 end;
 // Insert before the block or inline expression without splitting the calculation.
 Row:=Editor.LogicalCaretXY.Y;
 if (Opening=0) and (Row<=Editor.Lines.Count) and (Pos('>>',Editor.Lines[Row-1])>0) then Opening:=Row;
 if Opening>0 then Editor.LogicalCaretXY:=Point(1,Opening)
 else if Editor.CaretX>1 then Reference:=LineEnding+Reference;
 end else Reference:='![Image]('+ExtractRelativePath(ExtractFilePath(CurrentFile),Path)+')';
 Editor.SelText:=Reference; Editor.SetFocus; Exit;
 end;
 if ActionName='rename' then begin
 FileNameText:=ExtractFileName(Path);
 repeat
 if IsFolder then Prompt:='Folder name:' else Prompt:=Kind+' filename:';
 if not InputQuery('Rename '+Kind,Prompt,FileNameText) then Exit;
 if FileNameText=ExtractFileName(Path) then Exit;
 try if IsFolder then NewPath:=NewWorkspaceFolderPath(ExtractFileDir(Path),FileNameText) else NewPath:=NewWorkspaceFilePath(ExtractFilePath(Path),FileNameText,LowerCase(ExtractFileExt(Path))); Break except on E:Exception do MessageDlg(E.Message,mtError,[mbOK],0) end;
 until False;
 if not RenameFile(Path,NewPath) then raise Exception.Create('Could not rename the '+LowerCase(Kind)+'.');
 DocumentMoved:=False;
 if IsFolder then begin
 OldPrefix:=IncludeTrailingPathDelimiter(ExpandFileName(Path)); NewPrefix:=IncludeTrailingPathDelimiter(NewPath);
 if (CurrentFile<>'') and (Copy(ExpandFileName(CurrentFile),1,Length(OldPrefix))=OldPrefix) then begin CurrentFile:=NewPrefix+Copy(ExpandFileName(CurrentFile),Length(OldPrefix)+1,MaxInt); DocumentMoved:=True end;
 end;
 if IsCurrent then begin CurrentFile:=NewPath; DocumentMoved:=True end;
 if DocumentMoved then Caption:='TRAME Math — '+ExtractFileName(CurrentFile);
 if CurrentFile<>'' then begin
 OldRelative:=ExtractRelativePath(ExtractFilePath(CurrentFile),Path); NewRelative:=ExtractRelativePath(ExtractFilePath(CurrentFile),NewPath);
 if IsFolder then begin
 UpdatedSource:=Editor.Text;
 if not DocumentMoved then UpdatedSource:=StringReplace(UpdatedSource,']('+ExcludeTrailingPathDelimiter(OldRelative)+'/',']('+ExcludeTrailingPathDelimiter(NewRelative)+'/',[rfReplaceAll]);
 end else if IsCalculation then begin
 UpdatedSource:=Editor.Text;
 if ExtractFilePath(ExpandFileName(Path))=ExtractFilePath(ExpandFileName(CurrentFile)) then UpdatedSource:=RenameDocumentInclude(UpdatedSource,ExtractFileName(Path),ExtractFileName(NewPath));
 end else UpdatedSource:=StringReplace(Editor.Text,']('+OldRelative+')',']('+NewRelative+')',[rfReplaceAll]);
 if UpdatedSource<>Editor.Text then begin Editor.SelectAll; Editor.SelText:=UpdatedSource end;
 end;
 OptionsChanged(nil); Browser.Refresh(NewPath); Status.Caption:=Kind+' renamed. References in the current document were updated.'; Exit;
 end;
 if ActionName='delete' then begin
 if IsFolder and not WorkspaceFolderEmpty(Path) then raise Exception.Create('Only empty folders can be deleted. Move or remove their files first.');
 Prompt:='Delete "'+ExtractFileName(Path)+'" from disk? Document references will remain.';
 if IsCalculation and IsCurrent then begin Prompt:='Delete the current calculation "'+ExtractFileName(Path)+'" from disk?'; if Dirty then Prompt+=' Unsaved changes will be discarded.' end;
 ConfirmationDialog:=CreateMessageDialog(Prompt,mtConfirmation,[mbYes,mbNo]);
 try
 ConfirmationDialog.Caption:='Delete '+Kind; ConfirmationDialog.Position:=poMainFormCenter;
 for DlgComponentNo:=0 to ConfirmationDialog.ComponentCount-1 do if ConfirmationDialog.Components[DlgComponentNo] is TBitBtn then
 with TBitBtn(ConfirmationDialog.Components[DlgComponentNo]) do begin
 Default:=ModalResult=mrNo; if ModalResult=mrYes then Caption:='Yes' else if ModalResult=mrNo then begin Caption:='No'; ConfirmationDialog.ActiveControl:=TBitBtn(ConfirmationDialog.Components[DlgComponentNo]) end;
 end;
 Confirmation:=ConfirmationDialog.ShowModal;
 finally ConfirmationDialog.Free end;
 if Confirmation<>mrYes then Exit;
 if IsFolder then begin if not RemoveDir(Path) then raise Exception.Create('Could not delete the folder.') end else if not DeleteFile(Path) then raise Exception.Create('Could not delete the file.');
 if IsCalculation and IsCurrent then begin
 FLoading:=True; try Editor.Clear; CurrentFile:=''; Dirty:=False; Inc(Revision); LastPDF:=''; RequestedPage:=1; ClearPreview; Caption:='TRAME Math — Calculation workspace' finally FLoading:=False end;
 Timer.Enabled:=False; Status.Caption:=UIString('Calculation deleted. Open or create a document.');
 end else begin OptionsChanged(nil); Status.Caption:=Kind+' deleted — preview out of date' end;
 Browser.Refresh(ExtractFileDir(Path));
 end;
 except on E:Exception do MessageDlg(E.Message,mtError,[mbOK],0) end;
end;
procedure TCalcForm.MetadataClick(Sender:TObject);
var M:TDocumentMetadata; Body,Header:string; D:TMetadataDialog;
begin
 try
 ReadMetadata(Editor.Text,M,Body,Header);
 D:=TMetadataDialog.Create(Self);
 try
 D.DocumentDirectory:=ExtractFilePath(CurrentFile); D.LoadMetadata(M);
 if D.ShowModal=mrOK then begin
 Editor.BeginUndoBlock; try Editor.SelectAll; Editor.SelText:=WriteMetadata(Editor.Text,D.EditedMetadata) finally Editor.EndUndoBlock end; Editor.CaretXY:=Point(1,1);
 end;
 finally D.Free end;
 except on E:Exception do MessageDlg(E.Message,mtError,[mbOK],0) end;
end;
procedure TCalcForm.DocumentOptionsClick(Sender:TObject);
var D:TOptionsDialog; M:TDocumentMetadata; Body,Header:string; OldSource,UpdatedSource,Baseline:string; Caret:TPoint; TopRow,OldPrefix,NewPrefix,PreviousLanguage:Integer;
 function PrefixLines(const Source:string):Integer;
 var J:Integer; B,H:string; Meta:TDocumentMetadata;
 begin Result:=0; ReadMetadata(Source,Meta,B,H); for J:=1 to Length(Source)-Length(B) do if Source[J]=#10 then Inc(Result) end;
begin
 try
 OldSource:=Editor.Text; D:=TOptionsDialog.Create(Self);
 try
 D.DocumentDirectory:=Workspace; if CurrentFile<>'' then D.DocumentDirectory:=ExtractFilePath(CurrentFile);
 ReadMetadata(OldSource,M,Body,Header); D.LoadDocument(M); D.LoadOptions(ReadDocumentOptions(OldSource));
 D.LoadSystem(SavedState.Prefs);
 Baseline:=WriteDocumentOptions(WriteMetadata(OldSource,D.EditedDocument),D.EditedOptions);
 if D.ShowModal<>mrOK then Exit;
 PreviousLanguage:=SavedState.Prefs.Language; SavedState.Prefs:=D.Prefs;
 ApplySystem; SaveProgramState;
 if PreviousLanguage<>SavedState.Prefs.Language then OptionsChanged(nil);
 UpdatedSource:=WriteDocumentOptions(WriteMetadata(OldSource,D.EditedDocument),D.EditedOptions); if (UpdatedSource=Baseline) or (UpdatedSource=OldSource) then Exit;
 Caret:=Editor.LogicalCaretXY; TopRow:=Editor.TopLine; OldPrefix:=PrefixLines(OldSource); NewPrefix:=PrefixLines(UpdatedSource);
 if Caret.Y>OldPrefix then Inc(Caret.Y,NewPrefix-OldPrefix); if TopRow>OldPrefix then Inc(TopRow,NewPrefix-OldPrefix);
 FLoading:=True; Editor.BeginUndoBlock;
 try
 Editor.SelectAll; Editor.SelText:=Copy(UpdatedSource,1,Length(UpdatedSource)-Length(LineEnding));
 Caret.Y:=EnsureRange(Caret.Y,1,Editor.Lines.Count); Caret.X:=EnsureRange(Caret.X,1,Length(Editor.Lines[Caret.Y-1])+1);
 Editor.LogicalCaretXY:=Caret; Editor.TopLine:=Max(1,TopRow);
 finally Editor.EndUndoBlock; FLoading:=False end;
 Changed(nil); UpdateEditorRegions(nil); Status.Caption:=UIString('Document options updated — save to keep these settings');
 finally D.Free end;
 except on E:Exception do MessageDlg('Could not update document options: '+E.Message,mtError,[mbOK],0) end;
end;
procedure TCalcForm.HelpClick(Sender:TObject);
var Manual:string;
begin
 try Manual:=TutorialFileName('',LanguageCodes[UILanguage]); if not OpenDocument(Manual) then MessageDlg('Could not open the manual. Open this HTML file in your browser: '+Manual,mtInformation,[mbOK],0)
 except on E:Exception do MessageDlg(E.Message,mtError,[mbOK],0) end;
end;
procedure TCalcForm.AboutClick(Sender:TObject);
var Dialog:TAboutDialog;
begin Dialog:=TAboutDialog.Create(Self); try Dialog.ShowModal finally Dialog.Free end end;
procedure TCalcForm.ExitClick(Sender:TObject);
begin Close end;
procedure TCalcForm.SidebarResized(Sender:TObject);
var Available:Integer;
begin
 if (FunctionPanel=nil) or (Browser=nil) then Exit;
 Available:=Max(120,TWinControl(Sender).ClientHeight-FunctionPanel.Constraints.MinHeight-6);
 if Browser.Height>Available then Browser.Height:=Available;
end;
procedure TCalcForm.InsertCatalogFunction(Sender:TObject; Entry:TFunctionEntry);
var P:TPoint; K:Integer;
begin
 if Entry=nil then Exit;
 P:=Editor.LogicalCaretXY; if Editor.SelAvail then P:=Editor.BlockBegin; Editor.BeginUndoBlock;
 try
 Editor.SelText:=Entry.Signature;
 K:=Pos('(',Entry.Signature);
 if (K>0) and (Length(Entry.Signature)>K+1) then begin
 Editor.BlockBegin:=Point(P.X+K,P.Y); Editor.BlockEnd:=Point(P.X+Length(Entry.Signature)-1,P.Y);
 end;
 finally Editor.EndUndoBlock end;
 Editor.SetFocus;
end;
procedure TCalcForm.AddUserFunction(Sender:TObject);
var Entry:TFunctionEntry; LastLine:Integer; Description,Folder,FileName:string; ReplaceExisting:Boolean;
begin
 Entry:=nil;
 try
 try
 Entry:=ExtractFunctionAtLine(Editor.Lines,Editor.CaretY-1,LastLine); Description:=Entry.Description;
 if not InputQuery('Add user function','Description for '+Entry.Signature+':',Description) then Exit;
 Folder:=FunctionPanel.UserCategoryFolder; FileName:=IncludeTrailingPathDelimiter(Folder)+Entry.Name+'.calc';
 ReplaceExisting:=FileExists(FileName);
 if ReplaceExisting then if MessageDlg('Replace the saved function '+Entry.Name+'?',mtConfirmation,[mbYes,mbNo],0)<>mrYes then Exit;
 FileName:=SaveLibraryFunction(Entry,Folder,Description,ReplaceExisting);
 FunctionPanel.Refresh(Entry.Name); OptionsChanged(nil); Status.Caption:=UIString('Function saved')+': '+FileName;
 except on E:Exception do MessageDlg('Could not save function: '+E.Message,mtError,[mbOK],0) end;
 finally Entry.Free end;
end;
procedure TCalcForm.ScanFiles;
var I:Integer;
begin
 I:=0;
 while (I<Length(SavedState.RecentFolders)) and (SavedState.RecentFolders[I]<>Workspace) do Inc(I);
 if I=Length(SavedState.RecentFolders) then SetLength(SavedState.RecentFolders,Min(10,I+1));
 for I:=Min(I,High(SavedState.RecentFolders)) downto 1 do SavedState.RecentFolders[I]:=SavedState.RecentFolders[I-1];
 SavedState.RecentFolders[0]:=Workspace;
 Browser.SetDirectory(Workspace); FolderLabel.Caption:=''; FolderLabel.Height:=0;
end;
procedure TCalcForm.OptionsChanged(Sender:TObject);
begin if FLoading then Exit; Inc(Revision); LastPDF:=''; Status.Caption:=UIString('Rendering options changed — preview out of date'); ScheduleRender end;
procedure TCalcForm.DirectoryRequested(Sender:TObject; const Path:string);
begin
 if not DirectoryExists(Path) then begin MessageDlg('Folder not found: '+Path,mtError,[mbOK],0); Exit end;
 if not MayLeave then Exit;
 Workspace:=IncludeTrailingPathDelimiter(ExpandFileName(Path)); ScanFiles;
end;
function TCalcForm.MayLeave:Boolean;
var Answer:Integer;
begin
 Result:=True; if not Dirty then Exit;
 Answer:=MessageDlg('Save changes to '+ExtractFileName(CurrentFile)+'?',mtConfirmation,[mbYes,mbNo,mbCancel],0);
 if Answer=mrCancel then Exit(False); if Answer=mrYes then begin SaveClick(nil); Result:=not Dirty end;
end;
procedure TCalcForm.OpenFile(const F:string);
begin
 FLoading:=True;
 try Editor.Lines.LoadFromFile(F); Editor.CaretXY:=Point(1,1); CurrentFile:=F; Dirty:=False; Inc(Revision); LastPDF:='';
 Status.Caption:=UIString('Document opened — waiting for preview');
 Caption:='TRAME Math — '+ExtractFileName(F); RequestedPage:=1; ClearPreview;
 finally FLoading:=False end;
 UpdateEditorRegions(nil); SyncDecimalPlaces; SyncPageOrientation; ScheduleRender;
end;
procedure TCalcForm.FileRequested(Sender:TObject; const Path:string);
var Viewer:TForm; Image:TImage; CloseButton:TButton;
begin
 if LowerCase(ExtractFileExt(Path))='.png' then begin
 Viewer:=TForm.CreateNew(Self);
 try
 Viewer.Caption:=ExtractFileName(Path); Viewer.Position:=poOwnerFormCenter; Viewer.SetBounds(0,0,800,600);
 CloseButton:=TButton.Create(Viewer); CloseButton.Parent:=Viewer; CloseButton.Align:=alBottom; CloseButton.Caption:='Close'; CloseButton.ModalResult:=mrOK; CloseButton.Cancel:=True;
 Image:=TImage.Create(Viewer); Image.Parent:=Viewer; Image.Align:=alClient; Image.Stretch:=True; Image.Proportional:=True; Image.Center:=True;
 try Image.Picture.LoadFromFile(Path); Viewer.ShowModal except on E:Exception do MessageDlg('Could not open image: '+E.Message,mtError,[mbOK],0) end;
 finally Viewer.Free end;
 end else if MayLeave then OpenFile(Path);
end;
procedure TCalcForm.GoToError(Sender:TObject);
var I:Integer;
begin
 if ErrorLine=0 then Exit;
 if HideSettingsCheck.Checked then
  for I:=1 to Editor.Lines.Count-1 do if Trim(Editor.Lines[I])='---' then begin
   if ErrorLine<=I+1 then HideSettingsCheck.Checked:=False;
   Break
  end;
 Editor.LogicalCaretXY:=Point(1,ErrorLine); Editor.SetFocus;
end;

procedure TCalcForm.MarkError(const Diagnostic:string);
var Prefix:string; I:Integer;
begin
 ErrorLine:=0;
 Prefix:=ExtractFileName(CurrentFile)+':';
 if Copy(Diagnostic,1,5)='Line ' then Prefix:='Line ';
 if Copy(Diagnostic,1,Length(Prefix))=Prefix then begin
  I:=Length(Prefix)+1;
  while (I<=Length(Diagnostic)) and (Diagnostic[I] in ['0'..'9']) do Inc(I);
  if Copy(Diagnostic,I,1)=':' then ErrorLine:=StrToIntDef(Copy(Diagnostic,Length(Prefix)+1,I-Length(Prefix)-1),0);
 end;
 if ErrorLine>Editor.Lines.Count then ErrorLine:=0;
 Status.ShowHint:=ErrorLine>0;
 if ErrorLine>0 then begin
  Status.Cursor:=crHandPoint; Status.Hint:='Click to go to line '+IntToStr(ErrorLine)+LineEnding+Diagnostic
 end else begin Status.Cursor:=crDefault; Status.Hint:='' end;
 Editor.Invalidate;
end;

procedure TCalcForm.Changed(Sender:TObject);
begin
 if Assigned(Completion) then Completion.ResetIndex;
 if ErrorLine<>0 then MarkError('');
 RegionTimer.Enabled:=False; RegionTimer.Enabled:=True;
 if FLoading then Exit; Dirty:=True; Caption:='TRAME Math — '+ExtractFileName(CurrentFile)+' *'; Inc(Revision); LastPDF:=''; Status.Caption:=UIString('Modified — preview out of date'); ScheduleRender end;
procedure TCalcForm.SaveClick(Sender:TObject);
begin
 if CurrentFile='' then begin SaveAsClick(Sender); Exit end;
 try Editor.Lines.SaveToFile(CurrentFile); Dirty:=False; Caption:='TRAME Math — '+ExtractFileName(CurrentFile); ScanFiles;
 except on E:Exception do MessageDlg(E.Message,mtError,[mbOK],0) end;
end;
procedure TCalcForm.SaveAsClick(Sender:TObject);
var D:TSaveDialog; SourcePath,NewPath,UpdatedSource:string; Caret:TPoint; TopRow:Integer;
begin
 D:=TSaveDialog.Create(Self);
 try
 D.Title:='Save calculation as'; D.InitialDir:=Workspace; D.Filter:='Calculation document|*.calc'; D.DefaultExt:='calc';
 if CurrentFile<>'' then D.FileName:=ExtractFileName(CurrentFile) else D.FileName:='calculation.calc';
 D.Options:=D.Options+[ofOverwritePrompt,ofPathMustExist,ofNoResolveLinks];
 if not D.Execute then Exit;
 try
 SourcePath:=CurrentFile; if SourcePath='' then SourcePath:=Workspace+'calculation.calc';
 NewPath:=SaveCalculationAs(Editor.Text,SourcePath,D.FileName,True,UpdatedSource);
 if UpdatedSource<>Editor.Text then begin
 Caret:=Editor.LogicalCaretXY; TopRow:=Editor.TopLine; FLoading:=True; Editor.BeginUndoBlock;
 try
 Editor.SelectAll;
 // SynEdit.Text includes a final line ending outside the editable selection.
 Editor.SelText:=Copy(UpdatedSource,1,Length(UpdatedSource)-Length(LineEnding));
 Caret.Y:=EnsureRange(Caret.Y,1,Editor.Lines.Count); Caret.X:=EnsureRange(Caret.X,1,Length(Editor.Lines[Caret.Y-1])+1);
 Editor.LogicalCaretXY:=Caret; Editor.TopLine:=TopRow;
 finally Editor.EndUndoBlock; FLoading:=False end;
 end;
 CurrentFile:=NewPath; Workspace:=IncludeTrailingPathDelimiter(ExtractFilePath(NewPath)); Dirty:=False; Inc(Revision); LastPDF:='';
 Caption:='TRAME Math — '+ExtractFileName(NewPath); ScanFiles; Browser.Refresh(NewPath); ScheduleRender;
 Status.Caption:=UIString('Saved as')+': '+NewPath;
 except on E:Exception do MessageDlg('Could not save calculation as: '+E.Message,mtError,[mbOK],0) end;
 finally D.Free end;
end;
procedure TCalcForm.NewClick(Sender:TObject);
var D:TSaveDialog;
begin
 if not MayLeave then Exit;
 D:=TSaveDialog.Create(Self);
 try D.InitialDir:=Workspace; D.Filter:='Calculation document|*.calc'; D.DefaultExt:='calc'; D.Options:=D.Options+[ofOverwritePrompt];
 if D.Execute then begin
 if ExtractFilePath(ExpandFileName(D.FileName))<>Workspace then begin MessageDlg('Create the file in the current working folder.',mtInformation,[mbOK],0); Exit end;
 CurrentFile:=D.FileName; RequestedPage:=1; ClearPreview; Editor.Text:='# New calculation'+LineEnding+LineEnding+'>>'+LineEnding+'A = 100 % m % Length'+LineEnding+'<<'; Dirty:=True; SaveClick(nil); ScheduleRender;
 end finally D.Free end;
end;
procedure TCalcForm.AddFavorite(Sender:TObject);
var Path:string;
begin
 for Path in SavedState.FavoriteFolders do if Path=Workspace then begin
  MessageDlg('This folder is already in your favorites.',mtInformation,[mbOK],0); Exit
 end;
 SetLength(SavedState.FavoriteFolders,Length(SavedState.FavoriteFolders)+1);
 SavedState.FavoriteFolders[High(SavedState.FavoriteFolders)]:=Workspace;
 Status.Caption:=UIString('Added to favorites')+': '+Workspace;
 SaveProgramState;
end;

procedure TCalcForm.BuildFoldersMenu(Sender:TObject);
var Item:TMenuItem;
 procedure Submenu(const Title:string; const Paths:TFolderPaths);
 var Group,Entry:TMenuItem; Path:string;
 begin
  Group:=TMenuItem.Create(FolderMenu); Group.Caption:=Title; FolderMenu.Items.Add(Group);
  for Path in Paths do begin
   Entry:=TMenuItem.Create(FolderMenu); Entry.Caption:=StringReplace(Path,'&','&&',[rfReplaceAll]);
   Entry.Hint:=Path; Entry.OnClick:=@SelectFolder; Group.Add(Entry);
  end;
  Group.Enabled:=Group.Count>0;
 end;
begin
 FolderMenu.Items.Clear;
 Item:=TMenuItem.Create(FolderMenu); Item.Caption:=UIString('Open...'); Item.OnClick:=@SelectFolder; FolderMenu.Items.Add(Item);
 Submenu(UIString('Recent folders'),SavedState.RecentFolders);
 Submenu(UIString('Favorite folders'),SavedState.FavoriteFolders);
end;

procedure TCalcForm.FolderClick(Sender:TObject);
var P:TPoint;
begin
 with TControl(Sender) do P:=ClientToScreen(Point(0,Height));
 FolderMenu.PopUp(P.X,P.Y);
end;

procedure TCalcForm.SelectFolder(Sender:TObject);
var D:TSelectDirectoryDialog; Path:string;
begin
 Path:=TMenuItem(Sender).Hint;
 if Path='' then begin
  D:=TSelectDirectoryDialog.Create(Self);
  try D.InitialDir:=Workspace; if not D.Execute then Exit; Path:=D.FileName finally D.Free end;
 end;
 if not DirectoryExists(Path) then begin MessageDlg('Folder not found: '+Path,mtError,[mbOK],0); Exit end;
 if not MayLeave then Exit;
 Workspace:=IncludeTrailingPathDelimiter(ExpandFileName(Path)); ScanFiles;
 if Browser.FirstCalcFile<>'' then OpenFile(Browser.FirstCalcFile);
end;
procedure TCalcForm.RenderClick(Sender:TObject);
begin
 Timer.Enabled:=False;
 if Assigned(Job) then begin ManualRenderPending:=True; Exit end;
 ManualRenderPending:=False; if CurrentFile='' then Exit;
 SyncDecimalPlaces; SyncPageOrientation; Status.Caption:=UIString('Calculating and rendering…');
 Job:=TRenderJob.Create(True); Job.FreeOnTerminate:=True; Job.Language:=RenderLanguage; Job.Source:=Editor.Text; Job.ShowValues:=SubstituteCheck.Checked; Job.FileName:=CurrentFile;
 Inc(RenderSerial); RenderDir:=ExtractFilePath(CurrentFile)+'.calc-build'+PathDelim+'render-'+IntToStr(GetProcessID)+'-'+IntToStr(RenderSerial)+PathDelim;
 Job.OutDir:=RenderDir; Job.Compiler:=Compiler; Job.DPI:=EffectiveDPI; Job.InitialPage:=RequestedPage;
 Job.TypstPath:=ExtractFilePath(Application.ExeName)+'typst.exe'; JobRevision:=Revision; Job.OnTerminate:=@RenderDone; Job.Start;
end;
procedure TCalcForm.Tick(Sender:TObject);
begin
 Timer.Enabled:=False;
 if AutoRenderCheck.Checked and not Assigned(Job) then RenderClick(nil)
 else if AutoRenderCheck.Checked then ScheduleRender;
end;
procedure TCalcForm.RenderDone(Sender:TObject);
var J:TRenderJob; I:Integer; Image:TPreviewPage; OldDirectory:string;
begin
 J:=Job; Job:=nil;
 if ManualRenderPending then begin if not J.RasterOnly then DeleteDirectory(J.OutDir,False); RenderClick(nil); Exit end;
 if JobRevision<>Revision then begin if not J.RasterOnly then DeleteDirectory(J.OutDir,False); ScheduleRender; Exit end;
 if not J.RasterOnly then MarkError(J.ErrorText);
 if J.ErrorText<>'' then begin
 if J.RasterOnly then begin Status.Caption:=UIString('Preview error')+': '+J.ErrorText; RasterTimer.Enabled:=False end
 else begin LastPDF:=''; DeleteDirectory(J.OutDir,False); Status.Caption:=UIString('Error — previous preview retained')+': '+J.ErrorText end;
 Exit;
 end;
 if J.RasterOnly then begin LoadVisiblePages(nil); Exit end;
 OldDirectory:=LastPreviewDir; ClearPreview; PageSizes:=J.PageSizes; LastPreviewDir:=J.OutDir; LastPDF:=J.PDFPath;
 ApplyingZoom:=True; Preview.DisableAutoSizing; Preview.DisableAlign;
 try
 for I:=0 to High(PageSizes) do begin
 Image:=TPreviewPage.Create(Self); Image.DarkPage:=DarkPageCheck.Checked; Image.Tag:=I+1; Image.PageSize:=PageSizes[I]; Image.Parent:=Preview; Image.OnMouseWheel:=@PreviewWheel;
 end;
 finally Preview.EnableAlign; Preview.EnableAutoSizing; ApplyingZoom:=False end;
 RenderedPageCount:=Length(PageSizes); ApplyPreviewZoom; RasterTimer.Enabled:=True; LoadVisiblePages(nil);
 if (OldDirectory<>'') and (OldDirectory<>LastPreviewDir) then DeleteDirectory(OldDirectory,False);
 Status.Caption:=UIString('Preview updated')+' • '+IntToStr(RenderedPageCount)+' '+UIString('page(s)')+' • '+UIString('PDF available');
end;
procedure TCalcForm.ExportClick(Sender:TObject);
const Extensions:array[0..5]of string=('pdf','docx','odt','m','csv','tsv');
var D:TSaveDialog; Ext,Destination,ChosenFormat,VariableName:string;
begin
 if CurrentFile='' then begin MessageDlg('Open or create a calculation before exporting.',mtInformation,[mbOK],0); Exit end;
 if OfficeJob<>nil then Exit;
 if not (Sender is TMenuItem) then begin ExportMenu.PopUp; Exit end;
 ChosenFormat:=Extensions[EnsureRange(TMenuItem(Sender).Tag,0,5)];
 D:=TSaveDialog.Create(Self);
 try
 D.Title:='Export '+UpperCase(ChosenFormat)+' document'; D.InitialDir:=Workspace; D.FileName:=ChangeFileExt(ExtractFileName(CurrentFile),'.'+ChosenFormat);
 D.Filter:=UpperCase(ChosenFormat)+' document (*.'+ChosenFormat+')|*.'+ChosenFormat; D.FilterIndex:=1; D.DefaultExt:=ChosenFormat;
 D.Options:=D.Options+[ofOverwritePrompt];
 if not D.Execute then Exit; Destination:=ExpandFileName(D.FileName); Ext:=LowerCase(ExtractFileExt(Destination));
 if Ext<>'.'+ChosenFormat then begin MessageDlg('Use a .'+ChosenFormat+' filename for this export format.',mtInformation,[mbOK],0); Exit end;
 if (Ext='.csv') or (Ext='.tsv') then begin
  VariableName:='data'; if not InputQuery('Export data','Variable name (values in SI units, decimal point):',VariableName) then Exit;
  try ExportDocumentCSV(Editor.Text,CurrentFile,Trim(VariableName),Destination); Status.Caption:='Exported: '+Destination
  except on E:Exception do begin MarkError(E.Message); MessageDlg(E.Message,mtError,[mbOK],0) end end
 end else if Ext='.m' then begin
  try ExportOctave(Editor.Text,CurrentFile,Destination); Status.Caption:=UIString('Exported Octave script')+': '+Destination
  except on E:Exception do begin MarkError(E.Message); MessageDlg(E.Message,mtError,[mbOK],0) end end;
 end else if Ext='.pdf' then begin
 if LastPDF='' then begin MessageDlg('Render the document successfully before exporting PDF.',mtInformation,[mbOK],0); Exit end;
 if not CopyFile(LastPDF,Destination) then MessageDlg('Could not copy the PDF.',mtError,[mbOK],0) else Status.Caption:=UIString('Exported')+': '+Destination;
 end else if (Ext='.docx') or (Ext='.odt') then begin
 OfficeJob:=TOfficeExportJob.Create(True); OfficeJob.Language:=RenderLanguage; OfficeJob.FreeOnTerminate:=True;
 OfficeJob.Source:=Editor.Text; OfficeJob.SourceFile:=CurrentFile; OfficeJob.Destination:=Destination;
 OfficeJob.PandocPath:=ExtractFilePath(Application.ExeName)+'pandoc.exe'; OfficeJob.ShowValues:=SubstituteCheck.Checked;
 OfficeJob.OnTerminate:=@OfficeExportDone; ExportButton.Enabled:=False; Status.Caption:=UIString('Exporting editable document…'); OfficeJob.Start;
 end else MessageDlg('Choose a PDF, DOCX or ODT filename.',mtInformation,[mbOK],0);
 finally D.Free end;
end;
procedure TCalcForm.OfficeExportDone(Sender:TObject);
var J:TOfficeExportJob;
begin
 J:=OfficeJob; OfficeJob:=nil; ExportButton.Enabled:=True;
 if J.ErrorText<>'' then begin
 if (J.SourceFile=CurrentFile) and (J.Source=Editor.Text) then MarkError(J.ErrorText);
 Status.Caption:=UIString('Export failed')+': '+J.ErrorText; MessageDlg('Could not export the editable document: '+J.ErrorText,mtError,[mbOK],0) end
 else Status.Caption:=UIString('Exported editable document')+': '+J.Destination;
end;
procedure TCalcForm.Closing(Sender:TObject; var CanClose:Boolean);
begin CanClose:=MayLeave; if CanClose then try SaveProgramState except on E:Exception do Status.Caption:=UIString('Could not save application state')+': '+E.Message end end;
end.
