unit MetadataDialog;
{$mode objfpc}{$H+}
interface
uses Classes, SysUtils, Forms, Controls, StdCtrls, Graphics, CalcMetadata, LCLType, DarkControls,Dialogs;
type
 TMetadataDialog=class(TForm)
 private
  procedure ApplyClick(Sender:TObject);
  procedure CancelClick(Sender:TObject);
  procedure Shortcut(Sender:TObject; var Key:Word; Shift:TShiftState);
  procedure BrowseImage(Sender:TObject);
 public
  TitleEdit,SubtitleEdit,AuthorEdit,DateEdit:TEdit;
  ProjectEdit,CompanyEdit,RevisionEdit,ClientEdit,CoverImageEdit,ClientImageEdit:TEdit;
  CoverCheck:TCheckBox; LanguageCombo:TComboBox; DocumentDirectory:string;
  constructor Create(AOwner:TComponent); override;
  procedure LoadMetadata(const M:TDocumentMetadata);
  function EditedMetadata:TDocumentMetadata;
 end;
implementation
constructor TMetadataDialog.Create(AOwner:TComponent);
var OKButton,CancelButton:TDarkCommand; Help,LanguageLabel:TLabel; Browse:TButton;
 function Field(const CaptionText:string; X,Y,W:Integer):TEdit;
 var LabelControl:TLabel;
 begin
 LabelControl:=TLabel.Create(Self); LabelControl.Parent:=Self; LabelControl.SetBounds(X,Y,W,20); LabelControl.Caption:=CaptionText;
 Result:=TEdit.Create(Self); Result.Parent:=Self; Result.SetBounds(X,Y+23,W,28);
 Result.Color:=clWindow; Result.Font.Color:=clBtnText;
 end;
begin
 inherited CreateNew(AOwner); Caption:='Document information'; Position:=poOwnerFormCenter;
 BorderStyle:=bsDialog; ClientWidth:=800; ClientHeight:=574; Color:=clBtnFace; Font.Name:='DejaVu Sans'; Font.Size:=10; Font.Color:=clBtnText; KeyPreview:=True; OnKeyDown:=@Shortcut;
 TitleEdit:=Field('Title',20,16,760); SubtitleEdit:=Field('Subtitle',20,80,760);
 AuthorEdit:=Field('Author',20,144,370); DateEdit:=Field('Date (text or YYYY-MM-DD)',410,144,370);
 ProjectEdit:=Field('Project',20,208,370); RevisionEdit:=Field('Revision',410,208,370);
 CompanyEdit:=Field('Company',20,272,370); ClientEdit:=Field('Client / client description',410,272,370);
 CoverImageEdit:=Field('Company / cover logo (cover-image)',20,336,330);
 ClientImageEdit:=Field('Client logo (client-image)',410,336,330);
 Browse:=TButton.Create(Self); Browse.Parent:=Self; Browse.SetBounds(358,358,32,29); Browse.Caption:='…'; Browse.Tag:=0; Browse.OnClick:=@BrowseImage; Browse.Hint:='Choose the company or cover logo from the document folder'; Browse.ShowHint:=True;
 Browse:=TButton.Create(Self); Browse.Parent:=Self; Browse.SetBounds(748,358,32,29); Browse.Caption:='…'; Browse.Tag:=1; Browse.OnClick:=@BrowseImage; Browse.Hint:='Choose the client logo from the document folder'; Browse.ShowHint:=True;
 CoverCheck:=TCheckBox.Create(Self); CoverCheck.Name:='CoverPage'; CoverCheck.Parent:=Self; CoverCheck.SetBounds(20,416,190,24); CoverCheck.Caption:='Cover page'; CoverCheck.Hint:='Insert or remove @cover. The cover has no page number; the following page starts at 1.'; CoverCheck.ShowHint:=True;
 LanguageLabel:=TLabel.Create(Self); LanguageLabel.Parent:=Self; LanguageLabel.SetBounds(260,420,110,20); LanguageLabel.Caption:='Field language';
 LanguageCombo:=TComboBox.Create(Self); LanguageCombo.Name:='DocumentLanguage'; LanguageCombo.Parent:=Self; LanguageCombo.SetBounds(380,412,250,29); LanguageCombo.Style:=csDropDownList;
 LanguageCombo.Items.Add('English (en)'); LanguageCombo.Items.Add('Portuguese (pt)'); LanguageCombo.Items.Add('Spanish (es)'); LanguageCombo.ItemIndex:=0;
 LanguageCombo.Hint:='Language of generated cover labels. Your text and the application interface are not translated.'; LanguageCombo.ShowHint:=True;
 Help:=TLabel.Create(Self); Help.Parent:=Self; Help.AutoSize:=False; Help.SetBounds(20,452,760,48); Help.WordWrap:=True;
 Help.Caption:='Optional fields are omitted when empty. Logos use paths relative to the document folder. The cover adapts to Portrait or Landscape and is excluded from the contents.';
 OKButton:=TDarkCommand.Create(Self); OKButton.Parent:=Self; OKButton.SetBounds(536,520,116,34); OKButton.Caption:='Apply'; OKButton.SetIcon(3); OKButton.OnClick:=@ApplyClick;
 CancelButton:=TDarkCommand.Create(Self); CancelButton.Parent:=Self; CancelButton.SetBounds(656,520,124,34); CancelButton.Caption:='Cancel'; CancelButton.SetIcon(5); CancelButton.OnClick:=@CancelClick;
 ActiveControl:=TitleEdit;
end;
procedure TMetadataDialog.ApplyClick(Sender:TObject);
begin ModalResult:=mrOK end;
procedure TMetadataDialog.BrowseImage(Sender:TObject);
var D:TOpenDialog; Root,Path:string;
begin
 if DocumentDirectory='' then begin MessageDlg('Open a document before choosing its logo.',mtInformation,[mbOK],0); Exit end;
 Root:=IncludeTrailingPathDelimiter(ExpandFileName(DocumentDirectory)); D:=TOpenDialog.Create(Self);
 try
 D.Title:='Choose a logo from the document folder'; D.InitialDir:=Root;
 D.Filter:='Images|*.png;*.jpg;*.jpeg;*.svg|All files|*'; D.Options:=D.Options+[ofFileMustExist];
 if not D.Execute then Exit; Path:=ExpandFileName(D.FileName);
 if Copy(Path,1,Length(Root))<>Root then begin MessageDlg('Import or copy the image into the document folder first.',mtInformation,[mbOK],0); Exit end;
 Path:=ExtractRelativePath(Root,Path);
 if TControl(Sender).Tag=0 then CoverImageEdit.Text:=Path else ClientImageEdit.Text:=Path;
 finally D.Free end;
end;
procedure TMetadataDialog.CancelClick(Sender:TObject);
begin ModalResult:=mrCancel end;
procedure TMetadataDialog.Shortcut(Sender:TObject; var Key:Word; Shift:TShiftState);
begin if Key=VK_RETURN then begin ModalResult:=mrOK; Key:=0 end else if Key=VK_ESCAPE then begin ModalResult:=mrCancel; Key:=0 end end;
procedure TMetadataDialog.LoadMetadata(const M:TDocumentMetadata);
begin
 TitleEdit.Text:=M.Title; SubtitleEdit.Text:=M.Subtitle; AuthorEdit.Text:=M.Author; DateEdit.Text:=M.Date;
 ProjectEdit.Text:=M.Project; CompanyEdit.Text:=M.Company; RevisionEdit.Text:=M.Revision; ClientEdit.Text:=M.Client;
 CoverImageEdit.Text:=M.CoverImage; ClientImageEdit.Text:=M.ClientImage; CoverCheck.Checked:=M.CoverPage;
 case M.Language of 'pt':LanguageCombo.ItemIndex:=1; 'es':LanguageCombo.ItemIndex:=2; else LanguageCombo.ItemIndex:=0 end;
end;
function TMetadataDialog.EditedMetadata:TDocumentMetadata;
begin
 Result:=Default(TDocumentMetadata); Result.Title:=TitleEdit.Text; Result.Subtitle:=SubtitleEdit.Text; Result.Author:=AuthorEdit.Text; Result.Date:=DateEdit.Text;
 Result.Project:=ProjectEdit.Text; Result.Company:=CompanyEdit.Text; Result.Revision:=RevisionEdit.Text; Result.Client:=ClientEdit.Text;
 Result.CoverImage:=Trim(CoverImageEdit.Text); Result.ClientImage:=Trim(ClientImageEdit.Text); Result.CoverPage:=CoverCheck.Checked;
 case LanguageCombo.ItemIndex of 1:Result.Language:='pt'; 2:Result.Language:='es'; else Result.Language:='en' end;
end;
end.
