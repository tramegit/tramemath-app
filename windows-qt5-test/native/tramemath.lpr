program TrameMath;
{$mode objfpc}{$H+}
uses Interfaces, Forms, SysUtils, Qt5, MainForm;
var Window:TCalcForm; Base:string; R:TSearchRec; W:WideString;
begin
 Application.Title:='TRAME Math'; Application.Initialize;
 // Register bundled DejaVu fonts without installing them in Windows.
 Base:=IncludeTrailingPathDelimiter(ExtractFilePath(ParamStr(0)))+'fonts'+PathDelim;
 if FindFirst(Base+'*.ttf',faAnyFile,R)=0 then try repeat
  W:=UTF8Decode(Base+R.Name); QFontDatabase_addApplicationFont(@W);
 until FindNext(R)<>0 finally FindClose(R) end;
 Application.CreateForm(TCalcForm,Window); Application.Run
end.
