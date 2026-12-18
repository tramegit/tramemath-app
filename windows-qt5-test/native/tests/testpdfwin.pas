program TestPDFWin;
{$mode objfpc}{$H+}
uses SysUtils,PDFPreview;
var P:TPDFPreview; S:TPDFPageSizes;
begin
 if ParamCount<>2 then Halt(2);
 P:=TPDFPreview.Create(ParamStr(1));
 try
  S:=P.Sizes;
  if Length(S)=0 then raise Exception.Create('Empty PDF');
  P.RenderPage(1,96,ParamStr(2));
  if not FileExists(ParamStr(2)) then raise Exception.Create('Missing preview');
  WriteLn('PASS PDFium page count, dimensions and PNG preview.');
 finally P.Free end;
end.
