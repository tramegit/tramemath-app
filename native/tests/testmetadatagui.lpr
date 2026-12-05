program TestMetadataGUI;
{$mode objfpc}{$H+}
uses cthreads, Interfaces, Forms, Controls, Classes, SysUtils, Graphics,
 StdCtrls, ExtCtrls, MainForm, SynEdit, MetadataDialog, CalcMetadata,CalcSyntax;
type
 TRunner=class
  Window:TCalcForm; Timer:TTimer; Stage:Integer; Started:QWord; Original:string; DialogTimer:TTimer;
  procedure DriveDialog(Sender:TObject);
  procedure Tick(Sender:TObject);
 end;
var Runner:TRunner; Failed:Boolean=False;
procedure TRunner.DriveDialog(Sender:TObject);
var D:TMetadataDialog; I:Integer; Bitmap:TBitmap; PNG:TPortableNetworkGraphic;
begin
 try
 if Stage in [1,3,6] then begin
 D:=nil; for I:=0 to Screen.FormCount-1 do if Screen.Forms[I] is TMetadataDialog then D:=TMetadataDialog(Screen.Forms[I]);
 if D=nil then Exit;
 if Stage=1 then begin D.TitleEdit.Text:='Cancelado'; D.CoverCheck.Checked:=True; D.LanguageCombo.ItemIndex:=2; for I:=0 to D.ControlCount-1 do if D.Controls[I] is TDarkCommand then if D.Controls[I].Caption='Cancel' then TDarkCommand(D.Controls[I]).Click end
 else begin
 if Stage=3 then begin
 D.TitleEdit.Text:='Memória de cálculo — diálogo'; D.SubtitleEdit.Text:='Subtitle editado'; D.AuthorEdit.Text:='Paulo'; D.DateEdit.Text:='2026-12-01';
 D.ProjectEdit.Text:='Factory'; D.CompanyEdit.Text:='Trame Engineering'; D.RevisionEdit.Text:='01'; D.ClientEdit.Text:='Client Industries';
 D.CoverImageEdit.Text:='company.png'; D.ClientImageEdit.Text:='client.svg'; D.CoverCheck.Checked:=True;
 D.LanguageCombo.ItemIndex:=1;
 end else begin
 if not D.CoverCheck.Checked or (D.ClientEdit.Text<>'Client Industries') or (D.CoverImageEdit.Text<>'company.png') or (D.ClientImageEdit.Text<>'client.svg') then raise Exception.Create('Cover fields not restored on reopen');
 if D.LanguageCombo.ItemIndex<>1 then raise Exception.Create('Field language not restored on reopen');
 D.CoverCheck.Checked:=False; D.LanguageCombo.ItemIndex:=2;
 end;
 DialogTimer.Enabled:=False; D.Invalidate; Application.ProcessMessages; D.Repaint;
 Bitmap:=D.GetFormImage; PNG:=TPortableNetworkGraphic.Create;
 try PNG.Assign(Bitmap); PNG.SaveToFile('/tmp/tramemath-dialog.png') finally PNG.Free; Bitmap.Free end;
 for I:=0 to D.ControlCount-1 do if D.Controls[I] is TDarkCommand then if D.Controls[I].Caption='Apply' then TDarkCommand(D.Controls[I]).Click;
 DialogTimer.Enabled:=False; end; Exit;
 end;
 except on E:Exception do begin Failed:=True; WriteLn(StdErr,E.Message); Application.Terminate end end;
end;
procedure TRunner.Tick(Sender:TObject);
var Editor:TSynEdit; MetadataButton,SaveButton,ExitButton:TDarkCommand; Status:TLabel;
 D:TMetadataDialog; I:Integer; M:TDocumentMetadata; Body,Header:string; Bitmap:TBitmap; PNG:TPortableNetworkGraphic;
 procedure Visit(C:TControl);
 var K:Integer;
 begin
 if C is TSynEdit then Editor:=TSynEdit(C);
 if (C is TLabel) and (Pos('Preview updated',C.Caption)>0) then Status:=TLabel(C);
 if C is TDarkCommand then case C.Caption of 'Document':MetadataButton:=TDarkCommand(C); 'Save':SaveButton:=TDarkCommand(C); 'Close':ExitButton:=TDarkCommand(C) end;
 if C is TWinControl then for K:=0 to TWinControl(C).ControlCount-1 do Visit(TWinControl(C).Controls[K]);
 end;
begin
 try
 if GetTickCount64-Started>45000 then raise Exception.Create('Tempo de teste excedido');
 Editor:=nil; MetadataButton:=nil; SaveButton:=nil; ExitButton:=nil; Status:=nil; Visit(Window);
 if (Editor=nil) or (MetadataButton=nil) then raise Exception.Create('Editor ou comando Document ausente');
 case Stage of
 0:begin if Status=nil then Exit; Original:=Editor.Text; Stage:=1; Timer.Enabled:=False; DialogTimer.Enabled:=True; MetadataButton.Click; Stage:=2; Timer.Enabled:=True end;
 2:begin if Editor.Text<>Original then begin WriteLn('Original: ',Original); WriteLn('Atual: ',Editor.Text); raise Exception.Create('Cancel alterou o documento') end; Stage:=3; Timer.Enabled:=False; DialogTimer.Enabled:=True; MetadataButton.Click; Stage:=4; Timer.Enabled:=True end;
 4:begin
 ReadMetadata(Editor.Text,M,Body,Header);
 if M.Title<>'Memória de cálculo — diálogo' then raise Exception.Create('Title do diálogo não foi aplicado');
 if (M.Subtitle<>'Subtitle editado') or (M.Author<>'Paulo') or (M.Date<>'2026-12-01') then raise Exception.Create('Campos incorretos');
 if not M.CoverPage or (M.Project<>'Factory') or (M.Company<>'Trame Engineering') or (M.Client<>'Client Industries') or (M.Revision<>'01') or (M.CoverImage<>'company.png') or (M.ClientImage<>'client.svg') then raise Exception.Create('Optional cover fields not applied');
 if M.Language<>'pt' then raise Exception.Create('Portuguese field language was not applied');
 if Trim(WithCoverDirective(Body,False))<>Trim(Original) then raise Exception.Create('Body changed beyond cover insertion');
 SaveButton.Click; Stage:=5;
 end;
 5:begin
 if Status=nil then Exit;
 Stage:=6; Timer.Enabled:=False; DialogTimer.Enabled:=True; MetadataButton.Click; Stage:=7; Timer.Enabled:=True;
 end;
 7:begin
 ReadMetadata(Editor.Text,M,Body,Header); if M.CoverPage or HasCoverDirective(Editor.Text) then raise Exception.Create('Checkbox did not remove @cover');
 if M.Client<>'Client Industries' then raise Exception.Create('Removing cover lost client metadata');
 if M.Language<>'es' then raise Exception.Create('Spanish field language was not applied');
 Editor.Undo; Stage:=8;
 end;
 8:begin
 ReadMetadata(Editor.Text,M,Body,Header); if not M.CoverPage then raise Exception.Create('Dialog changes are not one undo operation');
 if M.Language<>'pt' then raise Exception.Create('Undo did not restore Portuguese field language');
 SaveButton.Click; Stage:=9;
 end;
 9:begin
 if Status=nil then Exit; Timer.Enabled:=False;
 WriteLn('Document dialog GUI passed: language selection, cancel, metadata and logos, cover insertion/removal, reopen, single-step language undo, save and rendering.'); ExitButton.Click;
 end;
 end;
 except on E:Exception do begin Timer.Enabled:=False; WriteLn(StdErr,E.Message); Failed:=True; Application.Terminate end end;
end;
begin
 if (ParamCount<>1) or (Copy(ExpandFileName(ParamStr(1)),1,5)<>'/tmp/') then begin WriteLn('Informe uma pasta de teste em /tmp'); Halt(2) end;
 Application.Initialize;  Runner:=TRunner.Create;
 Application.CreateForm(TCalcForm,Runner.Window); Runner.Window.Show;
 Runner.DialogTimer:=TTimer.Create(nil); Runner.DialogTimer.Enabled:=False; Runner.DialogTimer.Interval:=200; Runner.DialogTimer.OnTimer:=@Runner.DriveDialog;
 Runner.Timer:=TTimer.Create(nil); Runner.Timer.Interval:=200; Runner.Timer.OnTimer:=@Runner.Tick; Runner.Started:=GetTickCount64;
 Application.Run; Runner.DialogTimer.Free; Runner.Timer.Free; Runner.Free; if Failed then Halt(1);
end.
