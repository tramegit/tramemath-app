unit ImportFileDialog;
{$mode objfpc}{$H+}
interface
uses Classes, SysUtils, Forms, Controls, StdCtrls, Dialogs;
type
 TImportFileDialog=class(TForm)
 private
  TargetFolder,AutomaticName:string; FolderLabel,ErrorLabel:TLabel;
  procedure BrowseClick(Sender:TObject);
  procedure SourceChanged(Sender:TObject);
  procedure ImportClick(Sender:TObject);
 public
  SourceEdit,NameEdit:TEdit; ImportedPath:string;
  constructor Create(AOwner:TComponent); override;
  procedure SetFolder(const Folder:string);
 end;
implementation
uses WorkspaceFiles, Graphics;
constructor TImportFileDialog.Create(AOwner:TComponent);
var L:TLabel; B:TButton;
begin
 inherited CreateNew(AOwner); Caption:='Import File'; Position:=poOwnerFormCenter; BorderStyle:=bsDialog; ClientWidth:=600; ClientHeight:=310; Font.Name:='DejaVu Sans'; Font.Size:=10;
 L:=TLabel.Create(Self); L.Parent:=Self; L.SetBounds(20,17,550,20); L.Caption:='Source file (.png, .calc or SMath .sm)';
 SourceEdit:=TEdit.Create(Self); SourceEdit.Parent:=Self; SourceEdit.SetBounds(20,43,450,30); SourceEdit.OnChange:=@SourceChanged;
 B:=TButton.Create(Self); B.Parent:=Self; B.SetBounds(480,42,100,32); B.Caption:='Browse…'; B.OnClick:=@BrowseClick;
 L:=TLabel.Create(Self); L.Parent:=Self; L.SetBounds(20,91,550,20); L.Caption:='Destination folder';
 FolderLabel:=TLabel.Create(Self); FolderLabel.Parent:=Self; FolderLabel.AutoSize:=False; FolderLabel.SetBounds(20,116,560,35); FolderLabel.WordWrap:=True;
 L:=TLabel.Create(Self); L.Parent:=Self; L.SetBounds(20,156,550,20); L.Caption:='Destination filename';
 NameEdit:=TEdit.Create(Self); NameEdit.Parent:=Self; NameEdit.SetBounds(20,181,560,30);
 ErrorLabel:=TLabel.Create(Self); ErrorLabel.Parent:=Self; ErrorLabel.AutoSize:=False; ErrorLabel.WordWrap:=True; ErrorLabel.Font.Color:=clMaroon; ErrorLabel.SetBounds(20,218,560,38);
 B:=TButton.Create(Self); B.Parent:=Self; B.SetBounds(340,265,110,32); B.Caption:='Import'; B.Hint:='SMath files are converted and checked before saving. Unsupported regions are reported.'; B.ShowHint:=True; B.Default:=True; B.OnClick:=@ImportClick;
 B:=TButton.Create(Self); B.Parent:=Self; B.SetBounds(470,265,110,32); B.Caption:='Cancel'; B.Cancel:=True; B.ModalResult:=mrCancel;
 ActiveControl:=SourceEdit;
end;
procedure TImportFileDialog.SetFolder(const Folder:string);
begin TargetFolder:=ExpandFileName(Folder); FolderLabel.Caption:=TargetFolder; FolderLabel.Hint:=TargetFolder; FolderLabel.ShowHint:=True end;
procedure TImportFileDialog.SourceChanged(Sender:TObject);
var Suggestion:string;
begin
 ErrorLabel.Caption:=''; if not SupportedWorkspaceFile(SourceEdit.Text) and (LowerCase(ExtractFileExt(SourceEdit.Text))<>'.sm') then Exit;
 Suggestion:=SuggestedImportName(TargetFolder,SourceEdit.Text);
 if (NameEdit.Text='') or (NameEdit.Text=AutomaticName) then NameEdit.Text:=Suggestion;
 AutomaticName:=Suggestion;
end;
procedure TImportFileDialog.BrowseClick(Sender:TObject);
var D:TOpenDialog;
begin
 D:=TOpenDialog.Create(Self);
 try D.Title:='Import File'; D.Filter:='Supported files|*.calc;*.png;*.sm;*.CALC;*.PNG;*.SM|SMath worksheets (convert to .calc)|*.sm;*.SM|Calculation files|*.calc;*.CALC|PNG images|*.png;*.PNG'; D.Options:=D.Options+[ofFileMustExist]; if D.Execute then SourceEdit.Text:=D.FileName finally D.Free end;
end;
procedure TImportFileDialog.ImportClick(Sender:TObject);
begin
 try ImportedPath:=ImportWorkspaceFile(Trim(SourceEdit.Text),TargetFolder,Trim(NameEdit.Text)); ModalResult:=mrOK
 except on E:Exception do ErrorLabel.Caption:=E.Message end;
end;
end.
