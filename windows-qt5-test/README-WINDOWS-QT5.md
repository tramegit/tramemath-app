# TRAME Math 0.9.1 — Windows x64 Qt5
Windows source tree (historical directory name). Windows native runtime validation is still required.
The GUI comes from the original Linux Qt5 source (LCL Qt5 and Fusion palette), not Win32.
Bundled DejaVu Sans/Mono fonts are registered in Qt only at runtime.
New icon is the corrected uncompressed DIB icon.
The Linux and Win32 test trees are preserved.

## Cross-build
Free Pascal 3.2.2 with Win64 RTL/FCL, Lazarus 4.8, widgetset qt5:
```
lazbuild --compiler="$FPC_WIN" --os=win64 --cpu=x86_64 --ws=qt5 native/tramemath.lpi
```
C++ binding Qt5Pas1.dll is built from native/qt5pas (1.2.16, LGPL with linking exception) using the Makefile.cross, GCC MinGW-w64 and Linux Qt5 moc (Qt5.15.x). Set QT_ROOT to a Windows MinGW Qt5 SDK, CXX to the cross compiler and BINUTILS to the prefix location.
Qt5 binaries are from the official MSYS2 MinGW64 repository:
https://repo.msys2.org/mingw/mingw64/
Qt5 package: 5.15.19+kde+r96-4. Qt source and build scripts: https://github.com/msys2/MINGW-packages/tree/master/mingw-w64-qt5-base
The runtime package list and licenses are included with the distribution.
Windows execution and visual validation require a Windows machine/VM.

## Clipboard revision (test 2)

The clipboard reader snapshots the image before opening the modal image
dialog. It uses registered Windows PNG, Qt MIME PNG, native Qt QImage
conversion, and only then the LCL clipboard fallback. PNG files are created
exclusively to prevent accidental overwrites. Tests are in
native/tests/testclipboardqt5.lpr and native/tests/testclipboardgui.lpr.
The Windows diagnostic scripts are under validation/. Both replace the
clipboard; run them in an interactive Windows VM with saved clipboard contents.
Local Linux Qt5 tests exercise the same clipboard unit, including RGBA PNG,
image dimensions, empty clipboard and overwrite refusal. Native Windows
clipboard, GUI and document export checks require executing the bundled
Windows test executables on Windows; cross-builds are not runtime results.
