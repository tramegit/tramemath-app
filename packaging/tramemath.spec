Name:           tramemath
Version:        0.9.1
Release:        1
Summary:        Offline engineering calculation worksheets and technical reports
License:        MIT AND LGPL-2.1-or-later AND GPL-2.0-or-later AND Apache-2.0
URL:            https://github.com/tramegit/tramemath-app
Source0:        tramemath_%{version}-%{release}_amd64.deb
BuildArch:      x86_64
Requires:       dejavu-sans-fonts
Requires:       xdg-utils
Requires:       libpoppler-glib.so.8()(64bit)
# The application and Qt5Pas have been built and stripped in the Debian package.
%global debug_package %{nil}
%global __os_install_post %{nil}

%description
TRAME Math integrates Markdown, Octave-style numerical calculations,
physical units, plots and engineering reports with a native Qt5 interface.
The package includes Typst, Pandoc, editable examples and offline documentation.
This binary distribution requires a compatible x86_64 Linux system and Qt5.

%prep
# The corresponding Debian artifact is the source of the identical payload.

%build

%install
mkdir -p "%{buildroot}"
dpkg-deb -x "%{SOURCE0}" "%{buildroot}"

%files
%defattr(-,root,root,-)
/usr/bin/tramemath
/usr/bin/tramemath-cli
/usr/lib/tramemath
/usr/share/tramemath
/usr/share/doc/tramemath
/usr/share/applications/tramemath.desktop
/usr/share/mime/packages/tramemath.xml
/usr/share/icons/hicolor/256x256/apps/tramemath.png
