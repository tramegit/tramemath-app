program TestOfficeGUI;
{$mode objfpc}{$H+}
uses cthreads,Interfaces,Forms,Classes,SysUtils,Controls,StdCtrls,ExtCtrls,Dialogs,Menus,MainForm,SynEdit,Qt5,QtWidgets;
type
 TRunner=class
 Window:TCalcForm; Timer,DialogTimer:TTimer; Started:QWord; Stage:Integer; Running,Prepared,Ready:Boolean;
 Editor:TSynEdit; Formats:TPopupMenu; AutoRender:TCheckBox; ExportButton:TDarkCommand;
 Snapshot,Original,Destination:string;
 procedure Visit(C:TControl); procedure Tick(Sender:TObject); procedure Drive(Sender:TObject);
 end;
var R:TRunner; Root:string; Failed:Boolean=False;
procedure Check(Value:Boolean; const Message:string);
begin if not Value then raise Exception.Create(Message) end;
function ReadBytes(const Path:string):string;
var F:TFileStream;
begin F:=TFileStream.Create(Path,fmOpenRead); try SetLength(Result,F.Size); if Result<>'' then F.ReadBuffer(Result[1],Length(Result)) finally F.Free end end;
procedure TRunner.Visit(C:TControl);
var I:Integer;
begin
 if C is TSynEdit then Editor:=TSynEdit(C);
 if (C is TLabel) and (Pos('Preview updated',C.Caption)=1) then Ready:=True;
 if (C is TCheckBox) and (C.Name='AutomaticCalculation') then AutoRender:=TCheckBox(C);
 if (C is TDarkCommand) and (Pos('Export',C.Caption)=1) then ExportButton:=TDarkCommand(C);
 if C is TWinControl then for I:=0 to TWinControl(C).ControlCount-1 do Visit(TWinControl(C).Controls[I]);
end;
procedure TRunner.Drive(Sender:TObject);
var I:Integer; D:TSaveDialog; Dialog:QFileDialogH; DialogFocus:QWidgetH; Folder,Leaf:WideString;
begin
 D:=nil; for I:=0 to Window.ComponentCount-1 do if Window.Components[I] is TSaveDialog then D:=TSaveDialog(Window.Components[I]);
 if (D=nil) or not D.HandleAllocated then Exit;
 Dialog:=QFileDialogH(TQtFileDialog(D.Handle).Widget);
 if Stage=1 then begin DialogTimer.Enabled:=False; QDialog_reject(QDialogH(Dialog)); Exit end;
 if not Prepared then begin
 Folder:=UTF8Decode(Root); Leaf:=UTF8Decode(ExtractFileName(Destination));
 DialogFocus:=QApplication_focusWidget(); if DialogFocus<>nil then QWidget_clearFocus(DialogFocus);
 QFileDialog_setDirectory(Dialog,@Folder); QFileDialog_selectFile(Dialog,@Leaf); Prepared:=True; Exit;
 end;
 DialogTimer.Enabled:=False; QDialog_accept(QDialogH(Dialog));
end;
procedure TRunner.Tick(Sender:TObject);
begin
 if Running then Exit; Running:=True;
 try
 try
 Check(GetTickCount64-Started<60000,'Office GUI timeout'); Visit(Window); Formats:=TPopupMenu(Window.FindComponent('ExportFormats'));
 Check((Editor<>nil) and (Formats<>nil) and (ExportButton<>nil),'Missing export controls');
 case Stage of
 0:begin
 if not Ready then Exit; AutoRender.Checked:=False; Original:=ReadBytes(ParamStr(1));
 Editor.LogicalCaretXY:=Point(Length(Editor.Lines[Editor.Lines.Count-1])+1,Editor.Lines.Count); Editor.SelText:=LineEnding+'Unsaved note for export'; Snapshot:=Editor.Text;
 Check(Formats.Items.Count=4,'Expected PDF/DOCX/ODT/Octave choices');
 Stage:=1; Timer.Enabled:=False; DialogTimer.Enabled:=True; Formats.Items[1].Click; Stage:=2; Timer.Enabled:=True;
 end;
 2:begin
 Check(Editor.Text=Snapshot,'Cancel changed the worksheet'); Check(ReadBytes(ParamStr(1))=Original,'Cancel saved the source');
 Destination:=Root+'exported.docx'; Stage:=3; Prepared:=False; Timer.Enabled:=False; DialogTimer.Enabled:=True; Formats.Items[1].Click; Stage:=4; Timer.Enabled:=True;
 end;
 4:begin
 if not ExportButton.Enabled then Exit; Check(FileExists(Destination),'DOCX not exported'); Check(ReadBytes(Destination)[1]='P','DOCX is not an Office container');
 Check((Editor.Text=Snapshot) and (ReadBytes(ParamStr(1))=Original),'Export changed or saved the source');
 Destination:=Root+'exported.odt'; Stage:=5; Prepared:=False; Timer.Enabled:=False; DialogTimer.Enabled:=True; Formats.Items[2].Click; Stage:=6; Timer.Enabled:=True;
 end;
 6:begin
 if not ExportButton.Enabled then Exit; Check(FileExists(Destination),'ODT not exported'); Check(ReadBytes(Destination)[1]='P','ODT is not an Office container');
 Check((Editor.Text=Snapshot) and (ReadBytes(ParamStr(1))=Original),'ODT export changed the source');
 WriteLn('Office GUI passed: format menu, cancellation, native save dialogs, asynchronous DOCX/ODT, unsaved editor snapshot and unchanged source.'); Timer.Enabled:=False; Application.Terminate;
 end;
 end;
 except on E:Exception do begin Failed:=True; Timer.Enabled:=False; WriteLn(StdErr,E.Message); Application.Terminate end end;
 finally Running:=False end;
end;
begin
 if (ParamCount<>1) or (Copy(ExpandFileName(ParamStr(1)),1,5)<>'/tmp/') then Halt(2);
 Root:=IncludeTrailingPathDelimiter(ExtractFilePath(ExpandFileName(ParamStr(1)))); DeleteFile(Root+'exported.docx'); DeleteFile(Root+'exported.odt');
 Application.Initialize; R:=TRunner.Create; Application.CreateForm(TCalcForm,R.Window); R.Window.Show;
 R.DialogTimer:=TTimer.Create(nil); R.DialogTimer.Enabled:=False; R.DialogTimer.Interval:=150; R.DialogTimer.OnTimer:=@R.Drive;
 R.Timer:=TTimer.Create(nil); R.Timer.Interval:=100; R.Timer.OnTimer:=@R.Tick; R.Started:=GetTickCount64;
 Application.Run; R.DialogTimer.Free; R.Timer.Free; R.Window.Free; R.Free; if Failed then Halt(1);
end.
