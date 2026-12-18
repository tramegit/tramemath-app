program TestTheme;
{$mode objfpc}{$H+}
uses cthreads,Interfaces,Forms,Classes,SysUtils,ExtCtrls,Graphics,StdCtrls,MainForm,ApplicationState;
type TRun=class
 F:TCalcForm; Timer:TTimer; Stage:Integer;
 procedure Tick(Sender:TObject);
end;
var R:TRun;
procedure TRun.Tick(Sender:TObject);
var Page:TPreviewPage; XY:TPoint; Pixel:TColor; B:TBitmap; P:TPortableNetworkGraphic; C:TCheckBox; N:string; I:Integer; Ready,CanClose:Boolean;
begin
 Timer.Enabled:=False;
 Ready:=False;
 for I:=0 to F.ComponentCount-1 do if F.Components[I] is TPreviewPage then
  if TPreviewPage(F.Components[I]).RasterDPI>0 then begin Ready:=True; Page:=TPreviewPage(F.Components[I]); Break end;
 if not Ready then begin Timer.Enabled:=True; Exit end;
 C:=TCheckBox(F.FindComponent('DarkMode'));
 if Stage=2 then N:='page' else if C.Checked then N:='dark' else N:='light';
 F.Repaint; B:=F.GetFormImage; P:=TPortableNetworkGraphic.Create;
 XY:=F.ScreenToClient(Page.ClientToScreen(Point(10,10)));
 Pixel:=ColorToRGB(B.Canvas.Pixels[XY.X,XY.Y]);
 if ((Stage<2) and (Pixel<>clWhite)) or ((Stage=2) and (Pixel<>clBlack)) then begin
  Writeln('Unexpected page color ',Pixel,' at stage ',Stage); Halt(1)
 end;
 try P.Assign(B); P.SaveToFile(ParamStr(2)+'/'+N+'.png') finally P.Free; B.Free end;
 Writeln(N); Flush(Output);
 if Stage=0 then begin C.Checked:=not C.Checked; Inc(Stage); Timer.Enabled:=True end
 else if Stage=1 then begin TCheckBox(F.FindComponent('DarkPage')).Checked:=True; Inc(Stage); Timer.Enabled:=True end
 else begin CanClose:=True; F.OnCloseQuery(F,CanClose); if not LoadApplicationState.DarkPage or (LoadApplicationState.DarkEditor<>C.Checked) then Halt(1); Application.Terminate end
end;
begin
 Application.Initialize; R:=TRun.Create; Application.CreateForm(TCalcForm,R.F);
 R.F.SetBounds(0,0,1560,940); R.F.Show;
 R.Timer:=TTimer.Create(R.F); R.Timer.Interval:=450; R.Timer.OnTimer:=@R.Tick;
 Application.Run; R.Free;
end.
