unit WinFileCompat;
{$mode objfpc}{$H+}
interface
uses Windows,SysUtils;
const S_IFMT=$F000; S_IFREG=$8000; S_IFDIR=$4000; S_IFLNK=$A000;
 O_WRONLY=1; O_CREAT=2; O_EXCL=4;
type Stat=record st_dev,st_ino:QWord; st_size,st_mtime:Int64; st_mode:LongWord end;
function fpLStat(Path:PChar; out Info:Stat):Integer;
function fpOpen(Path:PChar; Flags,Mode:Integer):THandle;
function fpWrite(H:THandle; const Buf; Count:LongWord):LongInt;
function fpClose(H:THandle):Integer;
function fpChmod(Path:PChar; Mode:LongWord):Integer;
function fpLink(OldPath,NewPath:PChar):Integer;
function ReplaceFileAtomic(const OldPath,NewPath:string):Boolean;
implementation
const FILE_FLAG_OPEN_REPARSE_POINT=$00200000; MOVEFILE_WRITE_THROUGH=8;
function CreateHardLinkW(NewName,ExistingName:PWideChar; Security:Pointer):BOOL; stdcall; external 'kernel32.dll' name 'CreateHardLinkW';
function fpLStat(Path:PChar; out Info:Stat):Integer;
var H:THandle; D:BY_HANDLE_FILE_INFORMATION; W:UnicodeString;
begin
 Result:=-1; FillChar(Info,SizeOf(Info),0); W:=UTF8Decode(StrPas(Path));
 H:=CreateFileW(PWideChar(W),FILE_READ_ATTRIBUTES,FILE_SHARE_READ or FILE_SHARE_WRITE or FILE_SHARE_DELETE,nil,OPEN_EXISTING,FILE_FLAG_BACKUP_SEMANTICS or FILE_FLAG_OPEN_REPARSE_POINT,0);
 if H=INVALID_HANDLE_VALUE then Exit;
 try
  if not GetFileInformationByHandle(H,D) then Exit;
  Info.st_dev:=D.dwVolumeSerialNumber; Info.st_ino:=(QWord(D.nFileIndexHigh) shl 32) or D.nFileIndexLow;
  Info.st_size:=(QWord(D.nFileSizeHigh) shl 32) or D.nFileSizeLow;
  Info.st_mtime:=(QWord(D.ftLastWriteTime.dwHighDateTime) shl 32) or D.ftLastWriteTime.dwLowDateTime;
  if (D.dwFileAttributes and FILE_ATTRIBUTE_REPARSE_POINT)<>0 then Info.st_mode:=S_IFLNK
  else if (D.dwFileAttributes and FILE_ATTRIBUTE_DIRECTORY)<>0 then Info.st_mode:=S_IFDIR
  else Info.st_mode:=S_IFREG;
  Info.st_mode:=Info.st_mode or &444;
  if (D.dwFileAttributes and FILE_ATTRIBUTE_READONLY)=0 then Info.st_mode:=Info.st_mode or &222;
  Result:=0;
 finally CloseHandle(H) end;
end;
function fpOpen(Path:PChar; Flags,Mode:Integer):THandle;
begin Result:=CreateFileW(PWideChar(UTF8Decode(StrPas(Path))),GENERIC_WRITE,FILE_SHARE_READ,nil,CREATE_NEW,FILE_ATTRIBUTE_NORMAL,0) end;
function fpWrite(H:THandle; const Buf; Count:LongWord):LongInt;
var N:DWORD;
begin if WriteFile(H,Buf,Count,N,nil) then Result:=N else Result:=-1 end;
function fpClose(H:THandle):Integer;
begin if CloseHandle(H) then Result:=0 else Result:=-1 end;
function fpChmod(Path:PChar; Mode:LongWord):Integer;
var W:UnicodeString; A,B:DWORD;
begin
 W:=UTF8Decode(StrPas(Path)); A:=GetFileAttributesW(PWideChar(W)); Result:=-1;
 if A=DWORD(-1) then Exit;
 if (Mode and &222)=0 then B:=A or FILE_ATTRIBUTE_READONLY else B:=A and not FILE_ATTRIBUTE_READONLY;
 if (A=B) or SetFileAttributesW(PWideChar(W),B) then Result:=0;
end;
function fpLink(OldPath,NewPath:PChar):Integer;
var A,B:UnicodeString;
begin
 A:=UTF8Decode(StrPas(OldPath)); B:=UTF8Decode(StrPas(NewPath));
 if CreateHardLinkW(PWideChar(B),PWideChar(A),nil) or CopyFileW(PWideChar(A),PWideChar(B),True) then Result:=0 else Result:=-1;
end;
function ReplaceFileAtomic(const OldPath,NewPath:string):Boolean;
begin Result:=MoveFileExW(PWideChar(UTF8Decode(OldPath)),PWideChar(UTF8Decode(NewPath)),MOVEFILE_REPLACE_EXISTING or MOVEFILE_WRITE_THROUGH) end;
end.
