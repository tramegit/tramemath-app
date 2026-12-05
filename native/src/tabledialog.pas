unit TableDialog;
{$mode objfpc}{$H+}
interface
uses Classes,SysUtils,Forms,Controls,StdCtrls,ExtCtrls,Grids,Spin,TableSyntax;
type
 TTableDialog=class(TForm)
 private
  Model:TMarkdownTable; FUpdating,FReplaceExisting:Boolean; ColumnAlignment:TComboBox; SelectedCol,SelectedRow:Integer;
  TemplatePaths,TemplateErrors:TStringList; TemplateFolder,LoadedTemplatePath:string; TemplateStatus:TLabel;
  procedure SaveTemplate(Sender:TObject);
  procedure LoadTemplate(Sender:TObject);
  procedure UpdateTemplate(Sender:TObject);
  procedure RenameTemplate(Sender:TObject);
  procedure DeleteTemplate(Sender:TObject);
  procedure RefreshTemplateClick(Sender:TObject);
  procedure OpenTemplateFolder(Sender:TObject);
  procedure FillGrid;
  procedure SaveGrid;
  procedure DimensionsChanged(Sender:TObject);
  procedure FixedChanged(Sender:TObject);
  procedure AlignmentChanged(Sender:TObject);
  procedure SelectCell(Sender:TObject; ACol,ARow:Integer; var CanSelect:Boolean);
  procedure ApplyClick(Sender:TObject);
  procedure NewClick(Sender:TObject);
  procedure GridMouseDown(Sender:TObject; Button:TMouseButton; Shift:TShiftState; X,Y:Integer);
  procedure CellChanged(Sender:TObject);
  procedure ShowCell(ACol,ARow:Integer);
 public
  Grid:TStringGrid; RowsSpin,ColsSpin,FixedRowsSpin,FixedColsSpin:TSpinEdit;
  DescriptionEdit,CellEdit:TEdit;
  TemplateList:TListBox; SaveTemplateButton,LoadTemplateButton,DeleteTemplateButton,UpdateTemplateButton,RenameTemplateButton:TButton;
  constructor Create(AOwner:TComponent); override;
  destructor Destroy; override;
  procedure LoadTable(Table:TMarkdownTable);
  function MarkdownText:string;
  function ReplacesExisting:Boolean;
  procedure RefreshTemplates(const SelectPath:string='');
 end;
implementation
uses TableLibrary,Dialogs,LCLIntf;
constructor TTableDialog.Create(AOwner:TComponent);
var TopBar,BottomBar,CaptionBar,Footer,LibraryPanel,LibraryFooter:TPanel; Button:TButton; LabelControl:TLabel; LibraryButtons:TFlowPanel;
 function LibraryButton(const Name,Title:string; Handler:TNotifyEvent):TButton;
 begin
 Result:=TButton.Create(Self); Result.Name:=Name; Result.Parent:=LibraryButtons; Result.Caption:=Title;
 Result.SetBounds(0,0,104,29); Result.BorderSpacing.Around:=3; Result.OnClick:=Handler;
 end;
 function Count(const Name,Title:string; X,Y,Value,Limit:Integer):TSpinEdit;
 begin
 LabelControl:=TLabel.Create(Self); LabelControl.Parent:=TopBar; LabelControl.SetBounds(X,Y+6,100,22); LabelControl.Caption:=Title;
 Result:=TSpinEdit.Create(Self); Result.Name:=Name; Result.Parent:=TopBar; Result.SetBounds(X+105,Y,65,29); Result.MinValue:=0; Result.MaxValue:=Limit; Result.Value:=Value;
 end;
begin
 inherited CreateNew(AOwner); Caption:='Table'; Position:=poOwnerFormCenter; Width:=1060; Height:=640; Constraints.MinWidth:=820; Constraints.MinHeight:=480;
 TemplatePaths:=TStringList.Create; TemplateErrors:=TStringList.Create; TemplateFolder:=PersonalTablesDirectory;
 Font.Name:='DejaVu Sans'; Font.Size:=10;
 TopBar:=TPanel.Create(Self); TopBar.Parent:=Self; TopBar.Align:=alTop; TopBar.Height:=90; TopBar.Caption:=''; TopBar.BevelOuter:=bvNone;
 TopBar.BorderSpacing.Left:=8; TopBar.BorderSpacing.Right:=8; TopBar.BorderSpacing.Top:=6;
 RowsSpin:=Count('TableRows','Rows',12,8,4,500); RowsSpin.MinValue:=1;
 ColsSpin:=Count('TableColumns','Columns',198,8,3,50); ColsSpin.MinValue:=1;
 FixedRowsSpin:=Count('TableFixedRows','Fixed rows',12,47,1,3);
 FixedColsSpin:=Count('TableFixedColumns','Fixed columns',198,47,0,2);
 LabelControl:=TLabel.Create(Self); LabelControl.Parent:=TopBar; LabelControl.SetBounds(392,14,145,22); LabelControl.Caption:='Column alignment';
 ColumnAlignment:=TComboBox.Create(Self); ColumnAlignment.Name:='TableAlignment'; ColumnAlignment.Parent:=TopBar; ColumnAlignment.SetBounds(540,8,90,29); ColumnAlignment.Style:=csDropDownList;
 ColumnAlignment.Items.Add('Left'); ColumnAlignment.Items.Add('Center'); ColumnAlignment.Items.Add('Right'); ColumnAlignment.ItemIndex:=0; ColumnAlignment.OnChange:=@AlignmentChanged;
 LabelControl:=TLabel.Create(Self); LabelControl.Name:='TableCellValueLabel'; LabelControl.Parent:=TopBar; LabelControl.SetBounds(392,53,100,22); LabelControl.Caption:='Cell value';
 CellEdit:=TEdit.Create(Self); CellEdit.Name:='TableCellValue'; CellEdit.Parent:=TopBar; CellEdit.SetBounds(490,47,540,29); CellEdit.Anchors:=[akLeft,akTop,akRight]; CellEdit.OnChange:=@CellChanged;
 CellEdit.Hint:='Select any cell, including fixed headers, and edit its value here. Drag grid borders to resize rows or columns.'; CellEdit.ShowHint:=True;
 Footer:=TPanel.Create(Self); Footer.Parent:=Self; Footer.Align:=alBottom; Footer.Height:=118; Footer.Caption:=''; Footer.BevelOuter:=bvNone;
 BottomBar:=TPanel.Create(Self); BottomBar.Parent:=Footer; BottomBar.Align:=alBottom; BottomBar.Height:=48; BottomBar.Caption:=''; BottomBar.BevelOuter:=bvNone;
 Button:=TButton.Create(Self); Button.Parent:=BottomBar; Button.Align:=alLeft; Button.BorderSpacing.Around:=8; Button.Width:=110; Button.Caption:='New table'; Button.OnClick:=@NewClick;
 Button:=TButton.Create(Self); Button.Parent:=BottomBar; Button.Align:=alRight; Button.BorderSpacing.Around:=8; Button.Width:=100; Button.Caption:='Cancel'; Button.Cancel:=True; Button.ModalResult:=mrCancel;
 Button:=TButton.Create(Self); Button.Parent:=BottomBar; Button.Align:=alRight; Button.BorderSpacing.Around:=8; Button.Width:=100; Button.Caption:='Apply'; Button.Default:=True; Button.OnClick:=@ApplyClick;
 CaptionBar:=TPanel.Create(Self); CaptionBar.Parent:=Footer; CaptionBar.Align:=alTop; CaptionBar.Height:=70; CaptionBar.Caption:=''; CaptionBar.BevelOuter:=bvNone;
 LabelControl:=TLabel.Create(Self); LabelControl.Parent:=CaptionBar; LabelControl.Align:=alTop; LabelControl.BorderSpacing.Around:=8; LabelControl.Caption:='Table description (optional)';
 DescriptionEdit:=TEdit.Create(Self); DescriptionEdit.Name:='TableDescription'; DescriptionEdit.Parent:=CaptionBar; DescriptionEdit.Align:=alTop; DescriptionEdit.Top:=30; DescriptionEdit.BorderSpacing.Left:=8; DescriptionEdit.BorderSpacing.Right:=8;
 LibraryPanel:=TPanel.Create(Self); LibraryPanel.Parent:=Self; LibraryPanel.Align:=alLeft; LibraryPanel.Width:=230; LibraryPanel.Caption:=''; LibraryPanel.BevelOuter:=bvNone;
 LabelControl:=TLabel.Create(Self); LabelControl.Parent:=LibraryPanel; LabelControl.Align:=alTop; LabelControl.BorderSpacing.Around:=8; LabelControl.Caption:='Saved tables';
 LibraryFooter:=TPanel.Create(Self); LibraryFooter.Parent:=LibraryPanel; LibraryFooter.Align:=alBottom; LibraryFooter.Height:=198; LibraryFooter.Caption:=''; LibraryFooter.BevelOuter:=bvNone;
 LibraryButtons:=TFlowPanel.Create(Self); LibraryButtons.Parent:=LibraryFooter; LibraryButtons.Align:=alTop; LibraryButtons.AutoSize:=True; LibraryButtons.AutoWrap:=True; LibraryButtons.Caption:=''; LibraryButtons.BevelOuter:=bvNone;
 SaveTemplateButton:=LibraryButton('SaveTableTemplate','Save template',@SaveTemplate);
 SaveTemplateButton.Hint:='Save the current grid as a new template'; SaveTemplateButton.ShowHint:=True;
 LoadTemplateButton:=LibraryButton('LoadTableTemplate','Load',@LoadTemplate);
 UpdateTemplateButton:=LibraryButton('UpdateTableTemplate','Update',@UpdateTemplate);
 UpdateTemplateButton.Hint:='Update the selected template using the current grid, keeping the same file'; UpdateTemplateButton.ShowHint:=True;
 RenameTemplateButton:=LibraryButton('RenameTableTemplate','Rename',@RenameTemplate);
 RenameTemplateButton.Hint:='Rename the selected template description, preserving its cells and layout'; RenameTemplateButton.ShowHint:=True;
 DeleteTemplateButton:=LibraryButton('DeleteTableTemplate','Delete',@DeleteTemplate);
 LibraryButton('RefreshTableTemplates','Refresh',@RefreshTemplateClick); LibraryButton('TableTemplateFolder','Folder…',@OpenTemplateFolder);
 TemplateStatus:=TLabel.Create(Self); TemplateStatus.Parent:=LibraryFooter; TemplateStatus.Align:=alClient; TemplateStatus.Top:=110; TemplateStatus.AutoSize:=False; TemplateStatus.WordWrap:=True; TemplateStatus.BorderSpacing.Around:=8;
 TemplateStatus.Hint:=TemplateFolder; TemplateStatus.ShowHint:=True;
 TemplateList:=TListBox.Create(Self); TemplateList.Name:='SavedTables'; TemplateList.Parent:=LibraryPanel; TemplateList.Align:=alClient; TemplateList.BorderSpacing.Around:=8; TemplateList.OnDblClick:=@LoadTemplate;
 Grid:=TStringGrid.Create(Self); Grid.Name:='TableGrid'; Grid.Parent:=Self; Grid.Align:=alClient; Grid.BorderSpacing.Around:=8;
 Grid.Options:=Grid.Options+[goEditing,goColSizing,goFixedColSizing,goRowSizing,goTabs,goAlwaysShowEditor]; Grid.DefaultColWidth:=160; Grid.DefaultRowHeight:=30;
 Grid.OnSelectCell:=@SelectCell; Grid.OnMouseDown:=@GridMouseDown; RowsSpin.OnChange:=@DimensionsChanged; ColsSpin.OnChange:=@DimensionsChanged;
 FixedRowsSpin.OnChange:=@FixedChanged; FixedColsSpin.OnChange:=@FixedChanged;
 LoadTable(nil);
 RefreshTemplates;
end;
destructor TTableDialog.Destroy;
begin TemplateErrors.Free; TemplatePaths.Free; Model.Free; inherited end;
procedure TTableDialog.SaveGrid;
var I,J:Integer;
begin
 Grid.EditorMode:=False;
 for I:=0 to Model.Rows.Count-1 do for J:=0 to Model.ColumnCount-1 do Model.SetCell(I,J,Grid.Cells[J,I]);
 for J:=0 to Model.ColumnCount-1 do begin
 if Grid.ColWidths[J]<1 then Model.Widths[J]:='1' else Model.Widths[J]:=IntToStr(Grid.ColWidths[J]);
 end;
 Model.Caption:=DescriptionEdit.Text;
end;
procedure TTableDialog.FillGrid;
var I,J:Integer;
begin
 FUpdating:=True;
 try
 Grid.FixedRows:=0; Grid.FixedCols:=0; Grid.RowCount:=Model.Rows.Count; Grid.ColCount:=Model.ColumnCount;
 RowsSpin.Value:=Grid.RowCount; ColsSpin.Value:=Grid.ColCount;
 FixedRowsSpin.MaxValue:=Grid.RowCount-1; FixedColsSpin.MaxValue:=Grid.ColCount-1;
 FixedRowsSpin.Value:=Model.FixedRows; FixedColsSpin.Value:=Model.FixedCols;
 Grid.FixedRows:=FixedRowsSpin.Value; Grid.FixedCols:=FixedColsSpin.Value;
 Model.FixedRows:=Grid.FixedRows; Model.FixedCols:=Grid.FixedCols;
 for I:=0 to Model.Rows.Count-1 do for J:=0 to Model.ColumnCount-1 do Grid.Cells[J,I]:=Model.Cell(I,J);
 for J:=0 to Model.ColumnCount-1 do Grid.ColWidths[J]:=StrToInt(Model.Widths[J]);
 DescriptionEdit.Text:=Model.Caption;
 ShowCell(Grid.Col,Grid.Row);
 finally FUpdating:=False end;
end;
procedure TTableDialog.LoadTable(Table:TMarkdownTable);
var I:Integer;
begin
 FreeAndNil(Model);
 LoadedTemplatePath:='';
 FReplaceExisting:=(Table<>nil) and (Table.StartLine>=0);
 if Table<>nil then Model:=Table.CopyTable else begin
 Model:=TMarkdownTable.Create; Model.Resize(4,3);
 for I:=0 to 2 do Model.SetCell(0,I,'Column '+IntToStr(I+1));
 end;
 FillGrid;
end;
procedure TTableDialog.DimensionsChanged(Sender:TObject);
begin if FUpdating then Exit; SaveGrid; Model.Resize(RowsSpin.Value,ColsSpin.Value); FillGrid end;
procedure TTableDialog.FixedChanged(Sender:TObject);
begin
 if FUpdating then Exit; Model.FixedRows:=FixedRowsSpin.Value; Model.FixedCols:=FixedColsSpin.Value;
 Grid.FixedRows:=Model.FixedRows; Grid.FixedCols:=Model.FixedCols;
end;
procedure TTableDialog.AlignmentChanged(Sender:TObject);
begin if FUpdating then Exit; Model.Alignments[SelectedCol]:=LowerCase(ColumnAlignment.Text) end;
procedure TTableDialog.ShowCell(ACol,ARow:Integer);
begin
 SelectedCol:=ACol; SelectedRow:=ARow; CellEdit.Text:=Grid.Cells[ACol,ARow];
 case Model.Alignments[ACol] of 'center':ColumnAlignment.ItemIndex:=1; 'right':ColumnAlignment.ItemIndex:=2; else ColumnAlignment.ItemIndex:=0 end;
end;
procedure TTableDialog.CellChanged(Sender:TObject);
begin if not FUpdating then begin Grid.EditorMode:=False; Grid.Cells[SelectedCol,SelectedRow]:=CellEdit.Text end end;
procedure TTableDialog.GridMouseDown(Sender:TObject; Button:TMouseButton; Shift:TShiftState; X,Y:Integer);
var C,R:Integer;
begin
 Grid.MouseToCell(X,Y,C,R); if (C<0) or (R<0) then Exit;
 FUpdating:=True; try ShowCell(C,R) finally FUpdating:=False end;
end;
procedure TTableDialog.SelectCell(Sender:TObject; ACol,ARow:Integer; var CanSelect:Boolean);
begin
 if FUpdating or (Model=nil) then Exit;
 FUpdating:=True; try ShowCell(ACol,ARow) finally FUpdating:=False end;
end;
procedure TTableDialog.ApplyClick(Sender:TObject);
begin SaveGrid; ModalResult:=mrOK end;
procedure TTableDialog.NewClick(Sender:TObject);
begin LoadTable(nil) end;
function TTableDialog.MarkdownText:string;
begin SaveGrid; Result:=Model.Markdown end;
function TTableDialog.ReplacesExisting:Boolean;
begin Result:=FReplaceExisting end;
procedure TTableDialog.RefreshTemplates(const SelectPath:string);
begin
 try
 if not ForceDirectories(TemplateFolder) then raise Exception.Create('Could not create the table template folder.');
 ListTableTemplates(TemplateFolder,TemplateList.Items,TemplatePaths,TemplateErrors);
 TemplateList.ItemIndex:=TemplatePaths.IndexOf(SelectPath);
 if (TemplateList.ItemIndex<0) and (TemplateList.Count>0) then TemplateList.ItemIndex:=0;
 LoadTemplateButton.Enabled:=TemplateList.Count>0; DeleteTemplateButton.Enabled:=TemplateList.Count>0;
 UpdateTemplateButton.Enabled:=TemplateList.Count>0; RenameTemplateButton.Enabled:=TemplateList.Count>0;
 TemplateStatus.Caption:=IntToStr(TemplateList.Count)+' saved table(s).';
 if TemplateErrors.Count>0 then TemplateStatus.Caption:=TemplateStatus.Caption+LineEnding+'Invalid template: '+TemplateErrors[0];
 except on E:Exception do TemplateStatus.Caption:=E.Message end;
end;
procedure TTableDialog.SaveTemplate(Sender:TObject);
var Description,Path:string;
begin
 try
 if Trim(DescriptionEdit.Text)='' then begin
 Description:=''; if not InputQuery('Save table template','Table description:',Description) then Exit;
 DescriptionEdit.Text:=Trim(Description);
 end;
 SaveGrid; Path:=SaveTableTemplate(Model,TemplateFolder); LoadedTemplatePath:=Path; RefreshTemplates(Path);
 except on E:Exception do MessageDlg('Could not save table template: '+E.Message,mtError,[mbOK],0) end;
end;
procedure TTableDialog.LoadTemplate(Sender:TObject);
var Table:TMarkdownTable; ReplaceExisting:Boolean; Path:string;
begin
 if TemplateList.ItemIndex<0 then Exit;
 try
 Path:=TemplatePaths[TemplateList.ItemIndex]; Table:=LoadTableTemplate(Path);
 try ReplaceExisting:=FReplaceExisting; LoadTable(Table); FReplaceExisting:=ReplaceExisting; LoadedTemplatePath:=Path finally Table.Free end;
 except on E:Exception do MessageDlg('Could not load table template: '+E.Message,mtError,[mbOK],0) end;
end;
procedure TTableDialog.UpdateTemplate(Sender:TObject);
var Path:string;
begin
 if TemplateList.ItemIndex<0 then Exit;
 try
 Path:=TemplatePaths[TemplateList.ItemIndex]; SaveGrid; UpdateTableTemplate(Model,Path,TemplateFolder);
 LoadedTemplatePath:=Path; RefreshTemplates(Path); TemplateStatus.Caption:='Selected table updated.';
 except on E:Exception do MessageDlg('Could not update table template: '+E.Message,mtError,[mbOK],0) end;
end;
procedure TTableDialog.RenameTemplate(Sender:TObject);
var Path,Description,PreviousDescription:string; Table:TMarkdownTable;
begin
 if TemplateList.ItemIndex<0 then Exit;
 try
 Path:=TemplatePaths[TemplateList.ItemIndex]; Table:=LoadTableTemplate(Path);
 try PreviousDescription:=Table.Caption finally Table.Free end;
 Description:=PreviousDescription;
 if not InputQuery('Rename table template','Description:',Description) then Exit;
 Description:=Trim(Description); RenameTableTemplateDescription(Path,TemplateFolder,Description);
 if (LoadedTemplatePath=Path) and (DescriptionEdit.Text=PreviousDescription) then DescriptionEdit.Text:=Description;
 RefreshTemplates(Path); TemplateStatus.Caption:='Table description renamed.';
 except on E:Exception do MessageDlg('Could not rename table template: '+E.Message,mtError,[mbOK],0) end;
end;
procedure TTableDialog.DeleteTemplate(Sender:TObject);
begin
 if TemplateList.ItemIndex<0 then Exit;
 if MessageDlg('Delete the saved table "'+TemplateList.Items[TemplateList.ItemIndex]+'"?',mtConfirmation,[mbYes,mbNo],0)<>mrYes then Exit;
 try
 DeleteTableTemplate(TemplatePaths[TemplateList.ItemIndex],TemplateFolder);
 if LoadedTemplatePath=TemplatePaths[TemplateList.ItemIndex] then LoadedTemplatePath:='';
 RefreshTemplates;
 except on E:Exception do MessageDlg('Could not delete table template: '+E.Message,mtError,[mbOK],0) end;
end;
procedure TTableDialog.RefreshTemplateClick(Sender:TObject);
begin RefreshTemplates end;
procedure TTableDialog.OpenTemplateFolder(Sender:TObject);
begin if ForceDirectories(TemplateFolder) then OpenDocument(TemplateFolder) end;
end.
