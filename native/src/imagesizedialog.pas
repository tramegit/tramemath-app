unit ImageSizeDialog;
{$mode objfpc}{$H+}
interface
uses Classes, SysUtils, Forms, Controls, StdCtrls, Graphics, LCLType;
type
 TImageSizeDialog=class(TForm)
 private
  ErrorLabel:TLabel;
  procedure ApplyClick(Sender:TObject);
  procedure WidthChanged(Sender:TObject);
 public
  WidthEdit:TEdit;
  constructor Create(AOwner:TComponent); override;
 end;
implementation
uses ImageSyntax;
constructor TImageSizeDialog.Create(AOwner:TComponent);
var LabelControl,Help:TLabel; ApplyButton,CancelButton:TButton;
begin
 inherited CreateNew(AOwner); Caption:='Image Size'; Position:=poOwnerFormCenter; BorderStyle:=bsDialog; ClientWidth:=460; ClientHeight:=230;
 Font.Name:='DejaVu Sans'; Font.Size:=10;
 LabelControl:=TLabel.Create(Self); LabelControl.Parent:=Self; LabelControl.SetBounds(20,18,420,24); LabelControl.Caption:='Width';
 WidthEdit:=TEdit.Create(Self); WidthEdit.Parent:=Self; WidthEdit.SetBounds(20,45,420,30); WidthEdit.Text:='85%';
 Help:=TLabel.Create(Self); Help.Parent:=Self; Help.AutoSize:=False; Help.SetBounds(20,85,420,50); Help.WordWrap:=True;
 Help.Caption:='Examples: 50%, 80mm, 8cm, 3in or 240pt. Percentages refer to the text width. Aspect ratio is always preserved.';
 ErrorLabel:=TLabel.Create(Self); ErrorLabel.Parent:=Self; ErrorLabel.AutoSize:=False; ErrorLabel.SetBounds(20,136,420,35); ErrorLabel.WordWrap:=True; ErrorLabel.Font.Color:=clMaroon;
 ApplyButton:=TButton.Create(Self); ApplyButton.Parent:=Self; ApplyButton.SetBounds(200,184,112,32); ApplyButton.Caption:='Apply'; ApplyButton.Default:=True; ApplyButton.OnClick:=@ApplyClick;
 CancelButton:=TButton.Create(Self); CancelButton.Parent:=Self; CancelButton.SetBounds(328,184,112,32); CancelButton.Caption:='Cancel'; CancelButton.Cancel:=True; CancelButton.ModalResult:=mrCancel;
 WidthEdit.OnChange:=@WidthChanged; ActiveControl:=WidthEdit;
end;
procedure TImageSizeDialog.WidthChanged(Sender:TObject);
begin ErrorLabel.Caption:='' end;
procedure TImageSizeDialog.ApplyClick(Sender:TObject);
begin
 try WidthEdit.Text:=NormalizeImageWidth(WidthEdit.Text); ModalResult:=mrOK
 except on E:Exception do begin ErrorLabel.Caption:=E.Message; ActiveControl:=WidthEdit end end;
end;
end.
