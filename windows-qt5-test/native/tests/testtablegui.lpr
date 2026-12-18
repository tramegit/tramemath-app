program TestTableGUI;
{$mode objfpc}{$H+}
uses cthreads,Interfaces,Forms,Controls,Classes,SysUtils,StdCtrls,ExtCtrls,Graphics,
 MainForm,SynEdit,TableDialog,TableSyntax,TableLibrary,Grids,Buttons;
type
 TRunner=class
  Window:TCalcForm; Timer,DialogTimer:TTimer; Stage:Integer; Started:QWord;
  Editor:TSynEdit; TableButton:TDarkCommand; Ready:Boolean; Original,Created:string;
  RenameCancelled:Boolean;
  procedure Visit(C:TControl);
  procedure Tick(Sender:TObject);
  procedure Drive(Sender:TObject);
  procedure ConfirmDeletion(Sender:TObject);
  procedure RenameDescription(Sender:TObject);
 end;
function setenv(Name,Value:PChar; Overwrite:Integer):Integer; cdecl; external 'c';
var environ:PPChar; cvar; external;
var R:TRunner; Failed:Boolean=False; Source:TStringList;
procedure Check(OK:Boolean; const MessageText:string);
begin if not OK then raise Exception.Create(MessageText) end;
procedure TRunner.Visit(C:TControl);
var I:Integer;
begin
 if C is TCustomPanel then Check(TCustomPanel(C).Caption='','Panel caption remains: '+C.Name);
 if C is TSynEdit then Editor:=TSynEdit(C);
 if (C is TDarkCommand) and (C.Caption='Table') then TableButton:=TDarkCommand(C);
 if (C is TLabel) and (Pos('Preview updated',C.Caption)=1) then Ready:=True;
 if C is TWinControl then for I:=0 to TWinControl(C).ControlCount-1 do Visit(TWinControl(C).Controls[I]);
end;
procedure TRunner.Drive(Sender:TObject);
var D:TTableDialog; I:Integer; B:TButton; Rect:TRect; Bitmap:TBitmap; PNG:TPortableNetworkGraphic; Confirm:TTimer; Saved:TMarkdownTable; SavedPath:string;
begin
 try
 D:=nil; for I:=0 to Screen.FormCount-1 do if Screen.Forms[I] is TTableDialog then D:=TTableDialog(Screen.Forms[I]); if D=nil then Exit;
 DialogTimer.Enabled:=False;
 if Stage=1 then begin D.Grid.Cells[0,0]:='Cancelled'; D.ModalResult:=mrCancel; Exit end;
 if Stage=3 then begin
 Check((goEditing in D.Grid.Options) and (goColSizing in D.Grid.Options) and (goRowSizing in D.Grid.Options),'Grid editing/resizing disabled');
 D.FixedColsSpin.Value:=1; D.FixedColsSpin.OnChange(D.FixedColsSpin);
 Rect:=D.Grid.CellRect(0,0); D.Grid.OnMouseDown(D.Grid,mbLeft,[],Rect.Left+2,Rect.Top+2); D.CellEdit.Text:='Item';
 Check(D.Grid.Cells[0,0]='Item','Fixed header editing failed');
 D.Grid.Cells[1,0]:='Value'; D.Grid.Cells[2,0]:='Notes';
 D.Grid.Cells[0,1]:='Group'; D.Grid.Cells[1,1]:='Header details';
 D.Grid.Cells[0,2]:='Length'; D.Grid.Cells[1,2]:='>> a %m% <<'; D.Grid.Cells[2,2]:='A | B';
 D.Grid.Cells[0,3]:='Last'; D.Grid.Cells[1,3]:='12';
 D.DescriptionEdit.Text:='Design data'; D.RowsSpin.Value:=6; D.RowsSpin.OnChange(D.RowsSpin); D.ColsSpin.Value:=4; D.ColsSpin.OnChange(D.ColsSpin);
 Check((D.Grid.RowCount=6) and (D.Grid.ColCount=4),'Grid dimensions did not grow');
 Check(D.Grid.Cells[1,2]='>> a %m% <<','Growing grid discarded values');
 D.RowsSpin.Value:=4; D.RowsSpin.OnChange(D.RowsSpin); D.ColsSpin.Value:=3; D.ColsSpin.OnChange(D.ColsSpin); D.FixedRowsSpin.Value:=2; D.FixedRowsSpin.OnChange(D.FixedRowsSpin);
 Check((D.Grid.FixedRows=2) and (D.Grid.FixedCols=1),Format('Fixed grid rows/columns not set: grid %d/%d, controls %d/%d',[D.Grid.FixedRows,D.Grid.FixedCols,D.FixedRowsSpin.Value,D.FixedColsSpin.Value]));
 D.Grid.ColWidths[1]:=230; D.Grid.RowHeights[2]:=42; D.Width:=1000; D.Height:=650;
 Check(D.Grid.Cells[1,2]='>> a %m% <<','Window resize discarded values');
 D.SaveTemplateButton.Click; Check((D.TemplateList.Count=1) and (D.TemplateList.Items[0]='Design data'),'Saved table description not listed');
 SavedPath:=IncludeTrailingPathDelimiter(ParamStr(1))+'tables/design-data.calc';
 D.Grid.Cells[1,2]:='>> a*2 %m% <<'; D.Grid.ColWidths[1]:=280; D.DescriptionEdit.Text:='Updated design data'; D.UpdateTemplateButton.Click;
 Check((D.TemplateList.Count=1) and (D.TemplateList.Items[0]='Updated design data'),'Update created a copy or failed to refresh description');
 Saved:=LoadTableTemplate(SavedPath);
 try Check((Saved.Cell(2,1)='>> a*2 %m% <<') and (Saved.Widths[1]='280'),'Update did not persist grid/width in the same file') finally Saved.Free end;
 D.Grid.Cells[1,2]:='Unsaved cell';
 RenameCancelled:=True; Confirm:=TTimer.Create(nil); Confirm.Interval:=100; Confirm.OnTimer:=@RenameDescription;
 try D.RenameTemplateButton.Click finally Confirm.Free end;
 Check((D.TemplateList.Items[0]='Updated design data') and (D.Grid.Cells[1,2]='Unsaved cell'),'Cancel rename modified the template or grid');
 RenameCancelled:=False; Confirm:=TTimer.Create(nil); Confirm.Interval:=100; Confirm.OnTimer:=@RenameDescription;
 try D.RenameTemplateButton.Click finally Confirm.Free end;
 Check((D.TemplateList.Count=1) and (D.TemplateList.Items[0]='Renamed design data') and (D.DescriptionEdit.Text='Renamed design data'),'Rename created a copy or failed to refresh list and loaded description');
 Check(D.Grid.Cells[1,2]='Unsaved cell','Rename discarded unsaved grid edits');
 Saved:=LoadTableTemplate(SavedPath);
 try Check((Saved.Caption='Renamed design data') and (Saved.Cell(2,1)='>> a*2 %m% <<') and (Saved.Widths[1]='280'),'Rename saved unsaved grid edits or changed widths') finally Saved.Free end;
 D.Grid.Cells[1,2]:='>> a %m% <<'; D.Grid.ColWidths[1]:=230; D.DescriptionEdit.Text:='Design data'; D.UpdateTemplateButton.Click;
 D.Grid.Cells[1,2]:='Temporary'; D.Grid.ColWidths[1]:=300; D.DescriptionEdit.Text:='Temporary'; D.LoadTemplateButton.Click;
 Check((D.Grid.Cells[1,2]='>> a %m% <<') and (D.Grid.ColWidths[1]=230) and (D.DescriptionEdit.Text='Design data'),'Template did not restore cells, widths and description');
 Check(not D.ReplacesExisting,'Loading a template changed insertion into replacement');
 Confirm:=TTimer.Create(nil); Confirm.Interval:=100; Confirm.OnTimer:=@ConfirmDeletion;
 try D.DeleteTemplateButton.Click finally Confirm.Free end;
 Check(D.TemplateList.Count=0,'Delete did not remove the selected saved table');
 D.SaveTemplateButton.Click;
 D.Invalidate; Application.ProcessMessages; D.Repaint; Bitmap:=D.GetFormImage; PNG:=TPortableNetworkGraphic.Create;
 try PNG.Assign(Bitmap); PNG.SaveToFile('/tmp/tramemath-table-dialog.png') finally PNG.Free; Bitmap.Free end;
 end else if Stage=6 then begin
 Check((D.RowsSpin.Value=4) and (D.ColsSpin.Value=3),'Table dimensions not reloaded');
 Check((D.Grid.FixedRows=2) and (D.Grid.FixedCols=1),'Fixed rows/columns not reloaded');
 Check((D.DescriptionEdit.Text='Design data') and (D.Grid.Cells[1,2]='>> a %m% <<'),'Data not reloaded');
 Check(D.Grid.ColWidths[1]=230,'Column width not reloaded from .calc');
 Check((D.TemplateList.Count=1) and (D.TemplateList.Items[0]='Design data'),'Saved template not reloaded');
 D.Grid.Cells[1,2]:='>> a*a %m^2% <<'; D.DescriptionEdit.Text:='Updated data';
 end;
 B:=nil; for I:=0 to D.ComponentCount-1 do if (D.Components[I] is TButton) and (TButton(D.Components[I]).Caption='Apply') then B:=TButton(D.Components[I]);
 Check(B<>nil,'Apply button missing'); B.Click;
 except on E:Exception do begin Failed:=True; DialogTimer.Enabled:=False; WriteLn(StdErr,E.Message); for I:=0 to Screen.FormCount-1 do if Screen.Forms[I] is TTableDialog then Screen.Forms[I].ModalResult:=mrCancel; Application.Terminate end end;
end;
procedure TRunner.RenameDescription(Sender:TObject);
var I:Integer; Form:TForm; Found:Boolean;
 procedure FillEdit(C:TControl);
 var J:Integer;
 begin
 if C is TEdit then begin TEdit(C).Text:='Renamed design data'; Found:=True end;
 if C is TWinControl then for J:=0 to TWinControl(C).ControlCount-1 do FillEdit(TWinControl(C).Controls[J]);
 end;
begin
 for I:=0 to Screen.FormCount-1 do begin
 Form:=Screen.Forms[I]; if Form.Caption<>'Rename table template' then Continue;
 TTimer(Sender).Enabled:=False;
 if RenameCancelled then Form.ModalResult:=mrCancel
 else begin Found:=False; FillEdit(Form); if not Found then begin Failed:=True; WriteLn(StdErr,'Rename description field missing'); Form.ModalResult:=mrCancel end else Form.ModalResult:=mrOK end;
 Exit;
 end;
end;
procedure TRunner.ConfirmDeletion(Sender:TObject);
var I,J:Integer; Form:TForm; C:TComponent;
begin
 for I:=0 to Screen.FormCount-1 do begin
 Form:=Screen.Forms[I]; if (Form is TTableDialog) or (Form=Window) then Continue;
 for J:=0 to Form.ComponentCount-1 do begin
 C:=Form.Components[J];
 if (C is TBitBtn) and (TBitBtn(C).ModalResult=mrYes) then begin TBitBtn(C).Click; Exit end;
 if (C is TButton) and (TButton(C).ModalResult=mrYes) then begin TButton(C).Click; Exit end;
 end;
 end;
end;
procedure TRunner.Tick(Sender:TObject);
var I:Integer; Table:TMarkdownTable;
begin
 try
 Check(GetTickCount64-Started<45000,'Table GUI test timed out'); Ready:=False; Visit(Window);
 Check((Editor<>nil) and (TableButton<>nil),'Editor or Table command missing');
 case Stage of
 0:begin if not Ready then Exit; Original:=Editor.Text; Editor.CaretXY:=Point(1,5); Stage:=1; Timer.Enabled:=False; DialogTimer.Enabled:=True; TableButton.Click; Stage:=2; Timer.Enabled:=True end;
 2:begin
 Check(Editor.Text=Original,'Cancel modified the source'); Stage:=3; Timer.Enabled:=False; DialogTimer.Enabled:=True; TableButton.Click; Stage:=4; Timer.Enabled:=True;
 end;
 4:begin
 Created:=Editor.Text; Check((Pos('Anchor text',Created)>0) and (Pos('End marker',Created)>0),'Insertion removed surrounding prose');
 Check(Pos('A \| B',Created)>0,'Literal pipe not escaped'); Stage:=5;
 end;
 5:begin
 if not Ready then Exit;
 I:=0; while (I<Editor.Lines.Count) and (Pos('Length',Editor.Lines[I])=0) do Inc(I); Check(I<Editor.Lines.Count,'Inserted table missing');
 Editor.CaretXY:=Point(4,I+1); Stage:=6; Timer.Enabled:=False; DialogTimer.Enabled:=True; TableButton.Click; Stage:=7; Timer.Enabled:=True;
 end;
 7:begin
 Check((Pos('Updated data',Editor.Text)>0) and (Pos('Design data',Editor.Text)=0),'Edit did not replace nearby table');
 Check(Pos('a*a',Editor.Text)>0,'Edited cell not applied');
 Editor.Undo; Check(Editor.Text=Created,'Editing table is not one undo operation'); Stage:=8;
 end;
 8:begin
 if not Ready then Exit;
 Table:=FindNearbyTable(Editor.Lines,Editor.CaretY-1); try Check(Table<>nil,'Table missing after undo') finally Table.Free end;
 WriteLn('GUI passed: saved column widths, template descriptions, save/load/delete and reopen, fixed headers, grid resizing, nearby table editing and undo.'); Timer.Enabled:=False; Application.Terminate;
 end;
 end;
 except on E:Exception do begin Failed:=True; Timer.Enabled:=False; WriteLn(StdErr,E.Message); Application.Terminate end end;
end;
begin
 if (ParamCount<>1) or (Copy(ExpandFileName(ParamStr(1)),1,5)<>'/tmp/') then Halt(2);
 ForceDirectories(ParamStr(1)); Source:=TStringList.Create;
 setenv('TRAMEMATH_USER_TABLES',PChar(IncludeTrailingPathDelimiter(ParamStr(1))+'tables'),1);
 System.EnvP:=environ;
 Check(GetEnvironmentVariable('TRAMEMATH_USER_TABLES')=IncludeTrailingPathDelimiter(ParamStr(1))+'tables','Test template folder was not isolated');
 try Source.Text:='# Tables'+#10+'>> a=2m <<'+#10+#10+'Anchor text'+#10+#10+#10+'End marker'; Source.SaveToFile(IncludeTrailingPathDelimiter(ParamStr(1))+'a.calc') finally Source.Free end;
 Application.Initialize; R:=TRunner.Create; Application.CreateForm(TCalcForm,R.Window); R.Window.Show;
 R.DialogTimer:=TTimer.Create(nil); R.DialogTimer.Enabled:=False; R.DialogTimer.Interval:=100; R.DialogTimer.OnTimer:=@R.Drive;
 R.Timer:=TTimer.Create(nil); R.Timer.Interval:=100; R.Timer.OnTimer:=@R.Tick; R.Started:=GetTickCount64;
 Application.Run; R.DialogTimer.Free; R.Timer.Free; R.Free; if Failed then Halt(1);
end.
