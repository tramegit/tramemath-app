@echo off
setlocal
cd /d "%~dp0"
echo TRAME Math 0.9.0 - Windows x64 Qt5
echo WARNING: the clipboard will be replaced. Save its contents first.
pause
set "OPENBLAS_NUM_THREADS=1"
set "OUT=%TEMP%\TRAME Math test %RANDOM%-%RANDOM%"
mkdir "%OUT%" || goto fail
set "TRAMEMATH_STATE_FILE=%OUT%\state.ini"
set "LOG=%OUT%\results.txt"
echo TRAME Math Windows Qt5 validation > "%LOG%"
echo [1/7] Qt5 clipboard and PNG formats
testclipboardqt5.exe >> "%LOG%" 2>&1 || goto fail
echo [2/7] Clipboard GUI and preview
testclipboardgui.exe "%OUT%\clipboard workspace" >> "%LOG%" 2>&1 || goto fail
echo [3/7] Typst and Pandoc versions
typst.exe --version >> "%LOG%" 2>&1 || goto fail
pandoc.exe --version >> "%LOG%" 2>&1 || goto fail
echo [4/7] Windows paths and PDF preview
testwinpaths.exe >> "%LOG%" 2>&1 || goto fail
testwinpreviewpaths.exe "%OUT%\path test" "%~dp0typst.exe" >> "%LOG%" 2>&1 || goto fail
echo [5/7] Numerical comparison with GNU Octave
testengineering.exe < tests\engineering-reference-octave.txt >> "%LOG%" 2>&1 || goto fail
echo [6/7] Engineering worksheet, PDF and PNG
calccli.exe examples\34-engineering-verification.calc "%OUT%\engineering.typ" >> "%LOG%" 2>&1 || goto fail
typst.exe compile "%OUT%\engineering.typ" "%OUT%\engineering.pdf" >> "%LOG%" 2>&1 || goto fail
testpdfwin.exe "%OUT%\engineering.pdf" "%OUT%\engineering.png" >> "%LOG%" 2>&1 || goto fail
echo [7/7] Export DOCX, ODT and Octave
calccli.exe examples\34-engineering-verification.calc "%OUT%\engineering.docx" >> "%LOG%" 2>&1 || goto fail
calccli.exe examples\34-engineering-verification.calc "%OUT%\engineering.odt" >> "%LOG%" 2>&1 || goto fail
calccli.exe examples\34-engineering-verification.calc "%OUT%\engineering.m" >> "%LOG%" 2>&1 || goto fail
calccli.exe --import-octave "%OUT%\engineering.m" "%OUT%\roundtrip.calc" >> "%LOG%" 2>&1 || goto fail
for %%F in (engineering.docx engineering.odt engineering.m roundtrip.calc engineering.pdf engineering.png) do if not exist "%OUT%\%%F" goto fail
echo PASS: all automated tests >> "%LOG%"
type "%LOG%"
echo Output and log: "%OUT%"
pause
exit /b 0
:fail
if defined LOG if exist "%LOG%" type "%LOG%"
echo ERROR: a test failed. Log: "%LOG%"
pause
exit /b 1
