program TestViewControls;
{$mode objfpc}{$H+}
uses cthreads, Interfaces, Forms, Classes, SysUtils, Controls, Graphics, StdCtrls, ExtCtrls, Menus, Spin, Buttons, SynEdit, ComCtrls, MainForm, WorkspaceBrowser;
type
 TRunner=class
  Window:TCalcForm; Timer,DialogTimer:TTimer; Stage:Integer; Started:QWord;
  Source,DialogTitle,Reply:string; Answer:Integer;
  procedure Tick(Sender:TObject);
  procedure DialogTick(Sender:TObject);
 end;
var Runner:TRunner; Failed:Boolean=False; Checks:Integer;
procedure Check(Value:Boolean; const Name:string);
begin Inc(Checks); if not Value then raise Exception.Create('FAILED: '+Name) end;
procedure TRunner.DialogTick(Sender:TObject);
var I:Integer; Clicked:Boolean;
 procedure EditFields(C:TControl);
 var J:Integer;
 begin if C is TEdit then TEdit(C).Text:=Reply; if C is TWinControl then for J:=0 to TWinControl(C).ControlCount-1 do EditFields(TWinControl(C).Controls[J]) end;
 procedure ClickChoice(C:TControl);
 var J:Integer; CaptionText,Choice:string;
 begin
 if Clicked then Exit;
 if Answer=mrYes then Choice:='Yes' else Choice:='No';
 CaptionText:=StringReplace(C.Caption,'&','',[rfReplaceAll]);
 if CaptionText=Choice then begin
 if C is TBitBtn then begin Clicked:=True; TBitBtn(C).Click; Exit end;
 if C is TButton then begin Clicked:=True; TButton(C).Click; Exit end;
 end;
 if C is TWinControl then for J:=0 to TWinControl(C).ControlCount-1 do ClickChoice(TWinControl(C).Controls[J]);
 end;
begin
 for I:=0 to Screen.FormCount-1 do if Screen.Forms[I].Caption=DialogTitle then begin
 DialogTimer.Enabled:=False;
 if DialogTitle='Delete Calculation' then begin Clicked:=False; ClickChoice(Screen.Forms[I]); if not Clicked then raise Exception.Create('Confirmation button not found') end
 else begin if Answer=mrOK then EditFields(Screen.Forms[I]); Screen.Forms[I].ModalResult:=Answer end;
 Exit;
 end;
end;
procedure TRunner.Tick(Sender:TObject);
var Editor:TSynEdit; Browser:TWorkspaceBrowser; Preview:TScrollBox; Page:TSpinEdit; Single:TCheckBox;
 SaveButton,CloseButton:TDarkCommand; Fit:TButton; Ready:Boolean; I,N:Integer; Image:TImage; Bitmap:TBitmap; PNG:TPortableNetworkGraphic; TextFile:TStringList;
 procedure Visit(C:TControl);
 var J:Integer;
 begin
 if C is TSynEdit then Editor:=TSynEdit(C);
 if C is TWorkspaceBrowser then Browser:=TWorkspaceBrowser(C);
 if C is TScrollBox then Preview:=TScrollBox(C);
 if (C is TSpinEdit) and (C.Name='PreviewPage') then Page:=TSpinEdit(C);
 if (C is TCheckBox) and (C.Name='SinglePage') then Single:=TCheckBox(C);
 if (C is TLabel) and (Pos('Preview updated',C.Caption)=1) then Ready:=True;
 if (C is TButton) and (C.Caption='Fit Page') then Fit:=TButton(C);
 if C is TDarkCommand then case C.Caption of 'Save':SaveButton:=TDarkCommand(C); 'Close':CloseButton:=TDarkCommand(C) end;
 if C is TWinControl then for J:=0 to TWinControl(C).ControlCount-1 do Visit(TWinControl(C).Controls[J]);
 end;
 procedure SelectFile(const FileName:string);
 var Node:TTreeNode; J:Integer;
 begin
 Node:=Browser.Tree.Items.GetFirstNode.GetFirstChild;
 while (Node<>nil) and (Node.Text<>FileName) do Node:=Node.GetNextSibling;
 Check(Node<>nil,'node '+FileName); Browser.Tree.Selected:=Node; Browser.Tree.PopupMenu.OnPopup(Browser.Tree.PopupMenu);
 Check(Browser.Tree.PopupMenu.Items.Count=6,'six file actions');
 for J:=0 to 3 do Check(Browser.Tree.PopupMenu.Items[J].Visible,'visible file action');
 end;
 procedure ModalAction(Index:Integer; const Title,Value:string; ModalAnswer:Integer);
 begin DialogTitle:=Title; Reply:=Value; Answer:=ModalAnswer; DialogTimer.Enabled:=True; Browser.Tree.PopupMenu.Items[Index].Click end;
 procedure ReplaceSource(const Value:string);
 begin Editor.SelectAll; Editor.SelText:=Value end;
 procedure VisiblePage(Expected:Integer);
 var J,VisibleCount:Integer;
 begin
 VisibleCount:=0; for J:=0 to Preview.ControlCount-1 do if Preview.Controls[J].Visible then begin Inc(VisibleCount); Check(Preview.Controls[J].Tag=Expected,'visible page '+IntToStr(Expected)) end;
 Check(VisibleCount=1,'one visible page');
 end;
begin
 try
 if GetTickCount64-Started>60000 then raise Exception.Create('View/file test timed out');
 Ready:=False; Editor:=nil; Browser:=nil; Preview:=nil; Page:=nil; Single:=nil; SaveButton:=nil; CloseButton:=nil; Fit:=nil; Visit(Window);
 if not Ready then Exit; Timer.Enabled:=False;
 Check((Editor<>nil) and (Browser<>nil) and (Page<>nil) and (Single<>nil),'view controls available');
 case Stage of
 0:begin
 Check(Preview.ControlCount>1,'multi-page fixture'); Source:=Editor.Text;
 Page.Value:=2; Single.Checked:=True; VisiblePage(2);
 ReplaceSource(Source+LineEnding+'>> changed=9 %m%Updated calculation <<'); Stage:=1;
 end;
 1:begin
 Check(Page.Value=2,'page retained after source edit'); VisiblePage(2);
 ReplaceSource('# Short calculation'+LineEnding+'>> a=1 %m%Length <<'); Stage:=2;
 end;
 2:begin
 Check(Preview.ControlCount=1,'document shrunk to one page'); Check(Page.Value=2,'requested page remembered while absent'); VisiblePage(1);
 ReplaceSource(Source); Stage:=3;
 end;
 3:begin
 Check(Page.Value=2,'requested page restored'); VisiblePage(2);
 Single.Checked:=False; N:=0;
 for I:=0 to Preview.ControlCount-1 do begin Image:=TImage(Preview.Controls[I]); if Image.Visible then Inc(N); if Image.Tag=2 then Check(Abs(Image.Top-Preview.VertScrollBar.Position-12)<=2,'continuous preview position: top='+IntToStr(Image.Top)+', scroll='+IntToStr(Preview.VertScrollBar.Position)) end;
 Check(N=Preview.ControlCount,'continuous mode shows all pages'); Single.Checked:=True; Fit.Click; VisiblePage(2);
 for I:=0 to Preview.ControlCount-1 do if Preview.Controls[I].Visible then Check(Preview.Controls[I].Height<=Preview.ClientHeight,'selected page fits viewport');
 Editor.Text:=Editor.Text+LineEnding+'>>'+LineEnding+'lengthValue = shared*2'+LineEnding+'<<';
 SelectFile('b-data.calc'); Editor.LogicalCaretXY:=Point(5,Editor.Lines.IndexOf('lengthValue = shared*2')+1); Browser.Tree.PopupMenu.Items[2].Click;
 Check(Pos('@include "b-data.calc"'+LineEnding+'>>'+LineEnding+'lengthValue = shared*2',Editor.Text)>0,'CALC include outside calculation block'); SaveButton.Click;
 SelectFile('b-data.calc'); ModalAction(1,'Rename Calculation','b-shared.calc',mrCancel);
 Check(FileExists(Browser.Directory+'b-data.calc'),'cancel rename retains file');
 SelectFile('b-data.calc'); ModalAction(1,'Rename Calculation','b-shared.calc',mrOK);
 Check(FileExists(Browser.Directory+'b-shared.calc') and not FileExists(Browser.Directory+'b-data.calc'),'CALC renamed');
 Check(Pos('include "b-shared.calc"',Editor.Text)>0,'include reference renamed');
 SelectFile('a.calc'); ModalAction(1,'Rename Calculation','a-renamed.calc',mrOK);
 Check(Pos('a-renamed.calc',Window.Caption)>0,'current file renamed'); Check(FileExists(Browser.Directory+'a-renamed.calc'),'current file moved');
 SaveButton.Click; TextFile:=TStringList.Create;
 try TextFile.LoadFromFile(Browser.Directory+'a-renamed.calc'); Check(Pos('include "b-shared.calc"',TextFile.Text)>0,'save writes renamed current document') finally TextFile.Free end;
 SelectFile('z-unused.calc'); ModalAction(3,'Delete Calculation','',mrNo); Check(FileExists(Browser.Directory+'z-unused.calc'),'delete cancellation');
 SelectFile('z-unused.calc'); ModalAction(3,'Delete Calculation','',mrYes); Check(not FileExists(Browser.Directory+'z-unused.calc'),'CALC delete');
 Stage:=4;
 end;
 4:begin
 Check(Page.Value=2,'page retained after file actions'); VisiblePage(2);
 Window.Invalidate; Application.ProcessMessages; Window.Repaint; Bitmap:=Window.GetFormImage; PNG:=TPortableNetworkGraphic.Create;
 try PNG.Assign(Bitmap); PNG.SaveToFile('/tmp/tramemath-view-controls.png') finally PNG.Free; Bitmap.Free end;
 SelectFile('b-shared.calc'); Browser.Tree.PopupMenu.Items[0].Click; Check(Pos('Shared data',Editor.Text)>0,'CALC open'); Stage:=5;
 end;
 5:begin
 Check(Page.Value=1,'opening another file resets page'); VisiblePage(1);
 SelectFile('b-shared.calc'); ModalAction(3,'Delete Calculation','',mrYes);
 Check(Editor.Text='','deleting current file clears editor'); Check(Preview.ControlCount=0,'deleting current file clears preview');
 WriteLn(Checks,' view/file checks passed: fixed pages across edits and shrinking, page positioning, CALC open/rename/include/delete/cancel and current-document save/delete.'); CloseButton.Click; Exit;
 end;
 end;
 Timer.Enabled:=True;
 except on E:Exception do begin Timer.Enabled:=False; WriteLn(StdErr,E.Message); Failed:=True; Application.Terminate end end;
end;
var Fixture:TStringList; I:Integer;
begin
 if (ParamCount<>1) or (Copy(ExpandFileName(ParamStr(1)),1,5)<>'/tmp/') then Halt(2);
 ForceDirectories(ParamStr(1)); Fixture:=TStringList.Create;
 try
 Fixture.Text:='---'+LineEnding+'title: Fixed-page preview and file actions'+LineEnding+'---'+LineEnding;
 for I:=1 to 16 do Fixture.Text:=Fixture.Text+LineEnding+'# Section '+IntToStr(I)+LineEnding+'>>'+LineEnding+'a='+IntToStr(I)+' %m%Example calculation'+LineEnding+'b=a*2 %m%Updated calculation'+LineEnding+'<<'+LineEnding;
 Fixture.SaveToFile(IncludeTrailingPathDelimiter(ParamStr(1))+'a.calc');
 Fixture.Text:='# Shared data'+LineEnding+'>> shared=3 %m%Shared length <<'; Fixture.SaveToFile(IncludeTrailingPathDelimiter(ParamStr(1))+'b-data.calc');
 Fixture.Text:='# Unused calculation'; Fixture.SaveToFile(IncludeTrailingPathDelimiter(ParamStr(1))+'z-unused.calc');
 finally Fixture.Free end;
 Application.Initialize; Runner:=TRunner.Create; Application.CreateForm(TCalcForm,Runner.Window); Runner.Window.Show;
 Runner.Timer:=TTimer.Create(nil); Runner.Timer.Interval:=150; Runner.Timer.OnTimer:=@Runner.Tick;
 Runner.DialogTimer:=TTimer.Create(nil); Runner.DialogTimer.Enabled:=False; Runner.DialogTimer.Interval:=100; Runner.DialogTimer.OnTimer:=@Runner.DialogTick;
 Runner.Started:=GetTickCount64; Application.Run; Runner.Timer.Free; Runner.DialogTimer.Free; Runner.Free; if Failed then Halt(1);
end.
