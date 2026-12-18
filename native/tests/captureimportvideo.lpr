program CaptureImportVideo;
{$mode objfpc}{$H+}
uses cthreads,Interfaces,Forms,Classes,SysUtils,Controls,StdCtrls,ExtCtrls,Graphics,MainForm,ImportFileDialog,WorkspaceBrowser,SynEdit,DarkControls;
type TCapture=class
 Main:TCalcForm; Timer:TTimer; Started:QWord; Stage:Integer; Ready:Boolean;
 Browser:TWorkspaceBrowser; Dialog:TImportFileDialog;
 procedure Visit(C:TControl);procedure Tick(Sender:TObject);procedure Shot(const Name:string);
 end;
var R:TCapture;Failed:Boolean;
procedure TCapture.Visit(C:TControl);
var I:Integer;
begin
 if C is TWorkspaceBrowser then Browser:=TWorkspaceBrowser(C);
 if (C is TLabel) and (Pos('Preview updated',C.Caption)=1) then Ready:=True;
 if (C is TLabel) and (Pos('Error —',C.Caption)=1) then raise Exception.Create(C.Caption);
 if C is TWinControl then for I:=0 to TWinControl(C).ControlCount-1 do Visit(TWinControl(C).Controls[I]);
end;
procedure TCapture.Shot(const Name:string);
var B:TBitmap;P:TPortableNetworkGraphic;
begin
 Main.Repaint;B:=Main.GetFormImage;P:=TPortableNetworkGraphic.Create;
 try P.Assign(B);P.SaveToFile('/tmp/tramemath-import-video/shots/'+Name+'.png') finally P.Free;B.Free end;
 if Assigned(Dialog) then begin Dialog.Repaint;B:=Dialog.GetFormImage;P:=TPortableNetworkGraphic.Create;try P.Assign(B);P.SaveToFile('/tmp/tramemath-import-video/shots/'+Name+'-dialog.png') finally P.Free;B.Free end end;
 WriteLn('Captured ',Name);
end;
procedure TCapture.Tick(Sender:TObject);
var I:Integer;B:TButton;Imported:string;
begin
 Timer.Enabled:=False;
 try
 if GetTickCount64-Started>60000 then raise Exception.Create('Timed out');Ready:=False;Visit(Main);
 case Stage of
 0:begin if not Ready then begin Timer.Enabled:=True;Exit end;Shot('01-workspace');Dialog:=TImportFileDialog.Create(Main);Dialog.SetFolder(ParamStr(1));Dialog.Show;Inc(Stage) end;
 1:begin Shot('02-import');Dialog.SourceEdit.Text:='/tmp/tramemath-import-video/example.sm';Inc(Stage) end;
 2:begin Shot('03-source');B:=nil;for I:=0 to Dialog.ControlCount-1 do if (Dialog.Controls[I] is TButton) and (Dialog.Controls[I].Caption='Import') then B:=TButton(Dialog.Controls[I]);if B=nil then raise Exception.Create('No import button');B.Click;if Dialog.ModalResult<>mrOK then raise Exception.Create('Import failed');Imported:=Dialog.ImportedPath;FreeAndNil(Dialog);Browser.Refresh(Imported);Browser.OnOpenFile(Browser,Imported);Inc(Stage) end;
 3:begin if not Ready then begin Timer.Enabled:=True;Exit end;Shot('04-converted');for I:=0 to Main.ComponentCount-1 do if (Main.Components[I] is TDarkCommand) and (TDarkCommand(Main.Components[I]).Caption='Save') then TDarkCommand(Main.Components[I]).Click;Inc(Stage) end;
 4:begin Shot('05-saved');Application.Terminate end;
 end;
 except on E:Exception do begin Failed:=True;WriteLn(StdErr,E.Message);Application.Terminate end end;
 if not Application.Terminated then Timer.Enabled:=True;
end;
begin
 Application.Initialize;R:=TCapture.Create;Application.CreateForm(TCalcForm,R.Main);R.Main.Width:=1600;R.Main.Height:=900;R.Main.Show;
 R.Timer:=TTimer.Create(nil);R.Timer.Interval:=600;R.Timer.OnTimer:=@R.Tick;R.Started:=GetTickCount64;Application.Run;R.Timer.Free;R.Dialog.Free;R.Main.Free;R.Free;if Failed then Halt(1);
end.
