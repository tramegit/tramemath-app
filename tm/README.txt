TRAME Math 0.7.0 - static project site

Deploy the CONTENTS of this tm/ directory at the requested project path:
https://trametools.com/fm/
All local assets are relative to index.html, so the site works in a subdirectory.
No build step, external font/CDN, framework, analytics or backend is required.
The site is in English; the application UI is English.

Links:
Project: https://trametools.com/fm/
Source: https://github.com/TrameGit/tramemath-app
Author: https://www.linkedin.com/in/paulo-ormonde-75354836/

Local preview: python3 -m http.server 8000 --directory tm
Screenshots are actual captures of version 0.7.0. The presentation images are
from the previously supplied Presentation.pdf. They remain viewable results,
not PDF download links. A Linux .deb installer is now offered in the Download section.

The site is prepared for deployment; this task does not publish it or push GitHub.

Main feature carousel: nine screenshots in assets/gallery/.
Images 01–04 are the four supplied screenshots, copied unchanged.
Images 05–09 are fresh native captures of working showcase calculations.
Reproduce with native/tests/capturesitegui.lpi and the .calc sources in
native/tests/fixtures/site-showcase/. Use an isolated TRAMEMATH_STATE_FILE
and TRAMEMATH_USER_STYLES, then pass input.calc and output.png to the harness.
The carousel supports numbered navigation, arrows, Home/End, enlargement and
Play/Pause. Automatic playback pauses on hover/focus, while the page is hidden,
and in the enlarged viewer; reduced-motion users start with playback stopped.
All site captions and controls remain in English. No deployment was performed.

Download distribution (authorized update): deploy downloads/ together with the
site. It contains tramemath_0.7.0-1_amd64.deb and SHA256SUMS, copied from dist/.
The .deb is a release artifact, excluded from the source repository. To prepare
a deployment from a source checkout, build the package with make deb, copy the
result to tm/downloads/ and regenerate SHA256SUMS. Keep the filename, displayed
version, size and checksum in index.html in sync when updating the installer.
Publishing source to GitHub does not deploy this website or its binary download.
