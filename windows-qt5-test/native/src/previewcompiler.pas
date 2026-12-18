unit PreviewCompiler;
{$mode objfpc}{$H+}
interface
uses Classes,SysUtils,Process;
type
 TPreviewCompiler=class
 public
  procedure Compile(const TypstPath,Source,DocumentFile,OutputDir:string; Cancel:TThread);
 end;
implementation
uses FileUtil,WinProcessArgs;
type TThreadAccess=class(TThread);
procedure TPreviewCompiler.Compile(const TypstPath,Source,DocumentFile,OutputDir:string; Cancel:TThread);
var P:TProcess; L:TStringList; Root,Work,RelativeWork,Log,Part,OutFile:string;
 G:TGUID; Started:QWord; Buf:array[0..4095] of Byte; N:Integer;
 procedure ReadLog;
 begin
  while P.Output.NumBytesAvailable>0 do begin
   N:=P.Output.Read(Buf,SizeOf(Buf)); if N<=0 then Break;
   SetString(Part,PChar(@Buf[0]),N); Log+=Part;
  end;
 end;
 procedure AddArg(const S:string);
 begin {$IFDEF WINDOWS}P.Parameters.Add(WindowsArgument(S)){$ELSE}P.Parameters.Add(S){$ENDIF} end;
begin
 Root:=IncludeTrailingPathDelimiter(ExtractFilePath(ExpandFileName(DocumentFile)));
 CreateGUID(G); RelativeWork:='.calc-build/preview-'+GUIDToString(G)+'/';
 Work:=Root+RelativeWork; OutFile:=IncludeTrailingPathDelimiter(OutputDir)+'document.pdf';
 if not ForceDirectories(Work) then raise Exception.Create('Could not create preview folder: '+Work);
 P:=TProcess.Create(nil); L:=TStringList.Create;
 try
  L.Text:=Source; L.SaveToFile(Work+'document.typ');
  // Use relative arguments and "." as root to avoid FPC 3.2.2 quoting bugs
  // on Windows folder names with spaces and trailing path separators.
  // One-shot mode avoids cross-platform file watcher issues and stale results.
  P.Executable:=TypstPath; P.CurrentDirectory:=Root;
  AddArg('compile'); AddArg('--diagnostic-format'); AddArg('short');
  AddArg('--root'); AddArg('.'); AddArg(RelativeWork+'document.typ'); AddArg(RelativeWork+'document.pdf');
  P.Options:=[poUsePipes,poStderrToOutPut,poNoConsole];
  P.Execute; Started:=GetTickCount64; Log:='';
  repeat
   ReadLog;
   if not P.Running then Break;
   if ((Cancel<>nil) and TThreadAccess(Cancel).Terminated) or (GetTickCount64-Started>30000) then begin
    P.Terminate(1); P.WaitOnExit; raise Exception.Create('Preview compilation cancelled or 30-second limit exceeded.');
   end;
   Sleep(10);
  until False;
  ReadLog;
  if (P.ExitStatus<>0) or not FileExists(Work+'document.pdf') then
   raise Exception.Create('Typst compile failed (exit '+IntToStr(P.ExitStatus)+'): '+Log);
  if not ForceDirectories(OutputDir) then raise Exception.Create('Could not create preview output folder: '+OutputDir);
  if not CopyFile(Work+'document.pdf',OutFile) then raise Exception.Create('Could not store the completed preview PDF.');
 finally
  if P.Running then begin P.Terminate(1); P.WaitOnExit end;
  P.Free; L.Free; DeleteDirectory(Work,False)
 end;
end;
end.
