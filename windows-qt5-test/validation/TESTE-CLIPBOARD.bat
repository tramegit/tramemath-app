@echo off
setlocal
cd /d "%~dp0"
echo WARNING: both tests replace the clipboard. Save its contents first.
pause
set "OUT=%TEMP%\TRAME Math clipboard GUI %RANDOM%-%RANDOM%"
set "TRAMEMATH_STATE_FILE=%OUT%.ini"
testclipboardqt5.exe || goto fail
testclipboardgui.exe "%OUT%" || goto fail
echo PASS: clipboard and GUI.
pause
exit /b 0
:fail
echo ERROR: capture the message above.
pause
exit /b 1
