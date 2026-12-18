program CalcCLI;
{$mode objfpc}{$H+}
uses Classes, SysUtils, CalcDoc, WorkspaceFiles,OfficeExport;
var S:TStringList; ImportedPath:string;
begin
 if (ParamCount=3) and ((ParamStr(1)='--import-smath') or (ParamStr(1)='--import-octave')) then begin
 try
 if ParamStr(1)='--import-octave' then begin if LowerCase(ExtractFileExt(ParamStr(2)))<>'.m' then raise Exception.Create('Choose an Octave .m file.') end
 else if LowerCase(ExtractFileExt(ParamStr(2)))<>'.sm' then raise Exception.Create('Choose a SMath .sm source file.');
 ImportedPath:=ImportWorkspaceFile(ExpandFileName(ParamStr(2)),ExtractFilePath(ExpandFileName(ParamStr(3))),ExtractFileName(ParamStr(3))); WriteLn('Imported: ',ImportedPath);
 except on E:Exception do begin WriteLn(StdErr,E.Message); Halt(1) end end;
 Halt(0);
 end;
 if not (ParamCount in [2,3]) or ((ParamCount=3) and (ParamStr(3)<>'--substitute')) then begin WriteLn('Usage: calccli input.calc output.typ|output.docx|output.odt|output.m [--substitute]'); WriteLn('       calccli --import-octave input.m output.calc'); WriteLn('       calccli --import-smath input.sm output.calc'); Halt(2) end;
 S:=TStringList.Create;
 try
 try S.LoadFromFile(ParamStr(1));
 if LowerCase(ExtractFileExt(ParamStr(2)))='.m' then ExportOctave(S.Text,ExpandFileName(ParamStr(1)),ExpandFileName(ParamStr(2)))
 else if (LowerCase(ExtractFileExt(ParamStr(2)))='.docx') or (LowerCase(ExtractFileExt(ParamStr(2)))='.odt') then begin ExportOfficeDocument(S.Text,ExpandFileName(ParamStr(1)),ExpandFileName(ParamStr(2)),ExtractFilePath(ExpandFileName(ParamStr(0)))+'pandoc.exe',ParamCount=3); WriteLn('Exported: ',ParamStr(2)) end
 else begin S.Text:=BuildDocument(S.Text,ExpandFileName(ParamStr(1)),ParamCount=3); S.SaveToFile(ParamStr(2)) end;
 except on E:Exception do begin WriteLn(StdErr,E.Message); Halt(1) end end;
 finally S.Free end;
end.
