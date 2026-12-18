program TestBrowserActions;
{$mode objfpc}{$H+}
uses cthreads, Interfaces, Forms, Classes, SysUtils, Controls, Graphics, StdCtrls, ExtCtrls, Menus, Buttons, SynEdit, ComCtrls, MainForm, WorkspaceBrowser, ImportFileDialog;
type
 TRunner=class
  Window:TCalcForm; Timer,DialogTimer:TTimer; Stage,ImportPass:Integer; Started:QWord;
  DialogTitle,Reply,SourceDir,Root:string; Answer:Integer;
  procedure Tick(Sender:TObject);
  procedure DialogTick(Sender:TObject);
 end;
var Runner:TRunner; Failed:Boolean=False; Checks:Integer;
procedure Check(Value:Boolean; const Name:string);
begin Inc(Checks); if not Value then raise Exception.Create('FAILED: '+Name) end;
function Bytes(const FileName:string):string;
var F:TFileStream;
begin F:=TFileStream.Create(FileName,fmOpenRead); try SetLength(Result,F.Size); if Result<>'' then F.ReadBuffer(Result[1],Length(Result)) finally F.Free end end;
procedure TRunner.DialogTick(Sender:TObject);
var I,J:Integer; D:TImportFileDialog; B:TButton; Clicked:Boolean; Original:string;
 procedure SetFields(C:TControl);
 var K:Integer;
 begin if C is TEdit then TEdit(C).Text:=Reply; if C is TWinControl then for K:=0 to TWinControl(C).ControlCount-1 do SetFields(TWinControl(C).Controls[K]) end;
 procedure Confirmation(C:TControl);
 var K:Integer; Wanted:string;
 begin
 if Clicked then Exit; if Answer=mrYes then Wanted:='Yes' else Wanted:='No';
 if (C is TBitBtn) and (StringReplace(C.Caption,'&','',[rfReplaceAll])=Wanted) then begin Clicked:=True; TBitBtn(C).Click; Exit end;
 if C is TWinControl then for K:=0 to TWinControl(C).ControlCount-1 do Confirmation(TWinControl(C).Controls[K]);
 end;
begin
 for I:=0 to Screen.FormCount-1 do begin
 if Screen.Forms[I] is TImportFileDialog then begin
 DialogTimer.Enabled:=False; D:=TImportFileDialog(Screen.Forms[I]);
 if ImportPass in [1,2,3] then D.SourceEdit.Text:=SourceDir+'/logo.PNG' else D.SourceEdit.Text:=SourceDir+'/math.calc';
 if ImportPass=1 then begin D.NameEdit.Text:='cancelled.png'; D.ModalResult:=mrCancel; Exit end;
 B:=nil; for J:=0 to D.ControlCount-1 do if (D.Controls[J] is TButton) and (D.Controls[J].Caption='Import') then B:=TButton(D.Controls[J]); Check(B<>nil,'Import button');
 if ImportPass=3 then begin
 Check(D.NameEdit.Text='logo-2.png','collision gets automatic suggestion'); Original:=Bytes(Root+'/Assets/logo.png'); D.NameEdit.Text:='logo.png'; B.Click;
 Check(D.ModalResult=mrNone,'overwrite rejected in dialog'); Check(Bytes(Root+'/Assets/logo.png')=Original,'existing PNG untouched'); D.NameEdit.Text:='logo-copy.png';
 end;
 if ImportPass=5 then D.NameEdit.Text:='inner.calc'; B.Click; Check(D.ModalResult=mrOK,'import accepted'); Exit;
 end;
 if Screen.Forms[I].Caption=DialogTitle then begin
 DialogTimer.Enabled:=False;
 if Pos('Delete ',DialogTitle)=1 then begin Clicked:=False; Confirmation(Screen.Forms[I]); Check(Clicked,'confirmation action') end
 else if (Pos('Rename ',DialogTitle)=1) or (DialogTitle='Create New Folder') then begin if Answer=mrOK then SetFields(Screen.Forms[I]); Screen.Forms[I].ModalResult:=Answer end
 else Screen.Forms[I].ModalResult:=mrOK;
 Exit;
 end;
 end;
end;
procedure TRunner.Tick(Sender:TObject);
var Editor:TSynEdit; Browser:TWorkspaceBrowser; SaveButton,CloseButton:TDarkCommand; Ready:Boolean; Actions:array[0..5] of TSpeedButton; Up:TSpeedButton;
 I:Integer; Original:string; L:TStringList; Bitmap:TBitmap; PNG:TPortableNetworkGraphic;
 procedure Visit(C:TControl);
 var J:Integer;
 begin
 if C is TSynEdit then Editor:=TSynEdit(C); if C is TWorkspaceBrowser then Browser:=TWorkspaceBrowser(C);
 if (C is TLabel) and (Pos('Preview updated',C.Caption)=1) then Ready:=True;
 if C is TSpeedButton then begin if Pos('WorkspaceAction',C.Name)=1 then Actions[C.Tag]:=TSpeedButton(C); if C.Hint='Up' then Up:=TSpeedButton(C) end;
 if C is TDarkCommand then case C.Caption of 'Save':SaveButton:=TDarkCommand(C); 'Close':CloseButton:=TDarkCommand(C) end;
 if C is TWinControl then for J:=0 to TWinControl(C).ControlCount-1 do Visit(TWinControl(C).Controls[J]);
 end;
 procedure Select(const Path:string);
 begin Browser.SelectPath(Path); Check(Browser.NodePath(Browser.Tree.Selected)=ExcludeTrailingPathDelimiter(Path),'select '+ExtractFileName(Path)); Browser.Tree.PopupMenu.OnPopup(Browser.Tree.PopupMenu) end;
 procedure ModalAction(Index:Integer; const Title,Value:string; ResultCode:Integer; Context:Boolean=False);
 begin DialogTitle:=Title; Reply:=Value; Answer:=ResultCode; DialogTimer.Enabled:=True; if Context then Browser.Tree.PopupMenu.Items[Index].Click else Actions[Index].Click end;
 procedure Import(Pass:Integer; Context:Boolean=False);
 begin ImportPass:=Pass; DialogTitle:='Import File'; DialogTimer.Enabled:=True; if Context then Browser.Tree.PopupMenu.Items[5].Click else Actions[5].Click end;
begin
 try
 if GetTickCount64-Started>60000 then raise Exception.Create('Browser actions GUI timed out');
 Ready:=False; Editor:=nil; Browser:=nil; SaveButton:=nil; CloseButton:=nil; Up:=nil; for I:=0 to 5 do Actions[I]:=nil; Visit(Window); if not Ready then Exit; Timer.Enabled:=False;
 Check((Editor<>nil) and (Browser<>nil),'browser controls');
 if Stage=0 then begin
 Check(Browser.Tree.PopupMenu.Items.Count=6,'six menu actions'); Check(Browser.Tree.PopupMenu.Images<>nil,'menu icons assigned');
 for I:=0 to 5 do begin Check(Actions[I]<>nil,'toolbar action '+IntToStr(I)); Check(Actions[I].Caption='','icon-only button'); Check(not Actions[I].Glyph.Empty,'button glyph'); Check(Actions[I].ShowHint and (Actions[I].Hint<>''),'English action hint'); Check(Browser.Tree.PopupMenu.Items[I].ImageIndex=I,'matching menu glyph') end;
 Select(Root); Check(not Actions[1].Enabled and not Actions[2].Enabled and not Actions[3].Enabled,'root actions restricted');
 Original:=Editor.Text; ModalAction(4,'Create New Folder','Cancelled',mrCancel); Check(not DirectoryExists(Root+'/Cancelled'),'folder cancel'); Check(Editor.Text=Original,'folder cancel preserves source');
 ModalAction(4,'Create New Folder','Library',mrOK); Check(DirectoryExists(Root+'/Library'),'folder created');
 Check(Browser.NodePath(Browser.Tree.Selected)=Root+'/Library','new folder selected'); Check(not Actions[2].Enabled and Actions[1].Enabled and Actions[3].Enabled,'empty folder actions');
 ModalAction(1,'Rename Folder','Assets',mrOK); Check(DirectoryExists(Root+'/Assets') and not DirectoryExists(Root+'/Library'),'folder renamed');
 ModalAction(4,'Create New Folder','Disposable',mrOK,True); Check(DirectoryExists(Root+'/Assets/Disposable'),'context creates nested folder');
 ModalAction(3,'Delete Folder','',mrNo); Check(DirectoryExists(Root+'/Assets/Disposable'),'folder deletion cancel'); ModalAction(3,'Delete Folder','',mrYes,True); Check(not DirectoryExists(Root+'/Assets/Disposable'),'empty folder deleted');
 Select(Root+'/Assets'); Import(1); Check(not FileExists(Root+'/Assets/cancelled.png'),'import cancel creates no file'); Check(Editor.Text=Original,'import cancel preserves source');
 Import(2); Check(Bytes(Root+'/Assets/logo.png')=Bytes(SourceDir+'/logo.PNG'),'PNG import exact'); Check(FileExists(SourceDir+'/logo.PNG'),'PNG original retained');
 Select(Root+'/Assets'); Import(3,True); Check(FileExists(Root+'/Assets/logo-copy.png'),'rename conflicting import');
 Check(Browser.NodePath(Browser.Tree.Selected)=Root+'/Assets/logo-copy.png','imported file selected'); Check(Actions[2].Enabled,'include enabled for image');
 Editor.CaretXY:=Point(1,Editor.Lines.Count); Actions[2].Click; Check(Pos('![Image](Assets/logo-copy.png)',Editor.Text)>0,'toolbar includes PNG'); SaveButton.Click;
 Check(Browser.Tree.Items.GetFirstNode.GetFirstChild.Expanded,'save keeps expanded folder');
 Select(Root+'/Assets/logo-copy.png'); ModalAction(0,'logo-copy.png','',mrOK); Check(Pos('![Image]',Editor.Text)>0,'open image keeps editor');
 Select(Root); Import(4,True); Check(Bytes(Root+'/math.calc')=Bytes(SourceDir+'/math.calc'),'CALC import exact');
 Editor.CaretXY:=Point(1,Editor.Lines.Count); Actions[2].Click; Check(Pos('include "math.calc"',Editor.Text)>0,'toolbar includes CALC');
 ModalAction(1,'Rename Calculation','data.calc',mrOK); Check(Pos('include "data.calc"',Editor.Text)>0,'toolbar rename updates reference'); SaveButton.Click;
 Select(Root+'/Assets/logo.png'); ModalAction(3,'Delete Image','',mrYes); Check(not FileExists(Root+'/Assets/logo.png'),'toolbar deletes file');
 Select(Root+'/Assets'); Check(not Actions[3].Enabled and not Browser.Tree.PopupMenu.Items[3].Enabled,'non-empty folder deletion disabled');
 Actions[0].Click; Check(ExcludeTrailingPathDelimiter(Browser.Directory)=Root+'/Assets','toolbar opens folder'); Import(5);
 Actions[0].Click; Check(Pos('Imported calculation',Editor.Text)>0,'toolbar opens imported CALC'); Stage:=1;
 end else if Stage=1 then begin
 Check(Pos('Imported calculation',Editor.Text)>0,'imported calculation rendered'); Up.Click; Check(ExcludeTrailingPathDelimiter(Browser.Directory)=Root,'Up uses icon');
 Editor.CaretXY:=Point(1,Editor.Lines.Count); Editor.SelText:=LineEnding+'>> extra=7 %m%New value <<'+LineEnding;
 Select(Root+'/Assets'); ModalAction(1,'Rename Folder','AssetsRenamed',mrOK); Check(FileExists(Root+'/AssetsRenamed/inner.calc'),'folder containing document renamed');
 SaveButton.Click; L:=TStringList.Create; try L.LoadFromFile(Root+'/AssetsRenamed/inner.calc'); Check(Pos('extra=7',L.Text)>0,'save follows moved current document') finally L.Free end;
 Stage:=2;
 end else begin
 Check(Pos('extra=7',Editor.Text)>0,'unsaved edits preserved across folder rename');
 Window.Invalidate; Application.ProcessMessages; Window.Repaint; Bitmap:=Window.GetFormImage; PNG:=TPortableNetworkGraphic.Create;
 try PNG.Assign(Bitmap); PNG.SaveToFile('/tmp/tramemath-browser-actions.png') finally PNG.Free; Bitmap.Free end;
 WriteLn(Checks,' browser action checks passed: icon toolbar/menu, folder create/rename/delete/cancel, PNG/CALC import, collision handling, include/open, preserved selection/expansion and moved document save.'); CloseButton.Click; Exit;
 end;
 Timer.Enabled:=True;
 except on E:Exception do begin Timer.Enabled:=False; WriteLn(StdErr,E.Message); Failed:=True; Application.Terminate end end;
end;
var L:TStringList; B:TBitmap; PNG:TPortableNetworkGraphic;
begin
 if (ParamCount<>1) or (Copy(ExpandFileName(ParamStr(1)),1,5)<>'/tmp/') then Halt(2);
 Runner:=TRunner.Create; Runner.Root:=ExcludeTrailingPathDelimiter(ExpandFileName(ParamStr(1))); Runner.SourceDir:=Runner.Root+'-external'; ForceDirectories(Runner.Root); ForceDirectories(Runner.SourceDir);
 L:=TStringList.Create; try L.Text:='# Browser actions'+LineEnding+'>> length=2 %m%Length <<'+LineEnding; L.SaveToFile(Runner.Root+'/a.calc'); L.Text:='# Imported calculation'+LineEnding+'>> shared=3 %m%Imported value <<'+LineEnding; L.SaveToFile(Runner.SourceDir+'/math.calc') finally L.Free end;
 Application.Initialize; B:=TBitmap.Create; PNG:=TPortableNetworkGraphic.Create;
 try B.SetSize(64,20); B.Canvas.Brush.Color:=clNavy; B.Canvas.FillRect(0,0,64,20); PNG.Assign(B); PNG.SaveToFile(Runner.SourceDir+'/logo.PNG') finally PNG.Free; B.Free end;
 Application.CreateForm(TCalcForm,Runner.Window); Runner.Window.Show;
 Runner.Timer:=TTimer.Create(nil); Runner.Timer.Interval:=150; Runner.Timer.OnTimer:=@Runner.Tick;
 Runner.DialogTimer:=TTimer.Create(nil); Runner.DialogTimer.Interval:=100; Runner.DialogTimer.Enabled:=False; Runner.DialogTimer.OnTimer:=@Runner.DialogTick;
 Runner.Started:=GetTickCount64; Application.Run; Runner.Timer.Free; Runner.DialogTimer.Free; Runner.Free; if Failed then Halt(1);
end.
