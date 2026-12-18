unit ImportFileDialog;
{$mode objfpc}{$H+}
interface
uses Classes, SysUtils, Forms, Controls, StdCtrls, Dialogs;
type
 TImportFileDialog=class(TForm)
 private
  CalculateOctave,CSVHeader:TCheckBox; CSVSeparator,CSVDecimal:TComboBox; Preview:TMemo; ImportButton,CancelButton:TButton; TargetFolder,AutomaticName:string; FolderLabel,ErrorLabel:TLabel;
  procedure DataChanged(Sender:TObject);
  function Separator:Char;
  function DecimalMark:Char;
  procedure BrowseClick(Sender:TObject);
  procedure SourceChanged(Sender:TObject);
  procedure ImportClick(Sender:TObject);
 public
  SourceEdit,NameEdit:TEdit; ImportedPath:string;
  constructor Create(AOwner:TComponent); override;
  procedure SetFolder(const Folder:string);
 end;
implementation
uses WorkspaceFiles, EngineeringCSV, Graphics;
constructor TImportFileDialog.Create(AOwner:TComponent);
var L:TLabel; B:TButton;
begin
 inherited CreateNew(AOwner); Caption:='Import File'; Position:=poOwnerFormCenter; BorderStyle:=bsDialog; ClientWidth:=600; ClientHeight:=342; Font.Name:='DejaVu Sans'; Font.Size:=10;
 L:=TLabel.Create(Self); L.Parent:=Self; L.SetBounds(20,17,550,20); L.Caption:='Source file (.png, .calc, Octave .m SMath .sm, CSV or TSV)';
 SourceEdit:=TEdit.Create(Self); SourceEdit.Parent:=Self; SourceEdit.SetBounds(20,43,450,30); SourceEdit.OnChange:=@SourceChanged;
 B:=TButton.Create(Self); B.Parent:=Self; B.SetBounds(480,42,100,32); B.Caption:='Browse…'; B.OnClick:=@BrowseClick;
 L:=TLabel.Create(Self); L.Parent:=Self; L.SetBounds(20,91,550,20); L.Caption:='Destination folder';
 FolderLabel:=TLabel.Create(Self); FolderLabel.Parent:=Self; FolderLabel.AutoSize:=False; FolderLabel.SetBounds(20,116,560,35); FolderLabel.WordWrap:=True;
 L:=TLabel.Create(Self); L.Parent:=Self; L.SetBounds(20,156,550,20); L.Caption:='Destination filename';
 NameEdit:=TEdit.Create(Self); NameEdit.Parent:=Self; NameEdit.SetBounds(20,181,560,30);
 CalculateOctave:=TCheckBox.Create(Self); CalculateOctave.Parent:=Self;
 CalculateOctave.SetBounds(20,218,550,26); CalculateOctave.Visible:=False;
 CalculateOctave.Caption:='Import as calculation (supported Octave syntax only)';
 CalculateOctave.ShowHint:=True; CalculateOctave.Hint:='Leave unchecked to show the source without evaluating it.';
 CSVHeader:=TCheckBox.Create(Self); CSVHeader.Parent:=Self; CSVHeader.SetBounds(20,218,160,26); CSVHeader.Caption:='Header row'; CSVHeader.OnChange:=@DataChanged; CSVHeader.Visible:=False;
 CSVSeparator:=TComboBox.Create(Self); CSVSeparator.Parent:=Self; CSVSeparator.SetBounds(185,218,195,28); CSVSeparator.Style:=csDropDownList;
 CSVSeparator.Items.Add('Separator: comma'); CSVSeparator.Items.Add('Separator: semicolon'); CSVSeparator.Items.Add('Separator: tab'); CSVSeparator.ItemIndex:=0; CSVSeparator.OnChange:=@DataChanged; CSVSeparator.Visible:=False;
 CSVDecimal:=TComboBox.Create(Self); CSVDecimal.Parent:=Self; CSVDecimal.SetBounds(390,218,190,28); CSVDecimal.Style:=csDropDownList;
 CSVDecimal.Items.Add('Decimal: point'); CSVDecimal.Items.Add('Decimal: comma'); CSVDecimal.ItemIndex:=0; CSVDecimal.OnChange:=@DataChanged; CSVDecimal.Visible:=False;
 Preview:=TMemo.Create(Self); Preview.Parent:=Self; Preview.SetBounds(20,255,560,135); Preview.ReadOnly:=True; Preview.ScrollBars:=ssAutoBoth; Preview.WordWrap:=False; Preview.Visible:=False;
 ErrorLabel:=TLabel.Create(Self); ErrorLabel.Parent:=Self; ErrorLabel.AutoSize:=False; ErrorLabel.WordWrap:=True; ErrorLabel.Font.Color:=clMaroon; ErrorLabel.SetBounds(20,250,560,38);
 B:=TButton.Create(Self); B.Parent:=Self; B.SetBounds(340,297,110,32); B.Caption:='Import'; ImportButton:=B; B.Hint:='Octave scripts are inserted as code without execution. SMath files are converted and checked before saving. Unsupported regions are reported.'; B.ShowHint:=True; B.Default:=True; B.OnClick:=@ImportClick;
 B:=TButton.Create(Self); B.Parent:=Self; B.SetBounds(470,297,110,32); B.Caption:='Cancel'; CancelButton:=B; B.Cancel:=True; B.ModalResult:=mrCancel;
 ActiveControl:=SourceEdit;
end;
procedure TImportFileDialog.SetFolder(const Folder:string);
begin TargetFolder:=ExpandFileName(Folder); FolderLabel.Caption:=TargetFolder; FolderLabel.Hint:=TargetFolder; FolderLabel.ShowHint:=True end;
procedure TImportFileDialog.SourceChanged(Sender:TObject);
var Suggestion,Ext:string; IsData:Boolean;
begin
 Ext:=LowerCase(ExtractFileExt(SourceEdit.Text)); IsData:=(Ext='.csv') or (Ext='.tsv');
 CSVHeader.Visible:=IsData; CSVSeparator.Visible:=IsData; CSVDecimal.Visible:=IsData; Preview.Visible:=IsData;
 if IsData then begin
  ClientHeight:=487; ErrorLabel.Top:=395; ImportButton.Top:=442; CancelButton.Top:=442;
  if Ext='.tsv' then CSVSeparator.ItemIndex:=2 else CSVSeparator.ItemIndex:=0;
  DataChanged(Sender)
 end else begin ClientHeight:=342; ErrorLabel.Top:=250; ImportButton.Top:=297; CancelButton.Top:=297 end;
 CalculateOctave.Visible:=Ext='.m';
 CalculateOctave.Checked:=False;
 if not IsData then ErrorLabel.Caption:=''; if not IsData and not SupportedWorkspaceFile(SourceEdit.Text) and (LowerCase(ExtractFileExt(SourceEdit.Text))<>'.sm') and (LowerCase(ExtractFileExt(SourceEdit.Text))<>'.m') then Exit;
 Suggestion:=SuggestedImportName(TargetFolder,SourceEdit.Text);
 if (NameEdit.Text='') or (NameEdit.Text=AutomaticName) then NameEdit.Text:=Suggestion;
 AutomaticName:=Suggestion;
end;
function TImportFileDialog.Separator:Char;
begin case CSVSeparator.ItemIndex of 1:Result:=';'; 2:Result:=#9; else Result:=',' end end;
function TImportFileDialog.DecimalMark:Char;
begin if CSVDecimal.ItemIndex=1 then Result:=',' else Result:='.' end;
procedure TImportFileDialog.DataChanged(Sender:TObject);
var S:string;
begin
 if not Preview.Visible then Exit;
 Preview.Clear; ErrorLabel.Caption:='';
 if not FileExists(SourceEdit.Text) then Exit;
 try S:=ImportDelimited(SourceEdit.Text,CSVHeader.Checked,Separator,DecimalMark); Preview.Text:=Copy(S,1,8000)
 except on E:Exception do ErrorLabel.Caption:=E.Message end
end;
procedure TImportFileDialog.BrowseClick(Sender:TObject);
var D:TOpenDialog;
begin
 D:=TOpenDialog.Create(Self);
 try D.Title:='Import File'; D.Filter:='Supported files|*.calc;*.png;*.sm;*.CALC;*.PNG;*.SM;*.m;*.M;*.csv;*.CSV;*.tsv;*.TSV|Delimited data|*.csv;*.CSV;*.tsv;*.TSV|Octave script|*.m;*.M|SMath worksheets (convert to .calc)|*.sm;*.SM|Calculation files|*.calc;*.CALC|PNG images|*.png;*.PNG'; D.Options:=D.Options+[ofFileMustExist]; if D.Execute then SourceEdit.Text:=D.FileName finally D.Free end;
end;
procedure TImportFileDialog.ImportClick(Sender:TObject);
begin
 try ImportedPath:=ImportWorkspaceFile(Trim(SourceEdit.Text),TargetFolder,Trim(NameEdit.Text),CalculateOctave.Checked,CSVHeader.Checked,Separator,DecimalMark); ModalResult:=mrOK
 except on E:Exception do ErrorLabel.Caption:=E.Message end;
end;
end.
