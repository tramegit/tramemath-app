program CaptureSiteGUI;
{$mode objfpc}{$H+}
uses cthreads,Interfaces,Forms,Classes,SysUtils,Controls,StdCtrls,ExtCtrls,Graphics,StrUtils,MainForm,SynEdit;
type TCapture=class
 Main:TCalcForm; Timer:TTimer; Started:QWord; Stage:Integer;
 procedure Tick(Sender:TObject);
 function Ready(C:TControl):Boolean;
 end;
var R:TCapture; Failed:Boolean;
function TCapture.Ready(C:TControl):Boolean;
var I:Integer;
begin
 Result:=(C is TLabel) and StartsStr('Preview updated',C.Caption);
 if (not Result) and (C is TWinControl) then for I:=0 to TWinControl(C).ControlCount-1 do if Ready(TWinControl(C).Controls[I]) then Exit(True);
end;
procedure TCapture.Tick(Sender:TObject);
var I:Integer; B:TBitmap; P:TPortableNetworkGraphic; C:TComponent;
begin
 try
 if GetTickCount64-Started>60000 then raise Exception.Create('Capture timed out');
 if Stage=0 then begin
 for I:=0 to Main.ComponentCount-1 do begin
 C:=Main.Components[I];
 if C is TSynEdit then TSynEdit(C).Font.Size:=12;
 if (C is TCheckBox) and StartsStr('Show numerical substitution',TCheckBox(C).Caption) and ((Pos('06-arrays',ParamStr(1))>0) or (Pos('09-polynomials',ParamStr(1))>0)) then TCheckBox(C).Checked:=False;
 if (C is TCheckBox) and (TCheckBox(C).Caption='Hide document settings') then TCheckBox(C).Checked:=True;
 if (C is TButton) and (TButton(C).Caption='Fit Width') then TButton(C).Click;
 end;
 Inc(Stage);Exit end;
 if Stage=1 then begin
 if (Pos('06-arrays',ParamStr(1))>0) or (Pos('09-polynomials',ParamStr(1))>0) then TButton(Main.FindComponent('PreviewZoomOut')).Click;
 Inc(Stage);Exit end;
 if not Ready(Main) then Exit;
 if Stage<3 then begin Inc(Stage);Exit end;
 Timer.Enabled:=False; Main.Repaint; B:=Main.GetFormImage; P:=TPortableNetworkGraphic.Create;
 try P.Assign(B);P.SaveToFile(ParamStr(2));finally P.Free;B.Free end;
 WriteLn('Captured ',ParamStr(2));Application.Terminate;
 except on E:Exception do begin Failed:=True;Timer.Enabled:=False;WriteLn(StdErr,E.Message);Application.Terminate end end;
end;
begin
 Application.Initialize;R:=TCapture.Create;Application.CreateForm(TCalcForm,R.Main);
 R.Main.Width:=1820;R.Main.Height:=1050;R.Main.Show;
 R.Timer:=TTimer.Create(nil);R.Timer.Interval:=500;R.Timer.OnTimer:=@R.Tick;R.Started:=GetTickCount64;
 Application.Run;R.Timer.Free;R.Main.Free;R.Free;if Failed then Halt(1);
end.
