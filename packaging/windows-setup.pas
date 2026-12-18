program WindowsSetup;
{$mode objfpc}{$H+}
{$R ../native/assets/tramemath.res}
uses Windows, Classes, SysUtils, Process;
const Magic:array[0..7] of Char=('T','M','S','E','T','U','P','1');
var Src,Dst:TFileStream; N,ScriptSize:Int64; Sig:array[0..7] of Char;
 Tmp,ZipPath,ScriptPath,PS:string; Job:TProcess; Id:TGUID;
procedure Notify(const S:UnicodeString; Flags:LongWord);
begin MessageBoxW(0,PWideChar(S),PWideChar(WideString('TRAME Math 0.9.1 Setup')),Flags) end;
begin
 if MessageBoxW(0,PWideChar(WideString('Install TRAME Math for the current Windows user? The setup does not require administrator rights. Close any running TRAME Math windows first.')),PWideChar(WideString('TRAME Math 0.9.1 Setup')),MB_OKCANCEL or MB_ICONQUESTION)<>IDOK then Halt(0);
 Tmp:=''; ZipPath:=''; ScriptPath:='';
 try
  CreateGUID(Id);
  Tmp:=IncludeTrailingPathDelimiter(GetTempDir(False))+'TRAME-Math-Setup-'+Copy(GUIDToString(Id),2,36);
  if not ForceDirectories(Tmp) then raise Exception.Create('Unable to create temporary directory');
  ZipPath:=IncludeTrailingPathDelimiter(Tmp)+'payload.zip'; ScriptPath:=IncludeTrailingPathDelimiter(Tmp)+'install.ps1';
  Src:=TFileStream.Create(ParamStr(0),fmOpenRead or fmShareDenyWrite);
  try
   if Src.Size<24 then raise Exception.Create('Invalid setup payload');
   Src.Position:=Src.Size-24; Src.ReadBuffer(N,8); Src.ReadBuffer(ScriptSize,8); Src.ReadBuffer(Sig,8);
   if (CompareByte(Sig,Magic,8)<>0) or (N<=0) or (ScriptSize<=0) or (N+ScriptSize>Src.Size-24) then raise Exception.Create('Invalid setup payload');
   Src.Position:=Src.Size-24-N-ScriptSize;
   Dst:=TFileStream.Create(ZipPath,fmCreate); try Dst.CopyFrom(Src,N) finally Dst.Free end;
   Dst:=TFileStream.Create(ScriptPath,fmCreate); try Dst.CopyFrom(Src,ScriptSize) finally Dst.Free end;
  finally Src.Free end;
  PS:=IncludeTrailingPathDelimiter(GetEnvironmentVariable('SystemRoot'))+'System32\WindowsPowerShell\v1.0\powershell.exe';
  Job:=TProcess.Create(nil);
  try
   Job.Executable:=PS; Job.Parameters.Add('-NoProfile'); Job.Parameters.Add('-ExecutionPolicy'); Job.Parameters.Add('Bypass');
   Job.Parameters.Add('-File'); Job.Parameters.Add(ScriptPath); Job.Parameters.Add('-Payload'); Job.Parameters.Add(ZipPath);
   Job.Options:=[poWaitOnExit,poNewConsole]; Job.Execute;
   if Job.ExitStatus<>0 then raise Exception.Create('Installation failed. See the setup console or the setup log in TEMP.');
  finally Job.Free end;
  Notify('TRAME Math has been installed. Open it from the Start menu.',MB_OK or MB_ICONINFORMATION);
 except on E:Exception do begin Notify(UTF8Decode(E.Message),MB_OK or MB_ICONERROR); ExitCode:=1 end end;
 if ZipPath<>'' then SysUtils.DeleteFile(ZipPath);
 if ScriptPath<>'' then SysUtils.DeleteFile(ScriptPath);
 if Tmp<>'' then RemoveDir(Tmp);
end.
