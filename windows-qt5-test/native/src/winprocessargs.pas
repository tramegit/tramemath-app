unit WinProcessArgs;
{$mode objfpc}{$H+}
interface
function WindowsArgument(const S:string):string;
function TypstPath(const S:string):string;
implementation
uses SysUtils;
function WindowsArgument(const S:string):string;
var I,N:Integer;
begin
 // The FPC Windows TProcess quotes spaces but does not escape final backslashes.
 // Use the Windows CRT quoting convention (including the empty argument).
 Result:='"'; N:=0;
 for I:=1 to Length(S) do begin
  if S[I]='\' then Inc(N)
  else begin
   if S[I]='"' then Result+=StringOfChar('\',2*N+1)+'"'
   else Result+=StringOfChar('\',N)+S[I];
   N:=0;
  end;
 end;
 Result+=StringOfChar('\',2*N)+'"';
end;
function TypstPath(const S:string):string;
begin Result:=StringReplace(S,'\','/',[rfReplaceAll]) end;
end.
