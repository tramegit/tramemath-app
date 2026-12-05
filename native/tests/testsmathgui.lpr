program TestSMathGUI;
{$mode objfpc}{$H+}
uses cthreads,Interfaces,Forms,Classes,SysUtils,Controls,StdCtrls,ExtCtrls,
 MainForm,ImportFileDialog,WorkspaceBrowser,SynEdit;
type TRunner=class
 Window:TCalcForm; Timer:TTimer; Started:QWord; Stage:Integer;
 Editor:TSynEdit; Browser:TWorkspaceBrowser; Ready:Boolean; PageCount:Integer;
 procedure Visit(C:TControl); procedure Tick(Sender:TObject);
 end;
var R:TRunner; L:TStringList; Failed:Boolean=False;
procedure TRunner.Visit(C:TControl);
var I:Integer;
begin
 if C is TSynEdit then Editor:=TSynEdit(C); if C is TWorkspaceBrowser then Browser:=TWorkspaceBrowser(C);
 if C is TLabel then begin if Pos('Preview updated',C.Caption)=1 then Ready:=True; if Pos('Error —',C.Caption)=1 then raise Exception.Create(C.Caption) end;
 if C is TImage then Inc(PageCount);
 if C is TWinControl then for I:=0 to TWinControl(C).ControlCount-1 do Visit(TWinControl(C).Controls[I]);
end;
procedure TRunner.Tick(Sender:TObject);
var D:TImportFileDialog; B:TButton; I:Integer; Imported:string;
begin
 try
 if GetTickCount64-Started>60000 then raise Exception.Create('SMath GUI timed out'); Ready:=False; PageCount:=0; Visit(Window); if not Ready then Exit; Timer.Enabled:=False;
 if Stage=0 then begin
 D:=TImportFileDialog.Create(Window);
 try
 D.SetFolder(ParamStr(1)); D.SourceEdit.Text:=ExpandFileName(ParamStr(2)); B:=nil;
 for I:=0 to D.ControlCount-1 do if (D.Controls[I] is TButton) and (D.Controls[I].Caption='Import') then B:=TButton(D.Controls[I]);
 if B=nil then raise Exception.Create('Import button missing'); B.Click;
 if D.ModalResult<>mrOK then raise Exception.Create('Import did not complete'); Imported:=D.ImportedPath;
 finally D.Free end;
 Browser.Refresh(Imported); Browser.OnOpenFile(Browser,Imported); Stage:=1; Timer.Enabled:=True;
 end else begin
 if Pos('![SMath image',Editor.Text)=0 then raise Exception.Create('Embedded images absent from editor');
 if PageCount<2 then raise Exception.Create('Imported preview missing pages');
 WriteLn('SMath GUI passed: production Import dialog, embedded pictures, open and preview (',PageCount,' pages).'); Application.Terminate;
 end;
 except on E:Exception do begin Failed:=True; Timer.Enabled:=False; WriteLn(StdErr,E.Message); Application.Terminate end end;
end;
begin
 if ParamCount<>2 then Halt(2); if Copy(ExpandFileName(ParamStr(1)),1,5)<>'/tmp/' then Halt(2); ForceDirectories(ParamStr(1));
 L:=TStringList.Create; try L.Text:='>> a=1 <<';L.SaveToFile(IncludeTrailingPathDelimiter(ParamStr(1))+'a.calc') finally L.Free end;
 Application.Initialize; R:=TRunner.Create; Application.CreateForm(TCalcForm,R.Window); R.Window.Show;
 R.Timer:=TTimer.Create(nil); R.Timer.Interval:=200; R.Timer.OnTimer:=@R.Tick; R.Started:=GetTickCount64;
 Application.Run; R.Timer.Free; R.Free; if Failed then Halt(1);
end.
