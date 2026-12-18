# TRAME Math 0.9.1 — Linux and Windows x86_64

## Changes
- SMath explicit degree quantities are imported as decimal numbers, with context-aware sind/cosd/tand; inverse trigonometry explicitly converted to degrees uses asind/acosd/atand/atan2d. Radian expressions retain Octave behaviour. SMath line blocks with validated row metadata are emitted as sequential statements.
- Offline browser-based help in English, Portuguese and Spanish (34 runnable lessons); unsupported interface languages fall back to English. The PDF manual is no longer distributed.
- New icon for Linux and Windows; higher contrast links in the dark Qt5 theme.
- Genuine Qt5 Windows build, including native clipboard image handling, PDFium preview, bundled fonts and Windows path fixes. Per-user Windows setup with uninstall entry plus portable ZIP. Windows setup and executables are unsigned.
- Updated three-language site with new screenshots taken from the compiled Qt5 app.

## Validation and limitations
Linux tests: degree/radian regression (10 numerical checks), original SMath regression (46 checks). Windows builds and PE dependencies verified on Linux; native clipboard/GUI and installation tests require a real Windows session. RPM installation on an RPM-native system has not been tested. The SMath importer does not yet import all SMath features, including unverified two-dimensional matrix ordering, user-defined SMath functions and loops. Always independently review engineering results.

## Install
- Debian/Ubuntu/Mint: `sudo apt install ./tramemath_0.9.1-1_amd64.deb`
- RPM-compatible Linux: `sudo dnf install ./tramemath-0.9.1-1.x86_64.rpm`
- Windows 10/11 x64: run the setup or extract the full portable ZIP. Setup installs under the current user's LocalAppData Programs folder, leaving user data in a separate workspace. The setup uses Windows PowerShell to expand the archive. Run TESTE-COMPLETO.bat in an interactive session after saving clipboard contents to run the bundled diagnostics.
- Verify hashes with SHA256SUMS-0.9.1.

TRAME Math is MIT-licensed; bundled third-party components retain their own licenses.
