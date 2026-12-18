program TestOptionsGUI;
{$mode objfpc}{$H+}
uses cthreads,Interfaces,Forms,Classes,SysUtils,Controls,StdCtrls,ExtCtrls,ComCtrls,Graphics,Types,MainForm,SynEdit,Spin,OptionsDialog,DocumentOptions;
type
 TCountingScroll=class(TScrollBox)
 public Calls:Integer;
 protected procedure AlignControls(AControl:TControl; var ARect:TRect); override;
 end;
 TRunner=class
 Window:TCalcForm; Timer,DialogTimer:TTimer; Started:QWord; Stage:Integer; Running:Boolean;
 Fold:TCheckBox; Editor:TSynEdit; OptionsButton:TDarkCommand; Commands:Integer; Original,Applied,BodyLine:string;
 procedure Visit(C:TControl); procedure Tick(Sender:TObject); procedure Drive(Sender:TObject);
 end;
var R:TRunner; Failed:Boolean=False;
procedure Check(OK:Boolean; const Message:string);
begin if not OK then raise Exception.Create(Message) end;
procedure TCountingScroll.AlignControls(AControl:TControl; var ARect:TRect);
begin Inc(Calls); inherited end;
procedure CheckLayout(C:TWinControl);
var I:Integer; Child:TControl;
begin
 for I:=0 to C.ControlCount-1 do begin Child:=C.Controls[I]; if not Child.Visible then Continue;
 Check((Child.Left>=0) and (Child.Top>=0) and (Child.Left+Child.Width<=C.ClientWidth+2) and (Child.Top+Child.Height<=C.ClientHeight+2),'Clipped Options control: '+Child.ClassName+' '+Child.Caption+' bounds='+IntToStr(Child.Left)+','+IntToStr(Child.Top)+','+IntToStr(Child.Width)+','+IntToStr(Child.Height)+' parent='+C.ClassName+' client='+IntToStr(C.ClientWidth)+','+IntToStr(C.ClientHeight));
 if Child is TWinControl then CheckLayout(TWinControl(Child));
 end;
end;
procedure Benchmark(Parent:TWinControl);
var B:TCountingScroll; I,Plain,Bulk:Integer; Image:TImage;
begin
 B:=TCountingScroll.Create(nil);
 try B.Parent:=Parent; B.SetBounds(0,0,40,40); B.Calls:=0;
 for I:=1 to 150 do begin Image:=TImage.Create(B); Image.Parent:=B; Image.SetBounds(0,I*2,20,20) end;
 Plain:=B.Calls; while B.ControlCount>0 do B.Controls[0].Free;
 B.Calls:=0; B.DisableAutoSizing; B.DisableAlign;
 try for I:=1 to 150 do begin Image:=TImage.Create(B); Image.SetBounds(0,I*2,20,20); Image.Parent:=B end;
 finally B.EnableAlign; B.EnableAutoSizing end; Bulk:=B.Calls;
 Check(Bulk<Plain,'Preview batching did not reduce alignment work'); WriteLn('Preview insertion alignment passes: ',Plain,' -> ',Bulk,' for 150 pages');
 finally B.Free end;
end;
procedure TRunner.Visit(C:TControl);
var I:Integer;
begin
 if (C is TCheckBox) and (C.Name='HideDocumentSettings') then Fold:=TCheckBox(C);
 if C is TSynEdit then Editor:=TSynEdit(C);
 if C is TDarkCommand then begin Inc(Commands); if C.Caption='Options' then OptionsButton:=TDarkCommand(C) end;
 if (C is TCheckBox) and (C.Caption='Auto calculate') then TCheckBox(C).Checked:=False;
 if C is TWinControl then for I:=0 to TWinControl(C).ControlCount-1 do Visit(TWinControl(C).Controls[I]);
end;
procedure TRunner.Drive(Sender:TObject);
var D:TOptionsDialog; Pages:TPageControl; I,J:Integer; Button:TButton; Bitmap:TBitmap; PNG:TPortableNetworkGraphic; Combo:TComboBox;
begin
 try
 D:=nil; for I:=0 to Screen.FormCount-1 do if Screen.Forms[I] is TOptionsDialog then D:=TOptionsDialog(Screen.Forms[I]); if D=nil then Exit;
 DialogTimer.Enabled:=False; D.Width:=760; D.Height:=650; Pages:=TPageControl(D.FindComponent('OptionsPages'));
 for I:=0 to Pages.PageCount-1 do begin Pages.ActivePageIndex:=I; Application.ProcessMessages; CheckLayout(Pages.ActivePage) end;
 if Stage=1 then TEdit(D.FindComponent('HeaderLine1')).Text:='Cancelled'
 else if Stage=3 then begin
 TFloatSpinEdit(D.FindComponent('Margin0')).Value:=25; TFloatSpinEdit(D.FindComponent('HeaderImageHeight')).Value:=24;
 TEdit(D.FindComponent('HeaderLine1')).Text:='Engineering report'; TEdit(D.FindComponent('HeaderLine3')).Text:='Project 42';
 TEdit(D.FindComponent('FooterLine2')).Text:='Revision A';
 Combo:=TComboBox(D.FindComponent('DocumentStyle')); Combo.ItemIndex:=Ord(dsBody); Combo.OnChange(Combo);
 TComboBox(D.FindComponent('StyleFamily')).Text:='DejaVu Serif'; TFloatSpinEdit(D.FindComponent('StyleSize')).Value:=12.5; TEdit(D.FindComponent('StyleColor')).Text:='#123456';
 Pages.ActivePageIndex:=5; D.Repaint; Bitmap:=D.GetFormImage; PNG:=TPortableNetworkGraphic.Create;
 try PNG.Assign(Bitmap); PNG.SaveToFile('/tmp/tramemath-options-dialog.png') finally PNG.Free; Bitmap.Free end;
 end else if Stage=5 then begin
 TEdit(D.FindComponent('StyleColor')).Text:='#zzzzzz';
 for I:=0 to D.ComponentCount-1 do if D.Components[I] is TButton then begin Button:=TButton(D.Components[I]); if Button.Caption='Apply' then Button.Click end;
 Check(D.ModalResult<>mrOK,'Invalid color was accepted');
 end else if Stage=7 then begin
 Check(TEdit(D.FindComponent('HeaderLine1')).Text='Engineering report','Header was not restored on reopen');
 Check(D.EditedOptions.Styles[dsBody].Size=12.5,'Font was not restored on reopen');
 end;
 for J:=0 to D.ComponentCount-1 do if D.Components[J] is TButton then begin Button:=TButton(D.Components[J]); if ((Stage=3) and (Button.Caption='Apply')) or ((Stage<>3) and (Button.Caption='Cancel')) then Button.Click end;
 except on E:Exception do begin if D<>nil then begin Bitmap:=D.GetFormImage; PNG:=TPortableNetworkGraphic.Create; try PNG.Assign(Bitmap); PNG.SaveToFile('/tmp/tramemath-options-failure.png') finally PNG.Free; Bitmap.Free end end; Failed:=True; WriteLn(StdErr,E.Message); Application.Terminate end end;
end;
procedure TRunner.Tick(Sender:TObject);
var O:TDocumentOptions;
begin
 if Running then Exit; Running:=True;
 try
 try
 Check(GetTickCount64-Started<45000,'Options GUI timeout'); Commands:=0; Visit(Window); Check((Editor<>nil) and (OptionsButton<>nil),'Missing Options command');
 case Stage of
 0:begin
 Check(Commands=13,'Expected thirteen main commands'); Original:=Editor.Text; Editor.LogicalCaretXY:=Point(4,3); BodyLine:=Editor.Lines[2];
 Stage:=1; Timer.Enabled:=False; DialogTimer.Enabled:=True; OptionsButton.Click; Stage:=2; Timer.Enabled:=True;
 end;
 2:begin Check(Editor.Text=Original,'Cancel changed worksheet'); Stage:=3; Timer.Enabled:=False; DialogTimer.Enabled:=True; OptionsButton.Click; Stage:=4; Timer.Enabled:=True end;
 4:begin
 O:=ReadDocumentOptions(Editor.Text); Check((O.MarginTop=25) and (O.HeaderImageHeight=24) and (O.HeaderLines[0]='Engineering report') and (O.HeaderLines[2]='Project 42') and (O.FooterLines[1]='Revision A'),'Options were not saved in metadata');
 Check((O.Styles[dsBody].Font='DejaVu Serif') and (O.Styles[dsBody].Size=12.5) and (O.Styles[dsBody].Color='#123456'),'Font settings were not saved');
 Check(Editor.Lines[Editor.LogicalCaretXY.Y-1]=BodyLine,'Caret no longer points to the original calculation line');
 Applied:=Editor.Text; Editor.Undo; Check(Editor.Text=Original,'Options were not one undo operation'); Editor.Redo; Check(Editor.Text=Applied,'Redo failed');
 Stage:=5; Timer.Enabled:=False; DialogTimer.Enabled:=True; OptionsButton.Click; Stage:=6; Timer.Enabled:=True;
 end;
 6:begin Check(Editor.Text=Applied,'Invalid or cancelled options modified the worksheet'); Stage:=7; Timer.Enabled:=False; DialogTimer.Enabled:=True; OptionsButton.Click; Stage:=8; Timer.Enabled:=True end;
 8:begin Check(Editor.Text=Applied,'Reopen/cancel changed source'); Check(Fold<>nil,'Missing fold checkbox'); Fold.Checked:=True; Application.ProcessMessages; Check(Editor.FoldState<>'','Metadata not folded'); Check(Editor.Text=Applied,'Folding changed source'); Fold.Checked:=False; Check(Editor.Text=Applied,'Unfolding changed source'); Benchmark(Window); Timer.Enabled:=False; WriteLn('Options GUI passed: Apply/Cancel, font persistence, validation, reopen, undo/redo, caret, responsive tabs, thirteen commands and preview batching.'); Application.Terminate end;
 end;
 except on E:Exception do begin Failed:=True; Timer.Enabled:=False; WriteLn(StdErr,E.Message); Application.Terminate end end;
 finally Running:=False end;
end;
begin
 if (ParamCount<>1) or (Copy(ExpandFileName(ParamStr(1)),1,5)<>'/tmp/') then Halt(2);
 Application.Initialize; R:=TRunner.Create; Application.CreateForm(TCalcForm,R.Window); R.Window.Show;
 R.DialogTimer:=TTimer.Create(nil); R.DialogTimer.Enabled:=False; R.DialogTimer.Interval:=150; R.DialogTimer.OnTimer:=@R.Drive;
 R.Timer:=TTimer.Create(nil); R.Timer.Interval:=150; R.Timer.OnTimer:=@R.Tick; R.Started:=GetTickCount64;
 Application.Run; R.DialogTimer.Free; R.Timer.Free; R.Free; if Failed then Halt(1);
end.
