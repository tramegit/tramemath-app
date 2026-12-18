unit ImageSizeDialog;
{$mode objfpc}{$H+}
interface
uses Classes,SysUtils,Forms,Controls,StdCtrls,ExtCtrls,Graphics,Spin,ImageSyntax;
type
 TImageSizeDialog=class(TForm)
 private
  ErrorLabel:TLabel;
  Original:TImageReference;
  Folder,OldName:string;
  InitialWidth:Integer;
  procedure ApplyClick(Sender:TObject);
 public
  NameEdit,DescriptionEdit:TEdit;
  WidthEdit:TSpinEdit;
  Alignment:TRadioGroup;
  constructor Create(AOwner:TComponent); override;
  procedure LoadImage(const Directory:string; const Ref:TImageReference; Pasting:Boolean);
  function Reference:string;
  function Target:string;
 end;
implementation
uses InterfaceText,WorkspaceFiles,Math;
const Positions:array[0..2] of string=('left','center','right');
constructor TImageSizeDialog.Create(AOwner:TComponent);
var B:TButton;
 procedure LabelAt(const S:string; Y:Integer);
 var L:TLabel;
 begin L:=TLabel.Create(Self); L.Parent:=Self; L.SetBounds(18,Y+5,112,24); L.Caption:=S end;
 function Field(Y:Integer):TEdit;
 begin Result:=TEdit.Create(Self); Result.Parent:=Self; Result.SetBounds(142,Y,378,30) end;
begin
 inherited CreateNew(AOwner); Caption:='Image'; Position:=poOwnerFormCenter; BorderStyle:=bsDialog;
 ClientWidth:=540; ClientHeight:=316; Font.Name:='DejaVu Sans'; Font.Size:=10;
 LabelAt('Filename',16); NameEdit:=Field(16);
 LabelAt('Description',57); DescriptionEdit:=Field(57);
 LabelAt('Width (%)',98); WidthEdit:=TSpinEdit.Create(Self); WidthEdit.Parent:=Self;
 WidthEdit.SetBounds(142,98,112,30); WidthEdit.MaxValue:=500; WidthEdit.MinValue:=10;
 Alignment:=TRadioGroup.Create(Self); Alignment.Parent:=Self; Alignment.Caption:='Position';
 Alignment.SetBounds(18,140,502,69); Alignment.Columns:=3;
 Alignment.Items.Add(UIString('Left')); Alignment.Items.Add(UIString('Center')); Alignment.Items.Add(UIString('Right')); Alignment.ItemIndex:=1;
 ErrorLabel:=TLabel.Create(Self); ErrorLabel.Parent:=Self; ErrorLabel.AutoSize:=False;
 ErrorLabel.SetBounds(18,218,502,47); ErrorLabel.WordWrap:=True; ErrorLabel.Font.Color:=clRed;
 B:=TButton.Create(Self); B.Parent:=Self; B.SetBounds(280,268,112,32); B.Caption:='Apply'; B.Default:=True; B.OnClick:=@ApplyClick;
 B:=TButton.Create(Self); B.Parent:=Self; B.SetBounds(408,268,112,32); B.Caption:='Cancel'; B.Cancel:=True; B.ModalResult:=mrCancel;
 ActiveControl:=NameEdit;
end;
procedure TImageSizeDialog.LoadImage(const Directory:string; const Ref:TImageReference; Pasting:Boolean);
var I:Integer;
begin
 Original:=Ref; Folder:=IncludeTrailingPathDelimiter(ExpandFileName(Directory));
 NameEdit.Text:=ExtractFileName(Ref.Target); DescriptionEdit.Text:=Ref.AltText;
 if Pasting then Caption:='Paste Image' else OldName:=NameEdit.Text;
 for I:=0 to 2 do if Ref.Alignment=Positions[I] then Alignment.ItemIndex:=I;
 InitialWidth:=85;
 if Ref.Width.EndsWith('%') then InitialWidth:=EnsureRange(StrToIntDef(Copy(Ref.Width,1,Length(Ref.Width)-1),85),10,500);
 WidthEdit.Value:=InitialWidth;
 if Ref.Width<>IntToStr(InitialWidth)+'%' then begin
  WidthEdit.Hint:='Current width: '+Ref.Width+'. Change the value to replace it with a percentage.'; WidthEdit.ShowHint:=True;
 end;
end;
function TImageSizeDialog.Target:string;
begin Result:=ExtractFilePath(Original.Target)+Trim(NameEdit.Text) end;
function TImageSizeDialog.Reference:string;
var W:string;
begin
 W:=IntToStr(WidthEdit.Value)+'%';
 if (WidthEdit.Value=InitialWidth) and (Original.Width<>'') then W:=Original.Width;
 Result:='!['+DescriptionEdit.Text+']('+Target+'){width='+W+'; align='+#39+Positions[Alignment.ItemIndex]+#39+'}';
end;
procedure TImageSizeDialog.ApplyClick(Sender:TObject);
var N,Ext,Dir:string;
begin
 try
  N:=Trim(NameEdit.Text); Ext:=ExtractFileExt(Original.Target);
  if (N<>'') and (ExtractFileExt(N)='') then N+=Ext;
  NameEdit.Text:=N;
  if Pos('](',DescriptionEdit.Text)>0 then raise Exception.Create('The description cannot contain ](.');
  if N<>OldName then begin
   if (N='') or (ExtractFileName(N)<>N) or (Pos('(',N)>0) or (Pos(')',N)>0) then raise Exception.Create('Enter a valid image filename.');
   Dir:=IncludeTrailingPathDelimiter(ExpandFileName(Folder+ExtractFilePath(Original.Target)));
   if (Copy(Dir,1,Length(Folder))<>Folder) or (ExtractFilePath(Original.Target)<>'') then raise Exception.Create('Rename images in the document folder only.');
   NewWorkspacePath(Dir,N,LowerCase(Ext));
  end;
  ModalResult:=mrOK
 except on E:Exception do ErrorLabel.Caption:=E.Message end;
end;
end.
