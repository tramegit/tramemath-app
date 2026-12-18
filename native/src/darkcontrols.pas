unit DarkControls;
{$mode objfpc}{$H+}
interface
uses Classes, Controls, Graphics, LCLType;
type
 TDarkCommand=class(TCustomControl)
 private
  IconKind:Integer; Glyph:TBitmap; Hovered,Pressed:Boolean;
 protected
  procedure Paint; override;
  procedure MouseEnter; override;
  procedure MouseLeave; override;
  procedure MouseDown(Button:TMouseButton; Shift:TShiftState; X,Y:Integer); override;
  procedure MouseUp(Button:TMouseButton; Shift:TShiftState; X,Y:Integer); override;
  procedure KeyDown(var Key:Word; Shift:TShiftState); override;
 public
  CaptionBelow:Boolean;
  constructor Create(AOwner:TComponent); override;
  destructor Destroy; override;
  procedure RefreshIcon;
  procedure SetIcon(Kind:Integer);
  procedure Click; override;
 end;
implementation
uses UIIcons;
constructor TDarkCommand.Create(AOwner:TComponent);
begin inherited; Glyph:=TBitmap.Create; Glyph.SetSize(24,24); TabStop:=True; Cursor:=crHandPoint end;
destructor TDarkCommand.Destroy;
begin Glyph.Free; inherited end;
procedure TDarkCommand.Click;
begin if Enabled then inherited Click end;
procedure TDarkCommand.SetIcon(Kind:Integer);
begin IconKind:=Kind; RefreshIcon end;
procedure TDarkCommand.RefreshIcon;
begin DrawAppIcon(Glyph,IconKind); Invalidate end;
procedure TDarkCommand.MouseEnter;
begin inherited; Hovered:=True; Invalidate end;
procedure TDarkCommand.MouseLeave;
begin inherited; Hovered:=False; Pressed:=False; Invalidate end;
procedure TDarkCommand.MouseDown(Button:TMouseButton; Shift:TShiftState; X,Y:Integer);
begin inherited; if Button=mbLeft then begin Pressed:=True; Invalidate end end;
procedure TDarkCommand.MouseUp(Button:TMouseButton; Shift:TShiftState; X,Y:Integer);
begin inherited; Pressed:=False; Invalidate end;
procedure TDarkCommand.Paint;
var Ink:TColor;
begin
 Canvas.Brush.Color:=clBtnFace;
 if Enabled and Hovered then if DarkIcons then Canvas.Brush.Color:=$594637 else Canvas.Brush.Color:=$F7F1E8;
 if Enabled and Pressed then if DarkIcons then Canvas.Brush.Color:=$805A31 else Canvas.Brush.Color:=$EEE3D5;
 Canvas.Pen.Color:=Canvas.Brush.Color; Canvas.FillRect(ClientRect);
 if Hovered or Focused then begin Canvas.Pen.Color:=$C0AA91; Canvas.RoundRect(1,1,Width-1,Height-1,5,5) end;
 if CaptionBelow then Canvas.Draw((Width-24) div 2,4,Glyph) else Canvas.Draw(7,(Height-24) div 2,Glyph); Canvas.Font.Assign(Font); Ink:=clBtnText; if not Enabled then Ink:=clGrayText;
 Canvas.Font.Color:=Ink; Canvas.Brush.Style:=bsClear; if CaptionBelow then Canvas.TextOut((Width-Canvas.TextWidth(Caption)) div 2,30,Caption) else Canvas.TextOut(36,(Height-Canvas.TextHeight(Caption)) div 2,Caption); Canvas.Brush.Style:=bsSolid;
 if Focused then Canvas.DrawFocusRect(Rect(3,3,Width-3,Height-3));
end;
procedure TDarkCommand.KeyDown(var Key:Word; Shift:TShiftState);
begin inherited; if Key in [VK_RETURN,VK_SPACE] then begin Click; Key:=0 end end;
end.
