program TestSaveAsGUI;
{$mode objfpc}{$H+}
uses cthreads,Interfaces,Forms,Classes,SysUtils,Controls,StdCtrls,ExtCtrls,Graphics,
 Dialogs,StrUtils,SynEdit,MainForm,WorkspaceBrowser,Spin,LCLType,FileUtil,Qt5,QtWidgets;
type
 TRunner=class
 Window:TCalcForm; Timer,DialogTimer:TTimer; Started:QWord; Stage:Integer; Ready,DialogPrepared,Running:Boolean;
 Editor:TSynEdit; Browser:TWorkspaceBrowser; SaveAsButton,SaveButton:TDarkCommand; PageNumber:TSpinEdit; SinglePage:TCheckBox;
 Original,Snapshot,EditedCaption,SourceDir,DestDir:string; Caret:TPoint;
 procedure Visit(C:TControl);
 procedure Tick(Sender:TObject);
 procedure DriveDialog(Sender:TObject);
 end;
var R:TRunner; Failed:Boolean=False; Root,SourceDir,DestDir:string; L:TStringList;
procedure Check(OK:Boolean; const Name:string);
begin if not OK then raise Exception.Create(Name) end;
function ReadBytes(const Path:string):string;
var F:TFileStream;
begin F:=TFileStream.Create(Path,fmOpenRead); try SetLength(Result,F.Size); if Length(Result)>0 then F.ReadBuffer(Result[1],Length(Result)) finally F.Free end end;
procedure TRunner.Visit(C:TControl);
var I:Integer;
begin
 if C is TSynEdit then Editor:=TSynEdit(C);
 if C is TWorkspaceBrowser then Browser:=TWorkspaceBrowser(C);
 if (C is TLabel) and (Pos('Preview updated',C.Caption)=1) then Ready:=True;
 if C is TDarkCommand then begin
 if Pos('Save as',C.Caption)=1 then SaveAsButton:=TDarkCommand(C);
 if C.Caption='Save' then SaveButton:=TDarkCommand(C);
 end;
 if (C is TSpinEdit) and (C.Name='PreviewPage') then PageNumber:=TSpinEdit(C);
 if (C is TCheckBox) and (C.Name='SinglePage') then SinglePage:=TCheckBox(C);
 if C is TWinControl then for I:=0 to TWinControl(C).ControlCount-1 do Visit(TWinControl(C).Controls[I]);
end;
procedure TRunner.DriveDialog(Sender:TObject);
var I:Integer; D:TSaveDialog; Dialog:QFileDialogH; DialogFocus:QWidgetH; Folder,Leaf:WideString;
begin
 D:=nil; for I:=0 to Window.ComponentCount-1 do if Window.Components[I] is TSaveDialog then D:=TSaveDialog(Window.Components[I]);
 if (D=nil) or not D.HandleAllocated then Exit;
 Dialog:=QFileDialogH(TQtFileDialog(D.Handle).Widget);
 if Stage=1 then begin DialogTimer.Enabled:=False; QDialog_reject(QDialogH(Dialog)); Exit end;
 if not DialogPrepared then begin
 Folder:=UTF8Decode(DestDir); Leaf:=UTF8Decode('copied.calc');
 DialogFocus:=QApplication_focusWidget(); if DialogFocus<>nil then QWidget_clearFocus(DialogFocus);
 QFileDialog_setDirectory(Dialog,@Folder); QFileDialog_selectFile(Dialog,@Leaf); DialogPrepared:=True; Exit;
 end;
 DialogTimer.Enabled:=False; QDialog_accept(QDialogH(Dialog));
end;
procedure TRunner.Tick(Sender:TObject);
var Key:Word; Bitmap:TBitmap; PNG:TPortableNetworkGraphic;
begin
 if Running then Exit; Running:=True;
 try
 try
 Check(GetTickCount64-Started<45000,'Save as GUI timed out'); Ready:=False; Visit(Window);
 Check((Editor<>nil) and (Browser<>nil) and (SaveAsButton<>nil) and (SaveButton<>nil),'Missing Save as controls');
 case Stage of
 0:begin
 if not Ready then Exit; Original:=ReadBytes(SourceDir+'a.calc');
 PageNumber.Value:=2; SinglePage.Checked:=True;
 Editor.LogicalCaretXY:=Point(Length(Editor.Lines[Editor.Lines.Count-1])+1,Editor.Lines.Count);
 Editor.SelText:=LineEnding+'Unsaved changes before Save as'; Snapshot:=Editor.Text; EditedCaption:=Window.Caption; Caret:=Editor.LogicalCaretXY;
 Stage:=1; Timer.Enabled:=False; DialogTimer.Enabled:=True; SaveAsButton.Click; Stage:=2; Timer.Enabled:=True;
 end;
 2:begin
 Check((Editor.Text=Snapshot) and (Window.Caption=EditedCaption),'Cancel changed document state');
 Check(ReadBytes(SourceDir+'a.calc')=Original,'Cancel saved the original source'); Check(not FileExists(DestDir+'copied.calc'),'Cancel created a destination calculation');
 Stage:=3; Timer.Enabled:=False; DialogPrepared:=False; DialogTimer.Enabled:=True;
 Key:=VK_S; Window.OnKeyDown(Window,Key,[ssCtrl,ssShift]); Check(Key=0,'Ctrl+Shift+S was not consumed'); Stage:=4; Timer.Enabled:=True;
 end;
 4:begin
 Snapshot:=StringReplace(Snapshot,'cover-image: logo.png','cover-image: "logo-2.png"',[rfReplaceAll]);
 Snapshot:=StringReplace(Snapshot,'include "part.calc"','include "part-2.calc"',[rfReplaceAll]);
 Check(ReadBytes(DestDir+'copied.calc')=Snapshot,'Save as did not save current unsaved editor contents');
 Check(ReadBytes(SourceDir+'a.calc')=Original,'Save as changed the original file');
 Check((Editor.Text=Snapshot) and (Editor.LogicalCaretXY=Caret),'Save as changed the source or caret');
 Check(IncludeTrailingPathDelimiter(Browser.Directory)=DestDir,'Workspace did not change to destination folder');
 Check((Browser.Tree.Selected<>nil) and (Browser.NodePath(Browser.Tree.Selected)=DestDir+'copied.calc'),'New worksheet not selected');
 Check(ReadBytes(DestDir+'logo.png')='Existing destination image','Existing image was overwritten');
 Check(ReadBytes(DestDir+'logo-2.png')=ReadBytes(SourceDir+'logo.png'),'Renamed cover logo missing or changed');
 Check(ReadBytes(DestDir+'images/client.png')=ReadBytes(SourceDir+'images/client.png'),'Client logo missing or changed');
 Check(ReadBytes(DestDir+'images/diagram.png')=ReadBytes(SourceDir+'images/diagram.png'),'Document image missing or changed');
 Check(ReadBytes(DestDir+'part.calc')=ReadBytes(SourceDir+'part.calc'),'Existing included calculation changed');
 Check(ReadBytes(DestDir+'part-2.calc')=StringReplace(ReadBytes(SourceDir+'part.calc'),'logo.png','logo-2.png',[rfReplaceAll]),'Renamed include references were not updated');
 Check(Pos('*',Window.Caption)=0,'Saved-as worksheet remains dirty');
 Editor.SetFocus; Editor.SelText:=LineEnding+'Follow-up edit'; Snapshot:=Editor.Text;
 Stage:=5;
 end;
 5:begin
 SaveButton.Click;
 Check(ReadBytes(DestDir+'copied.calc')=Snapshot,'Save still targets original file'); Check(ReadBytes(SourceDir+'a.calc')=Original,'Follow-up save modified original');
 Stage:=6;
 end;
 6:begin
 if not Ready then Exit; Check(PageNumber.Value=2,'Save as lost requested preview page');
 Window.Invalidate; Application.ProcessMessages; Window.Repaint; Bitmap:=Window.GetFormImage; PNG:=TPortableNetworkGraphic.Create;
 try PNG.Assign(Bitmap); PNG.SaveToFile('/tmp/tramemath-saveas-ui.png') finally PNG.Free; Bitmap.Free end;
 WriteLn('Save as GUI passed: toolbar button, cancel, Ctrl+Shift+S, unsaved source, copied images/logos/includes, destination workspace, retained caret/page and follow-up Save.');
 Timer.Enabled:=False; Application.Terminate;
 end;
 end;
 except on E:Exception do begin Failed:=True; Timer.Enabled:=False; WriteLn(StdErr,E.Message); Application.Terminate end end;
 finally Running:=False end;
end;
begin
 if (ParamCount<>1) or (Copy(ExpandFileName(ParamStr(1)),1,5)<>'/tmp/') then Halt(2);
 SourceDir:=IncludeTrailingPathDelimiter(ExtractFilePath(ExpandFileName(ParamStr(1)))); Root:=IncludeTrailingPathDelimiter(ExtractFileDir(ExcludeTrailingPathDelimiter(SourceDir))); DestDir:=Root+'destination/';
 ForceDirectories(SourceDir+'images'); ForceDirectories(DestDir); L:=TStringList.Create;
 try
 Check(CopyFile('native/assets/tramemath.png',SourceDir+'logo.png'),'Cover fixture'); Check(CopyFile('native/assets/tramemath.png',SourceDir+'images/client.png'),'Client fixture'); Check(CopyFile('native/assets/tramemath.png',SourceDir+'images/diagram.png'),'Image fixture');
 L.Text:='>> b=3m <<'+LineEnding+'![Included](logo.png){width=20%}'; L.SaveToFile(SourceDir+'part.calc'); L.SaveToFile(DestDir+'part.calc');
 with TFileStream.Create(DestDir+'logo.png',fmCreate) do try WriteBuffer(PChar('Existing destination image')^,26) finally Free end;
 L.Text:='---'+LineEnding+'title: Save as test'+LineEnding+'cover-image: logo.png'+LineEnding+'client-image: images/client.png'+LineEnding+'---'+LineEnding+'@cover'+LineEnding+'# Introduction'+LineEnding+'![Diagram](images/diagram.png){width=20%}'+LineEnding+'@include "part.calc"'; L.SaveToFile(ParamStr(1));
 finally L.Free end;
 Application.Initialize; R:=TRunner.Create; R.SourceDir:=SourceDir; R.DestDir:=DestDir; Application.CreateForm(TCalcForm,R.Window); R.Window.Show;
 R.DialogTimer:=TTimer.Create(nil); R.DialogTimer.Enabled:=False; R.DialogTimer.Interval:=200; R.DialogTimer.OnTimer:=@R.DriveDialog;
 R.Timer:=TTimer.Create(nil); R.Timer.Interval:=100; R.Timer.OnTimer:=@R.Tick; R.Started:=GetTickCount64;
 Application.Run; R.DialogTimer.Free; R.Timer.Free; R.Free; if Failed then Halt(1);
end.
