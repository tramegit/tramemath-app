program TestUpgradeGUI;
{$mode objfpc}{$H+}
uses cthreads,Interfaces,Forms,Classes,SysUtils,Controls,StdCtrls,ExtCtrls,Graphics,
 SynEdit,MainForm,WorkspaceBrowser,ImportFileDialog,CalcMetadata;
type
 TRunner=class
 Window:TCalcForm; Timer:TTimer; Started:QWord; Stage:Integer;
 Editor:TSynEdit; Decimals:TComboBox; Preview:TScrollBox; Ready:Boolean;
 procedure Visit(C:TControl);
 procedure Tick(Sender:TObject);
 end;
var R:TRunner; Failed:Boolean=False; ConstructionStart:QWord; Source:TStringList; I:Integer;
procedure Check(OK:Boolean; const MessageText:string);
begin if not OK then raise Exception.Create(MessageText) end;
procedure TRunner.Visit(C:TControl);
var J:Integer;
begin
 if C is TSynEdit then Editor:=TSynEdit(C);
 if C is TScrollBox then Preview:=TScrollBox(C);
 if (C is TComboBox) and (C.Name='ResultDecimals') then Decimals:=TComboBox(C);
 if (C is TLabel) and (Pos('Preview updated',C.Caption)>0) then Ready:=True;
 if C is TSplitter then Check(TSplitter(C).ResizeStyle=rsLine,'Splitter still resizes every drag event');
 if C is TWinControl then for J:=0 to TWinControl(C).ControlCount-1 do Visit(TWinControl(C).Controls[J]);
end;
procedure TRunner.Tick(Sender:TObject);
var J:Integer; BeginResize:QWord; D:TImportFileDialog; ImportButton:TButton; Imported:TStringList; PNG:TPortableNetworkGraphic; Image:TBitmap;
begin
 try
 Check(GetTickCount64-Started<60000,'Upgrade GUI timed out'); Ready:=False; Visit(Window); if not Ready then Exit;
 Timer.Enabled:=False;
 Check((Editor<>nil) and (Decimals<>nil) and (Preview<>nil),'Missing view controls');
 if Stage=0 then begin
 Check(Preview.ControlCount=6,'Forced page breaks did not produce six pages');
 BeginResize:=GetTickCount64;
 for J:=1 to 100 do begin Window.Width:=1200+(J mod 25)*8; Editor.Parent.Width:=400+(J mod 10)*8; Application.ProcessMessages end;
 Window.Width:=1440; Editor.Parent.Width:=500;
 WriteLn('100 window/pane resizes: ',GetTickCount64-BeginResize,' ms');
 Check(GetTickCount64-BeginResize<5000,'Resize events blocked the UI');
 BeginResize:=GetTickCount64; for J:=1 to 500 do Preview.OnResize(Preview);
 Check(GetTickCount64-BeginResize<1000,'Preview resize is not deferred');
 D:=TImportFileDialog.Create(Window);
 try
 D.SetFolder(ParamStr(1)); D.SourceEdit.Text:=ExpandFileName('native/tests/fixtures/cantoneira-simples.sm');
 Check(D.NameEdit.Text='cantoneira-simples.calc','SMath destination filename');
 ImportButton:=nil;
 for J:=0 to D.ControlCount-1 do if (D.Controls[J] is TButton) and (D.Controls[J].Caption='Import') then ImportButton:=TButton(D.Controls[J]);
 Check(ImportButton<>nil,'Import button missing'); ImportButton.Click;
 Check(D.ModalResult=mrOK,'SMath dialog conversion failed'); Check(FileExists(D.ImportedPath),'Converted file missing');
 Imported:=TStringList.Create; try Imported.LoadFromFile(D.ImportedPath); Check(ReadDecimalPlaces(Imported.Text)=4,'SMath precision missing'); Check(Pos('N_cRd',Imported.Text)>0,'Formula missing') finally Imported.Free end;
 finally D.Free end;
 Decimals.ItemIndex:=5; Decimals.OnChange(Decimals); Check(ReadDecimalPlaces(Editor.Text)=4,'GUI did not store precision');
 Stage:=1; Timer.Enabled:=True;
 end else if Stage=1 then begin
 Check(Decimals.ItemIndex=5,'Precision not retained after rendering');
 Image:=Window.GetFormImage; PNG:=TPortableNetworkGraphic.Create;
 try PNG.Assign(Image); PNG.SaveToFile('/tmp/tramemath-0.3-ui.png') finally PNG.Free; Image.Free end;
 Editor.Undo; Check(ReadDecimalPlaces(Editor.Text)=-1,'Precision change is not one undo operation');
 Stage:=2; Timer.Enabled:=True;
 end else begin
 Check(Decimals.ItemIndex=0,'Precision selector did not follow Undo');
 WriteLn('Upgrade GUI passed: responsive resizing, six forced pages, SMath dialog import, saved decimals and undo.'); Application.Terminate;
 end;
 except on E:Exception do begin Failed:=True; Timer.Enabled:=False; WriteLn(StdErr,E.Message); Application.Terminate end end;
end;
begin
 if (ParamCount<>1) or (Copy(ExpandFileName(ParamStr(1)),1,5)<>'/tmp/') then Halt(2);
 ForceDirectories(ParamStr(1)); Source:=TStringList.Create;
 try
 Source.Text:='# Responsive preview';
 for I:=1 to 6 do begin if I>1 then Source.Add('@newpage'); Source.Add('# Page '+IntToStr(I)); Source.Add('>> x=1/3 % Example result <<'); Source.Add('@line') end;
 Source.SaveToFile(IncludeTrailingPathDelimiter(ParamStr(1))+'a.calc');
 finally Source.Free end;
 Application.Initialize; R:=TRunner.Create; ConstructionStart:=GetTickCount64;
 Application.CreateForm(TCalcForm,R.Window); WriteLn('Window construction: ',GetTickCount64-ConstructionStart,' ms'); R.Window.Show;
 R.Timer:=TTimer.Create(nil); R.Timer.Interval:=200; R.Timer.OnTimer:=@R.Tick; R.Started:=GetTickCount64;
 Application.Run; R.Timer.Free; R.Free; if Failed then Halt(1);
end.
