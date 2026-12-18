program TestImages;
{$mode objfpc}{$H+}
uses cthreads, Interfaces, Forms, Classes, SysUtils, Controls, Graphics,
 StdCtrls, ExtCtrls, Menus, Dialogs, SynEdit, ComCtrls, MainForm, WorkspaceBrowser, ClipboardImages, ImageSizeDialog;
type
 TRunner=class
  Window:TCalcForm; Timer,DialogTimer:TTimer; Stage:Integer; Started:QWord;
  ImagePath,DialogReply:string; CancelName:Boolean; SizePass:Integer;
  procedure Tick(Sender:TObject);
  procedure CloseImage(Sender:TObject);
 end;
var Runner:TRunner; Failed:Boolean=False;
procedure TRunner.CloseImage(Sender:TObject);
var I,K:Integer; D:TImageSizeDialog; B:TBitmap; PNG:TPortableNetworkGraphic;
 procedure EditFields(C:TControl);
 var J:Integer;
 begin if C is TEdit then TEdit(C).Text:=DialogReply; if C is TWinControl then for J:=0 to TWinControl(C).ControlCount-1 do EditFields(TWinControl(C).Controls[J]) end;
begin
 for I:=0 to Screen.FormCount-1 do begin
 if (Screen.Forms[I].Caption='Paste Image') or (Screen.Forms[I].Caption='Rename Image') then begin
 DialogTimer.Enabled:=False;
 if CancelName then Screen.Forms[I].ModalResult:=mrCancel else begin if Screen.Forms[I] is TImageSizeDialog then begin
 D:=TImageSizeDialog(Screen.Forms[I]); if DialogReply<>'' then D.NameEdit.Text:=DialogReply;
 D.DescriptionEdit.Text:='Image'; D.WidthEdit.Value:=85; D.Alignment.ItemIndex:=1;
 end else if DialogReply<>'' then EditFields(Screen.Forms[I]); Screen.Forms[I].ModalResult:=mrOK end; Exit;
 end;
 if Screen.Forms[I].Caption='Delete Image' then begin DialogTimer.Enabled:=False; Screen.Forms[I].ModalResult:=mrYes; Exit end;
 end;
 for I:=0 to Screen.FormCount-1 do if Screen.Forms[I] is TImageSizeDialog then begin
 D:=TImageSizeDialog(Screen.Forms[I]); DialogTimer.Enabled:=False;
 if SizePass=1 then begin D.WidthEdit.Value:=20; D.ModalResult:=mrCancel end else begin
 if (D.WidthEdit.MinValue<>10) or (D.WidthEdit.MaxValue<>500) then raise Exception.Create('Wrong width limits');
 D.WidthEdit.Value:=40; D.Alignment.ItemIndex:=2; D.DescriptionEdit.Text:='Imagem da peça';
 if SizePass=3 then D.NameEdit.Text:='lig2.png'; D.Invalidate; Application.ProcessMessages; D.Repaint; B:=D.GetFormImage; PNG:=TPortableNetworkGraphic.Create; try PNG.Assign(B); PNG.SaveToFile('/tmp/tramemath-image-size-dialog.png') finally PNG.Free; B.Free end;
 for K:=0 to D.ControlCount-1 do if (D.Controls[K] is TButton) and (D.Controls[K].Caption='Apply') then TButton(D.Controls[K]).Click; end; Exit end;
 for I:=0 to Screen.FormCount-1 do if (Screen.Forms[I]<>Window) and (Screen.Forms[I].Caption=ExtractFileName(ImagePath)) then begin
 DialogTimer.Enabled:=False; Screen.Forms[I].ModalResult:=mrOK; Exit end;
end;
procedure TRunner.Tick(Sender:TObject);
var Editor:TSynEdit; Browser:TWorkspaceBrowser; SaveButton,CloseButton,PasteButton,SizeButton:TDarkCommand; Ready:Boolean;
 Picture:TPicture; Bitmap:TBitmap; PNG:TPortableNetworkGraphic; FirstPath,SecondPath,Reference,Original:string;
 I,Row:Integer; R:TSearchRec; Files:TStringList; FoundImage:Boolean; Node:TTreeNode;
 procedure Visit(C:TControl);
 var J:Integer;
 begin
 if C is TSynEdit then Editor:=TSynEdit(C);
 if C is TWorkspaceBrowser then Browser:=TWorkspaceBrowser(C);
 if (C is TLabel) and (Pos('Preview updated',C.Caption)=1) then Ready:=True;
 if C is TDarkCommand then case C.Caption of 'Save':SaveButton:=TDarkCommand(C); 'Close':CloseButton:=TDarkCommand(C); 'Paste Image':PasteButton:=TDarkCommand(C); 'Image':SizeButton:=TDarkCommand(C) end;
 if C is TWinControl then for J:=0 to TWinControl(C).ControlCount-1 do Visit(TWinControl(C).Controls[J]);
 end;
begin
 try
 if GetTickCount64-Started>30000 then raise Exception.Create('Image test timed out');
 Editor:=nil; Browser:=nil; SaveButton:=nil; CloseButton:=nil; PasteButton:=nil; SizeButton:=nil; Ready:=False; Visit(Window); if not Ready then Exit;
 Timer.Enabled:=False;
 if (Editor=nil) or (Browser=nil) or (PasteButton=nil) then raise Exception.Create('Required image controls missing');
 if Stage=0 then begin
 if ExtractFileExt(Browser.FirstCalcFile)<>'.calc' then raise Exception.Create('PNG was selected as initial text document');
 Row:=Editor.Lines.IndexOf('Before  After')+1; if Row<1 then raise Exception.Create('Cursor fixture missing');
 Original:=Editor.Text; Editor.CaretXY:=Point(8,Row);
 Bitmap:=TBitmap.Create; Picture:=TPicture.Create;
 try
 Bitmap.SetSize(160,40); Bitmap.Canvas.Brush.Color:=$F0E0C0; Bitmap.Canvas.FillRect(0,0,160,40); Bitmap.Canvas.Pen.Color:=clNavy; Bitmap.Canvas.MoveTo(5,35); Bitmap.Canvas.LineTo(155,5);
 Picture.Assign(Bitmap);
 { Exercise the same save/insert path as the button with an in-memory image,
   avoiding any change to the user's system clipboard. }
 CancelName:=True; DialogTimer.Enabled:=True; Window.PasteImage(Picture);
 if Editor.Text<>Original then raise Exception.Create('Cancel changed the document');
 CancelName:=False; DialogReply:='image-custom.png'; DialogTimer.Enabled:=True;
 Window.PasteImage(Picture);
 if not FileExists(IncludeTrailingPathDelimiter(ParamStr(1))+'image-custom.png') then raise Exception.Create('Custom paste name was ignored');
 I:=Pos('![Image](',Editor.Text); if I=0 then raise Exception.Create('Missing image reference');
 Reference:=Copy(Editor.Text,I,Length(Editor.Text)); I:=Pos(')',Reference); Reference:=Copy(Reference,1,I);
 if Pos('Before '+Reference+'{width=85%; align=''center''} After',Editor.Text)=0 then raise Exception.Create('Reference not inserted at cursor');
 FirstPath:=IncludeTrailingPathDelimiter(ParamStr(1))+Copy(Reference,10,Length(Reference)-10);
 if not FileExists(FirstPath) then raise Exception.Create('Image was not saved next to document');
 PNG:=TPortableNetworkGraphic.Create;
 try PNG.LoadFromFile(FirstPath); if (PNG.Width<>160) or (PNG.Height<>40) then raise Exception.Create('PNG dimensions changed') finally PNG.Free end;
 Editor.CaretXY:=Point(1,Editor.Lines.Count); DialogReply:=''; DialogTimer.Enabled:=True; Window.PasteImage(Picture);
 Files:=TStringList.Create;
 try
 if FindFirst(IncludeTrailingPathDelimiter(ParamStr(1))+'image-*.png',faAnyFile,R)=0 then begin repeat Files.Add(R.Name) until FindNext(R)<>0; FindClose(R) end;
 if Files.Count<>2 then raise Exception.Create('Image filenames are not unique');
 SecondPath:=IncludeTrailingPathDelimiter(ParamStr(1))+Files[0]; if SecondPath=FirstPath then SecondPath:=IncludeTrailingPathDelimiter(ParamStr(1))+Files[1];
 if SecondPath=FirstPath then raise Exception.Create('Second paste overwrote the first image');
 finally Files.Free end;
 finally Picture.Free; Bitmap.Free end;
 FoundImage:=False; Node:=Browser.Tree.Items.GetFirstNode.GetFirstChild;
 while Node<>nil do begin if LowerCase(ExtractFileExt(Node.Text))='.png' then FoundImage:=True; Node:=Node.GetNextSibling end;
 if not FoundImage then raise Exception.Create('PNG missing from file manager');
 ImagePath:=FirstPath;
 Node:=Browser.Tree.Items.GetFirstNode.GetFirstChild;
 while (Node<>nil) and (Browser.NodePath(Node)<>FirstPath) do Node:=Node.GetNextSibling;
 if Node=nil then raise Exception.Create('Pasted image node missing'); Browser.Tree.Selected:=Node;
 Browser.Tree.PopupMenu.OnPopup(Browser.Tree.PopupMenu);
 if Browser.Tree.PopupMenu.Items.Count<>6 then raise Exception.Create('Image menu incomplete');
 for I:=0 to 3 do if not Browser.Tree.PopupMenu.Items[I].Visible then raise Exception.Create('Image action hidden');
 DialogReply:='image-renamed.png'; DialogTimer.Enabled:=True; Browser.Tree.PopupMenu.Items[1].Click;
 ImagePath:=IncludeTrailingPathDelimiter(ParamStr(1))+'image-renamed.png';
 if FileExists(FirstPath) or not FileExists(ImagePath) then raise Exception.Create('Rename action failed');
 if Pos('](image-renamed.png)',Editor.Text)=0 then raise Exception.Create('Rename did not update current document reference');
 Node:=Browser.Tree.Items.GetFirstNode.GetFirstChild;
 while (Node<>nil) and (Browser.NodePath(Node)<>ImagePath) do Node:=Node.GetNextSibling;
 Browser.Tree.Selected:=Node; Editor.CaretXY:=Point(1,Editor.Lines.Count); Browser.Tree.PopupMenu.Items[2].Click;
 if Pos('![Image](image-renamed.png)',Editor.Text)=0 then raise Exception.Create('Include action failed');
 DialogTimer.Enabled:=True; Browser.Tree.PopupMenu.Items[0].Click;
 Node:=Browser.Tree.Items.GetFirstNode.GetFirstChild;
 while (Node<>nil) and (Node.Text<>'000-image.png') do Node:=Node.GetNextSibling;
 Browser.Tree.Selected:=Node; DialogTimer.Enabled:=True; Browser.Tree.PopupMenu.Items[3].Click;
 if FileExists(IncludeTrailingPathDelimiter(ParamStr(1))+'000-image.png') then raise Exception.Create('Delete action failed');
 if Editor.Text=Original then raise Exception.Create('Source was not modified');
 SaveButton.Click; Stage:=1; Timer.Enabled:=True;
 end else if Stage=1 then begin
 if SizeButton=nil then raise Exception.Create('Image Size button missing');
 Original:=Editor.Text; Row:=0;
 for I:=0 to Editor.Lines.Count-1 do if Pos(ExtractFileName(ImagePath),Editor.Lines[I])>0 then begin Row:=I+1; Break end;
 if Row=0 then raise Exception.Create('Cannot locate image reference');
 Editor.LogicalCaretXY:=Point(Pos(ExtractFileName(ImagePath),Editor.Lines[Row-1])+2,Row);
 SizePass:=1; DialogTimer.Enabled:=True; SizeButton.Click;
 if Editor.Text<>Original then raise Exception.Create('Cancel changed image source');
 SizePass:=2; DialogTimer.Enabled:=True; SizeButton.Click;
 if Pos('{width=40%; align=''right''}',Editor.Text)=0 then raise Exception.Create('Image width not applied');
 Editor.Undo; if Editor.Text<>Original then raise Exception.Create('Width edit is not undoable');
 Editor.Redo; if Pos('{width=40%; align=''right''}',Editor.Text)=0 then raise Exception.Create('Width edit cannot be redone');
 Editor.LogicalCaretXY:=Point(Pos(ExtractFileName(ImagePath),Editor.Lines[Row-1])+2,Row); SizePass:=3; DialogTimer.Enabled:=True; SizeButton.Click;
 if FileExists(ImagePath) or not FileExists(ExtractFilePath(ImagePath)+'lig2.png') or (Pos('![Imagem da peça](lig2.png)',Editor.Text)=0) or (Pos('](image-renamed.png)',Editor.Text)>0) then raise Exception.Create('Image rename failed');
 SaveButton.Click; Stage:=2; Timer.Enabled:=True;
 end else begin
 Window.Invalidate; Application.ProcessMessages; Window.Repaint;
 Bitmap:=Window.GetFormImage; PNG:=TPortableNetworkGraphic.Create;
 try PNG.Assign(Bitmap); PNG.SaveToFile('/tmp/tramemath-images-ui.png') finally PNG.Free; Bitmap.Free end;
 WriteLn('Image integration passed: PNG save, paste name/cancel, image context menu open/rename/include/delete, cursor insertion, Image Size dialog validation, cancel/apply, undo/redo and Typst preview. System clipboard was not changed.');
 CloseButton.Click;
 end;
 except on E:Exception do begin Timer.Enabled:=False; WriteLn(StdErr,E.Message); Failed:=True; Application.Terminate end end;
end;
var Fixture:TStringList; Picture:TPicture; Bitmap:TBitmap; PNG:TPortableNetworkGraphic;
begin
 if (ParamCount<>1) or (Copy(ExpandFileName(ParamStr(1)),1,5)<>'/tmp/') then Halt(2);
 Application.Initialize; ForceDirectories(ParamStr(1));
 Fixture:=TStringList.Create;
 try Fixture.Text:='---'+LineEnding+'title: Images and descriptions'+LineEnding+'---'+LineEnding+LineEnding+'# Calculation'+LineEnding+'>>'+LineEnding+'force=2 % kN % Applied force'+LineEnding+'<<'+LineEnding+LineEnding+'[Reference link](https://example.com)'+LineEnding+LineEnding+'Before  After'+LineEnding; Fixture.SaveToFile(IncludeTrailingPathDelimiter(ParamStr(1))+'demo.calc'); finally Fixture.Free end;
 Bitmap:=TBitmap.Create; Picture:=TPicture.Create;
 PNG:=TPortableNetworkGraphic.Create; try Bitmap.SetSize(16,16); PNG.Assign(Bitmap); PNG.SaveToFile(IncludeTrailingPathDelimiter(ParamStr(1))+'000-image.png'); finally PNG.Free; Picture.Free; Bitmap.Free end;
 Runner:=TRunner.Create; Application.CreateForm(TCalcForm,Runner.Window); Runner.Window.Show;
 Runner.Timer:=TTimer.Create(nil); Runner.Timer.Interval:=200; Runner.Timer.OnTimer:=@Runner.Tick;
 Runner.DialogTimer:=TTimer.Create(nil); Runner.DialogTimer.Enabled:=False; Runner.DialogTimer.Interval:=200; Runner.DialogTimer.OnTimer:=@Runner.CloseImage;
 Runner.Started:=GetTickCount64; Application.Run;
 Runner.DialogTimer.Free; Runner.Timer.Free; Runner.Free; if Failed then Halt(1);
end.
