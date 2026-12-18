unit QtTheme;
{$mode objfpc}{$H+}
interface
procedure ApplyPalette(Dark:Boolean);
function ThemeLinkColor:LongInt;
implementation
uses Qt5;
var DarkActive:Boolean=False;
function ThemeLinkColor:LongInt;
begin if DarkActive then Result:=$FFC885 else Result:=$A56D24 end;
procedure ApplyPalette(Dark:Boolean);
var P:QPaletteH; C:TQColor; Style:WideString;
 procedure SetRole(Role:QPaletteColorRole; RGB:Cardinal);
 begin
  QColor_fromRgb(@C,(RGB shr 16) and 255,(RGB shr 8) and 255,RGB and 255);
  QPalette_setColor(P,Role,@C);
 end;
 procedure Colors(Window,Button,Base,Text,Muted,Accent:Cardinal);
 begin
  SetRole(QPaletteWindow,Window); SetRole(QPaletteWindowText,Text);
  SetRole(QPaletteButton,Button); SetRole(QPaletteButtonText,Text);
  SetRole(QPaletteBase,Base); SetRole(QPaletteAlternateBase,Window);
  SetRole(QPaletteText,Text); SetRole(QPaletteHighlight,Accent);
  SetRole(QPaletteHighlightedText,$FFFFFF); SetRole(QPaletteLink,Accent);
  SetRole(QPaletteToolTipBase,Base); SetRole(QPaletteToolTipText,Text);
  QColor_fromRgb(@C,Muted shr 16,(Muted shr 8) and 255,Muted and 255);
  QPalette_setColor(P,QPaletteDisabled,QPaletteText,@C);
  QPalette_setColor(P,QPaletteDisabled,QPaletteWindowText,@C);
  QPalette_setColor(P,QPaletteDisabled,QPaletteButtonText,@C);
 end;
begin
 DarkActive:=Dark; Style:='Fusion'; QApplication_setStyle(@Style);
 P:=QPalette_Create();
 try
  if Dark then begin
   Colors($252B33,$303843,$191E25,$E6EDF4,$8C99A7,$286799);
   SetRole(QPaletteLink,$85C8FF); SetRole(QPaletteLinkVisited,$C5A8ED); SetRole(QPaletteLight,$485562);
   SetRole(QPaletteMid,$414D59); SetRole(QPaletteDark,$161B20);
   SetRole(QPaletteShadow,$101419);
  end else Colors($F3F5F7,$F3F5F7,$FFFFFF,$192B3D,$687682,$246DA5);
  QApplication_setPalette(P);
 finally QPalette_Destroy(P) end;
end;
end.
