unit UIIcons;
{$mode objfpc}{$H+}
interface
uses Graphics;
var DarkIcons:Boolean=False;
procedure DrawAppIcon(Bitmap:TBitmap; Kind:Integer; Size:Integer=24);
implementation
uses Types, IntfGraphics, FPImage, GraphType,Math;
procedure DrawAppIcon(Bitmap:TBitmap; Kind:Integer; Size:Integer);
const Scale=4;
var Source:TBitmap; Target,Raster:TLazIntfImage; C:TCanvas; X,Y,DX,DY,Count,R,G,B:Integer; Pixel,Sample:TFPColor;
 function Ink(Light,Dark:TColor):TColor;
 begin if DarkIcons then Result:=Dark else Result:=Light end;
 procedure Line(X1,Y1,X2,Y2:Integer);
 begin C.MoveTo(X1*Scale,Y1*Scale); C.LineTo(X2*Scale,Y2*Scale) end;
 procedure Box(X1,Y1,X2,Y2:Integer);
 begin C.Rectangle(X1*Scale,Y1*Scale,X2*Scale,Y2*Scale) end;
 procedure Page;
 begin Box(5,3,19,21); Line(14,3,14,8); Line(14,8,19,8) end;
 procedure Folder;
 begin C.Brush.Color:=Ink($D7EFFB,$564027); C.Brush.Style:=bsSolid; Box(3,7,21,20); Box(4,4,11,8); C.Brush.Style:=bsClear end;
 procedure Plus(CX,CY:Integer);
 begin Line(CX-4,CY,CX+4,CY); Line(CX,CY-4,CX,CY+4) end;
 procedure Gear;
 var Points:array[0..31]of TPoint; J:Integer; A,Radius:Double;
 begin
 for J:=0 to High(Points) do begin A:=-Pi/2+J*Pi/16; if J mod 4 in [0,1] then Radius:=10 else Radius:=7.8;
 Points[J]:=Point(Round((12+Cos(A)*Radius)*Scale),Round((12+Sin(A)*Radius)*Scale)); end;
 C.Polygon(Points); C.Ellipse(9*Scale,9*Scale,15*Scale,15*Scale);
 end;
 procedure ArrowDown;
 begin Line(12,3,12,16); Line(7,11,12,16); Line(12,16,17,11) end;
begin
 Source:=TBitmap.Create; Target:=TLazIntfImage.Create(0,0,[riqfRGB,riqfAlpha]);
 try
 Source.SetSize(24*Scale,24*Scale); C:=Source.Canvas; C.Brush.Color:=clFuchsia; C.FillRect(0,0,Source.Width,Source.Height);
 C.Pen.Color:=Ink($8C5B14,$FFCC85); if DarkIcons then C.Pen.Width:=7 else C.Pen.Width:=6; C.Brush.Style:=bsClear;
 if DarkIcons then begin C.Brush.Style:=bsSolid; C.Brush.Color:=$664328 end;
 case Kind of
 0:begin Folder; Line(6,14,17,14); Line(14,11,17,14); Line(17,14,14,17) end;
 1:begin Page; C.Pen.Color:=Ink($5B8223,$9AE27C); Plus(12,14) end;
 2:begin Box(4,3,20,21); Box(8,3,16,9); Box(8,14,16,21); Line(14,5,14,8) end;
 3:begin C.Brush.Style:=bsSolid; C.Brush.Color:=Ink($8C5B14,$FFCC85); C.Polygon([Point(8*Scale,4*Scale),Point(20*Scale,12*Scale),Point(8*Scale,20*Scale)]); C.Brush.Style:=bsClear end;
 4:begin ArrowDown; Line(4,17,4,21); Line(4,21,20,21); Line(20,21,20,17) end;
 5:begin C.Pen.Color:=Ink($3939C3,$8989FF); Line(6,6,18,18); Line(18,6,6,18) end;
 6:begin Page; Line(8,11,16,11); Line(8,15,16,15); Line(8,18,13,18) end;
 7,18:begin
 if Kind=18 then begin Box(6,3,21,20); Box(10,2,17,5) end;
 Box(3,7,18,22); Line(4,19,8,14); Line(8,14,12,18); Line(12,18,17,12); C.Ellipse(6*Scale,9*Scale,9*Scale,12*Scale);
 end;
 8:begin Line(4,3,4,21); Line(4,21,22,21); Line(6,17,10,11); Line(10,11,15,14); Line(15,14,21,5) end;
 9:begin C.Ellipse(3*Scale,3*Scale,21*Scale,21*Scale); C.Font.Name:='DejaVu Sans'; C.Font.Height:=-16*Scale; C.Font.Style:=[fsBold]; C.Font.Color:=Ink($8C5B14,$FFCC85); C.TextOut((24*Scale-C.TextWidth('?')) div 2,3*Scale,'?') end;
 10:begin C.Polygon([Point(4*Scale,15*Scale),Point(15*Scale,4*Scale),Point(20*Scale,9*Scale),Point(9*Scale,20*Scale),Point(3*Scale,21*Scale)]); Line(13,6,18,11) end;
 11:begin Box(11,3,20,21); Line(2,12,15,12); Line(10,7,15,12); Line(15,12,10,17) end;
 12:begin C.Pen.Color:=Ink($3939C3,$8989FF); Line(4,6,20,6); Box(6,6,18,21); Box(9,3,15,6); Line(10,10,10,18); Line(14,10,14,18) end;
 13:begin Folder; C.Pen.Color:=Ink($5B8223,$9AE27C); Plus(12,14) end;
 14:begin Box(3,15,21,21); Line(12,2,12,15); Line(7,10,12,15); Line(12,15,17,10) end;
 15:begin Line(12,21,12,4); Line(5,11,12,4); Line(12,4,19,11) end;
 16:begin C.Polyline([Point(19*Scale,9*Scale),Point(17*Scale,5*Scale),Point(12*Scale,3*Scale),Point(7*Scale,5*Scale),Point(4*Scale,10*Scale),Point(5*Scale,16*Scale),Point(10*Scale,20*Scale),Point(16*Scale,19*Scale),Point(20*Scale,15*Scale)]); Line(19,3,19,9); Line(19,9,13,9) end;
 17:begin Box(5,5,19,19); Line(2,8,2,2); Line(2,2,8,2); Line(16,22,22,22); Line(22,22,22,16) end;
 19:begin Box(3,4,21,20); Line(3,9,21,9); Line(3,14,21,14); Line(9,4,9,20); Line(15,4,15,20) end;
 23:begin
  C.Pen.Color:=$65D9FF; C.Brush.Style:=bsSolid; C.Brush.Color:=C.Pen.Color;
  C.Ellipse(7*Scale,7*Scale,17*Scale,17*Scale);
  for DX:=0 to 7 do begin
   Line(12+Round(7*Cos(DX*Pi/4)),12+Round(7*Sin(DX*Pi/4)),12+Round(10*Cos(DX*Pi/4)),12+Round(10*Sin(DX*Pi/4)));
  end end;
 24:begin C.Brush.Style:=bsSolid; C.Brush.Color:=C.Pen.Color;
  C.Polygon([Point(13*Scale,2*Scale),Point(8*Scale,4*Scale),Point(4*Scale,9*Scale),Point(4*Scale,15*Scale),Point(8*Scale,20*Scale),Point(14*Scale,21*Scale),Point(20*Scale,17*Scale),Point(21*Scale,14*Scale),Point(16*Scale,15*Scale),Point(11*Scale,12*Scale),Point(10*Scale,7*Scale)]) end;
 25:begin
  Line(3,9,3,3); Line(3,3,9,3); Line(15,3,21,3); Line(21,3,21,9);
  Line(3,15,3,21); Line(3,21,9,21); Line(15,21,21,21); Line(21,21,21,15)
 end;
 26:begin
  C.Brush.Style:=bsSolid; C.Brush.Color:=$27BBFA; C.Pen.Color:=Ink($007CB4,$70DBFF);
  C.Polygon([Point(12*Scale,2*Scale),Point(15*Scale,9*Scale),Point(22*Scale,9*Scale),
   Point(17*Scale,14*Scale),Point(19*Scale,21*Scale),Point(12*Scale,17*Scale),
   Point(5*Scale,21*Scale),Point(7*Scale,14*Scale),Point(2*Scale,9*Scale),Point(9*Scale,9*Scale)])
 end;
 21:Gear;
 22:begin C.Ellipse(3*Scale,3*Scale,21*Scale,21*Scale); C.Font.Name:='DejaVu Sans'; C.Font.Height:=-16*Scale; C.Font.Style:=[fsBold]; C.Font.Color:=Ink($8C5B14,$FFCC85); C.TextOut((24*Scale-C.TextWidth('i')) div 2,3*Scale,'i') end;
 20:begin Box(3,4,18,21); Box(6,5,13,10); Box(6,14,15,21); Line(13,11,22,2); Line(16,2,22,2); Line(22,2,22,8) end;
 end;
 Raster:=Source.CreateIntfImage;
 try
 Target.SetSize(Size,Size);
 for Y:=0 to Size-1 do for X:=0 to Size-1 do begin
 Count:=0; R:=0; G:=0; B:=0;
 for DY:=0 to Scale-1 do for DX:=0 to Scale-1 do begin
 Sample:=Raster.Colors[(X*Scale+DX)*24 div Size,(Y*Scale+DY)*24 div Size];
 if (Sample.Red=65535) and (Sample.Green=0) and (Sample.Blue=65535) then Continue;
 Inc(Count); Inc(R,Sample.Red div 257); Inc(G,Sample.Green div 257); Inc(B,Sample.Blue div 257);
 end;
 Pixel:=colTransparent;
 if Count>0 then begin Pixel.Red:=R*257 div Count; Pixel.Green:=G*257 div Count; Pixel.Blue:=B*257 div Count; Pixel.Alpha:=65535*Count div (Scale*Scale) end;
 Target.Colors[X,Y]:=Pixel;
 end;
 Bitmap.LoadFromIntfImage(Target);
 finally Raster.Free end;
 finally Target.Free; Source.Free end;
end;
end.
