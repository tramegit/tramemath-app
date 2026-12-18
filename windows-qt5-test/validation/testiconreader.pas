program IconCheck;
{$mode objfpc}{$H+}
uses Interfaces, SysUtils, Graphics;
var I:TIcon;
begin
 I:=TIcon.Create;
 try
  I.LoadFromFile(ParamStr(1));
  WriteLn('OK: Lazarus loaded ', I.Count, ' images.');
 finally I.Free end
end.
