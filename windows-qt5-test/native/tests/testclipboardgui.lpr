program TestClipboardGUI;
{$mode objfpc}{$H+}
uses Interfaces, Forms, Classes, SysUtils, Controls, Graphics, StdCtrls,
 ExtCtrls, SynEdit, MainForm, ImageSizeDialog, Qt5;
type
 TRunner=class
  Window:TCalcForm; Timer,ModalTimer:TTimer; Start:QWord;
  Stage:Integer; CancelPaste,DialogSeen,DialogFailed:Boolean;
  procedure Tick(Sender:TObject);
  procedure HandleDialog(Sender:TObject);
 end;
var Runner:TRunner; Folder:string;
procedure Check(OK:Boolean; const Msg:string);
begin if not OK then raise Exception.Create(Msg) end;
procedure TRunner.HandleDialog(Sender:TObject);
var I,J:Integer; D:TImageSizeDialog;
begin
 for I:=0 to Screen.FormCount-1 do
  if (Screen.Forms[I]<>Window) and Screen.Forms[I].Visible and (fsModal in Screen.Forms[I].FormState) then begin
   ModalTimer.Enabled:=False;
   if not (Screen.Forms[I] is TImageSizeDialog) then begin
    DialogFailed:=True; Screen.Forms[I].ModalResult:=mrCancel; Exit
   end;
   D:=TImageSizeDialog(Screen.Forms[I]); DialogSeen:=True;
   // Clipboard is replaced while dialog is open; snapshot must still be valid.
   QClipboard_clear(QGuiApplication_clipboard());
   if CancelPaste then begin D.ModalResult:=mrCancel; Exit end;
   D.NameEdit.Text:='clipboard-image.png'; D.DescriptionEdit.Text:='Clipboard image';
   D.WidthEdit.Value:=65; D.Alignment.ItemIndex:=2;
   for J:=0 to D.ControlCount-1 do
    if (D.Controls[J] is TButton) and (TButton(D.Controls[J]).Caption='Apply') then begin
     TButton(D.Controls[J]).Click;
     if D.ModalResult<>mrOK then begin DialogFailed:=True; D.ModalResult:=mrCancel end;
     Exit;
    end;
   DialogFailed:=True; D.ModalResult:=mrCancel; Exit;
  end;
end;
procedure TRunner.Tick(Sender:TObject);
var Editor:TSynEdit; Paste,Save,Render:TDarkCommand; Ready:Boolean;
 Original:string; Img:QImageH; Pic:TPicture;
 procedure Visit(C:TControl);
 var J:Integer;
 begin
  if C is TSynEdit then Editor:=TSynEdit(C);
  if (C is TLabel) and (Pos('Preview updated',TLabel(C).Caption)=1) then Ready:=True;
  if C is TDarkCommand then begin
   if C.Caption='Paste Image' then Paste:=TDarkCommand(C);
   if C.Caption='Save' then Save:=TDarkCommand(C);
   if C.Caption='Render' then Render:=TDarkCommand(C);
  end;
  if C is TWinControl then for J:=0 to TWinControl(C).ControlCount-1 do Visit(TWinControl(C).Controls[J]);
 end;
 procedure CopyImage;
 begin
  Img:=QImage_Create(32,16,QImageFormat_ARGB32);
  try QImage_fill(Img,LongWord($FF336699)); QClipboard_setImage(QGuiApplication_clipboard(),Img)
  finally QImage_destroy(Img) end;
 end;
begin
 try
  Check(GetTickCount64-Start<60000,'GUI test timeout: preview not ready');
  Editor:=nil; Paste:=nil; Save:=nil; Render:=nil; Ready:=False; Visit(Window);
  if not Ready then Exit;
  Timer.Enabled:=False;
  Check((Editor<>nil) and (Paste<>nil) and (Save<>nil) and (Render<>nil),'Missing GUI controls');
  if Stage=0 then begin
   Original:=Editor.Text;
   Editor.CaretXY:=Point(1,Editor.Lines.Count);
   CopyImage; CancelPaste:=True; DialogSeen:=False; ModalTimer.Enabled:=True; Paste.Click; ModalTimer.Enabled:=False;
   Check(DialogSeen and not DialogFailed,'Cancel dialog did not open');
   Check(Editor.Text=Original,'Cancel changed source');
   Check(not FileExists(Folder+'clipboard-image.png'),'Cancel created image');
   CopyImage; CancelPaste:=False; DialogSeen:=False; ModalTimer.Enabled:=True; Paste.Click; ModalTimer.Enabled:=False;
   Check(DialogSeen and not DialogFailed,'Paste dialog failed');
   Check(Pos('![Clipboard image](clipboard-image.png){width=65%; align=''right''}',Editor.Text)>0,'Markdown reference missing');
   Pic:=TPicture.Create;
   try Pic.LoadFromFile(Folder+'clipboard-image.png'); Check((Pic.Width=32) and (Pic.Height=16),'Saved PNG dimensions')
   finally Pic.Free end;
   Save.Click; WriteLn('PASS GUI paste, cancel, snapshot, save, Markdown reference');
   Stage:=1; Render.Click; Timer.Enabled:=True;
  end else begin
   WriteLn('PASS GUI preview after paste'); Application.Terminate;
  end;
 except on E:Exception do begin WriteLn('FAIL GUI: ',E.Message); ExitCode:=1; Application.Terminate end end;
end;
var Fixture:TStringList;
begin
 if ParamCount<>1 then Halt(2);
 Folder:=IncludeTrailingPathDelimiter(ExpandFileName(ParamStr(1)));
 if DirectoryExists(Folder) or not ForceDirectories(Folder) then Halt(2);
 Fixture:=TStringList.Create;
 try Fixture.Text:='# Clipboard test'+LineEnding+LineEnding+'>>'+LineEnding+'a=2+3'+LineEnding+'<<'+LineEnding+LineEnding;
 Fixture.SaveToFile(Folder+'clipboard.calc'); finally Fixture.Free end;
 Application.Initialize;
 Runner:=TRunner.Create;
 Application.CreateForm(TCalcForm,Runner.Window); Runner.Window.Show;
 Runner.Timer:=TTimer.Create(nil); Runner.Timer.Interval:=200; Runner.Timer.OnTimer:=@Runner.Tick;
 Runner.ModalTimer:=TTimer.Create(nil); Runner.ModalTimer.Enabled:=False; Runner.ModalTimer.Interval:=150; Runner.ModalTimer.OnTimer:=@Runner.HandleDialog;
 Runner.Start:=GetTickCount64;
 Application.Run;
 Runner.Timer.Free; Runner.ModalTimer.Free; Runner.Free;
end.
