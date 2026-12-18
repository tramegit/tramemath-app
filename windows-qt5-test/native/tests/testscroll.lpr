program TestScroll;
{$mode objfpc}{$H+}
// Run with 32-plot-editor.calc and an isolated TRAMEMATH_STATE_FILE.
uses cthreads,Interfaces,Forms,Classes,SysUtils,ExtCtrls,MainForm;
type TRun=class
 F:TCalcForm;
 Timer:TTimer;
 Started:QWord;
 Stage:Integer;
 procedure Tick(Sender:TObject);
end;
var R:TRun;
procedure TRun.Tick(Sender:TObject);
const Pages:array[0..11] of Integer=(1,10,3,8,2,9,4,7,5,6,10,1);
var V:TScrollBox; A:TPreviewPage; I:Integer;
begin
 if GetTickCount64-Started>8000 then begin
  WriteLn(StdErr,'Timeout on page ',Pages[Stage]); Halt(1);
 end;
 V:=nil;
 for I:=0 to F.ComponentCount-1 do if F.Components[I] is TPreviewPage then begin
  V:=TScrollBox(TPreviewPage(F.Components[I]).Parent); Break;
 end;
 if (V=nil) or (V.ControlCount<>10) then Exit;
 A:=TPreviewPage(V.Controls[Pages[Stage]-1]);
 if (A.Top<V.VertScrollBar.Position) or (A.Top>=V.VertScrollBar.Position+V.ClientHeight) then Exit;
 if (A.RasterDPI=0) or (A.Picture.Graphic=nil) or A.Picture.Graphic.Empty then Exit;
 WriteLn('Page ',A.Tag,' ready in ',GetTickCount64-Started,' ms');
 if Stage=High(Pages) then begin Timer.Enabled:=False; Application.Terminate; Exit end;
 Inc(Stage); Started:=GetTickCount64;
 V.VertScrollBar.Position:=V.Controls[Pages[Stage]-1].Top-V.Controls[0].Top;
end;
begin
 if (ParamCount<>1) or (GetEnvironmentVariable('TRAMEMATH_STATE_FILE')='') then Halt(2);
 Application.Initialize; R:=TRun.Create; Application.CreateForm(TCalcForm,R.F);
 R.F.SetBounds(0,0,1560,940); R.F.Show;
 R.Started:=GetTickCount64;
 R.Timer:=TTimer.Create(R.F); R.Timer.Interval:=25; R.Timer.OnTimer:=@R.Tick;
 Application.Run; R.F.Free; R.Free;
end.
