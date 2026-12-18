program TestWinPaths;
{$mode objfpc}{$H+}
uses SysUtils,WinProcessArgs;
procedure Check(const Actual,Expected:string);
begin if Actual<>Expected then raise Exception.Create('Expected '+Expected+' got '+Actual); WriteLn('PASS ',Actual) end;
begin
 Check(WindowsArgument('C:\TRAME Math\examples\'),'"C:\TRAME Math\examples\\"');
 Check(WindowsArgument('C:\Users\Paulo\a.calc'),'"C:\Users\Paulo\a.calc"');
 Check(WindowsArgument(''), '""');
 Check(WindowsArgument('with "quote"'),'"with \"quote\""');
 Check(TypstPath('images\subfolder\fig.png'),'images/subfolder/fig.png');
end.
