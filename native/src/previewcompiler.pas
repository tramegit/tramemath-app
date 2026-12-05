unit PreviewCompiler;
{$mode objfpc}{$H+}
interface
uses Classes,SysUtils,Process;
type
 TPreviewCompiler=class
 private
  Watch:TProcess; Root,Work:string; Serial:Integer;
  procedure Stop;
  function ReadLog:string;
 public
  destructor Destroy; override;
  procedure Compile(const TypstPath,Source,DocumentFile,OutputDir:string; Cancel:TThread);
 end;
implementation
uses FileUtil;
type TThreadAccess=class(TThread);
procedure TPreviewCompiler.Stop;
begin
 if Watch<>nil then begin if Watch.Running then begin Watch.Terminate(0); Watch.WaitOnExit end; FreeAndNil(Watch) end;
 if Work<>'' then DeleteDirectory(Work,False); Work:=''; Root:='';
end;
destructor TPreviewCompiler.Destroy;
begin Stop; inherited end;
function TPreviewCompiler.ReadLog:string;
var B:array[0..4095]of Byte; N:Integer; Chunk:string;
begin
 Result:='';
 while Watch.Output.NumBytesAvailable>0 do begin N:=Watch.Output.Read(B,SizeOf(B)); if N<=0 then Break; SetString(Chunk,PChar(@B[0]),N); Result+=Chunk end;
end;
procedure TPreviewCompiler.Compile(const TypstPath,Source,DocumentFile,OutputDir:string; Cancel:TThread);
var L:TStringList; Folder,LogText:string; Started:QWord;
begin
 Folder:=IncludeTrailingPathDelimiter(ExtractFilePath(ExpandFileName(DocumentFile)));
 if (Root<>Folder) or ((Watch<>nil) and not Watch.Running) then Stop;
 if Work='' then begin
 Root:=Folder; Work:=Root+'.calc-build'+PathDelim+'preview-'+IntToStr(GetProcessID)+PathDelim;
 ForceDirectories(Work);
 end;
 Inc(Serial); L:=TStringList.Create;
 try
 L.Text:=Source+LineEnding+'#metadata("preview-'+IntToStr(Serial)+'")';
 if Watch<>nil then ReadLog;
 L.SaveToFile(Work+'next.typ');
 if not RenameFile(Work+'next.typ',Work+'document.typ') then raise Exception.Create('Could not update the preview source.');
 finally L.Free end;
 if Watch=nil then begin
 Watch:=TProcess.Create(nil); Watch.Executable:=TypstPath; Watch.CurrentDirectory:=Root;
 Watch.Parameters.Add('watch'); Watch.Parameters.Add('--diagnostic-format'); Watch.Parameters.Add('short');
 Watch.Parameters.Add('--root'); Watch.Parameters.Add(Root); Watch.Parameters.Add(Work+'document.typ'); Watch.Parameters.Add(Work+'document.pdf');
 Watch.Options:=[poUsePipes,poStderrToOutPut]; Watch.Execute;
 end;
 Started:=GetTickCount64; LogText:='';
 repeat
 LogText+=ReadLog;
 if (Pos('compiled successfully',LogText)>0) or (Pos('compiled with warnings',LogText)>0) then Break;
 if (Pos('compiled with errors',LogText)>0) or not Watch.Running then raise Exception.Create(LogText);
 if TThreadAccess(Cancel).Terminated or (GetTickCount64-Started>30000) then begin Stop; raise Exception.Create('Preview compilation cancelled or 30-second limit exceeded.') end;
 Sleep(10);
 until False;
 ForceDirectories(OutputDir);
 if not CopyFile(Work+'document.pdf',IncludeTrailingPathDelimiter(OutputDir)+'document.pdf') then raise Exception.Create('Could not store the completed preview PDF.');
end;
end.
