FPC ?= fpc
LAZBUILD ?= lazbuild
FPCRES ?= fpcres
.PHONY: all cli gui test test-layout test-preview test-office test-fem test-startup-fold test-plot-editor test-examples demo docs deb clean
all: cli gui
cli:
	mkdir -p build bin
	$(FPC) -Fu./src -FU./build -FE./bin src/calccli.pas
assets/tramemath.res: assets/tramemath.rc assets/tramemath.ico
	$(FPCRES) -I assets -of res assets/tramemath.rc -o assets/tramemath.res
bin/libQt5Pas.so.1.2.16:
	mkdir -p build/qt5pas bin
	cd build/qt5pas && qmake ../../qt5pas/Qt5Pas.pro && $(MAKE)
	cp -a build/qt5pas/libQt5Pas.so* bin/
bin/libQt5Pas.so: bin/libQt5Pas.so.1.2.16
	ln -sf libQt5Pas.so.1.2.16 bin/libQt5Pas.so.1
	ln -sf libQt5Pas.so.1.2.16 bin/libQt5Pas.so
gui: assets/tramemath.res bin/libQt5Pas.so
	$(LAZBUILD) --ws=qt5 tramemath.lpi
test:
	mkdir -p build bin
	$(FPC) -B -gl -Fu./src -FU./build -FE./bin tests/testcore.pas
	cd .. && native/bin/testcore
	$(FPC) -B -Cr -Co -Ci -gl -Fu./src -FU./build -FE./bin tests/testmod.pas
	./bin/testmod
	$(FPC) -B -gl -Fu./src -FU./build -FE./bin tests/testprogram.pas
	./bin/testprogram
	$(FPC) -B -Cr -Co -Ci -gl -Fu./src -FU./build -FE./bin tests/testcallbacks.pas
	cd .. && native/bin/testcallbacks
	$(FPC) -B -Cr -Co -Ci -gl -Fu./src -FU./build -FE./bin tests/testfill.pas
	./bin/testfill
	$(FPC) -B -Cr -Co -Ci -gl -Fu./src -FU./build -FE./bin tests/testpolynomials.pas
	cd .. && native/bin/testpolynomials
	$(FPC) -B -gl -Fu./src -FU./build -FE./bin tests/testmetadata.pas
	./bin/testmetadata
	$(FPC) -B -gl -Fu./src -FU./build -FE./bin tests/testcover.pas
	./bin/testcover
	$(FPC) -B -gl -Fu./src -FU./build -FE./bin tests/testpresentation.pas
	./bin/testpresentation
	$(FPC) -B -gl -Fu./src -FU./build -FE./bin tests/testunitprogram.pas
	./bin/testunitprogram
	$(FPC) -B -gl -Fu./src -FU./build -FE./bin tests/testminmax.pas
	./bin/testminmax
	$(FPC) -B -gl -Fu./src -FU./build -FE./bin tests/testimagesyntax.pas
	./bin/testimagesyntax
	$(FPC) -B -gl -Fu./src -FU./build -FE./bin tests/testsummean.pas
	./bin/testsummean
	$(FPC) -B -gl -Fu./src -FU./build -FE./bin tests/testarrays.pas
	./bin/testarrays
	$(FPC) -B -gl -Fu./src -FU./build -FE./bin tests/testslicing.pas
	./bin/testslicing
	$(FPC) -B -gl -Fu./src -FU./build -FE./bin tests/testlogical.pas
	./bin/testlogical
	$(FPC) -B -gl -Fu./src -FU./build -FE./bin tests/testplotsettings.pas
	./bin/testplotsettings
	$(FPC) -B -gl -Fu./src -FU./build -FE./bin tests/testworkspacefiles.pas
	./bin/testworkspacefiles
	$(FPC) -B -gl -Fu./src -FU./build -FE./bin tests/testsaveas.pas
	./bin/testsaveas
	$(FPC) -B -gl -Fu./src -FU./build -FE./bin tests/testsaveasconflicts.pas
	./bin/testsaveasconflicts
	$(FPC) -B -gl -Fu./src -FU./build -FE./bin tests/testsmath.pas
	./bin/testsmath
	$(FPC) -B -gl -Fu./src -FU./build -FE./bin tests/testformatting.pas
	./bin/testformatting
	$(FPC) -B -gl -Fu./src -FU./build -FE./bin tests/testunits.pas
	./bin/testunits
	$(FPC) -B -gl -Fu./src -FU./build -FE./bin tests/testtextflow.pas
	./bin/testtextflow
	$(FPC) -B -gl -Fu./src -FU./build -FE./bin tests/testlayoutfeatures.pas
	./bin/testlayoutfeatures
	$(FPC) -B -gl -Fu./src -FU./build -FE./bin tests/testtablelibrary.pas
	./bin/testtablelibrary
	$(FPC) -B -gl -Fu./src -FU./build -FE./bin tests/testhidden.pas
	./bin/testhidden
	$(FPC) -B -gl -Fu./src -FU./build -FE./bin tests/testregions.pas
	./bin/testregions
	$(FPC) -B -gl -Fu./src -FU./build -FE./bin tests/testfunctionlibrary.pas
	./bin/testfunctionlibrary
	$(FPC) -B -gl -Fu./src -FU./build -FE./bin tests/testsmathassets.pas
	./bin/testsmathassets
	$(FPC) -Fu./src -FU./build -FE./bin tests/testdocumentoptions.pas
	./bin/testdocumentoptions
	$(FPC) -Fu./src -FU./build -FE./bin tests/testblocksize.pas
	./bin/testblocksize
	$(FPC) -Fu./src -FU./build -FE./bin tests/testresourceseeding.pas
	./bin/testresourceseeding
	$(FPC) -Fu./src -FU./build -FE./bin tests/testoptionstyles.pas
	TRAMEMATH_USER_STYLES=/tmp/tramemath-styles-unit-test ./bin/testoptionstyles
	$(MAKE) test-fem
demo: cli
	mkdir -p examples/.calc-build/demo
	bin/calccli docs/tutorial-examples/12-beam-study.calc examples/.calc-build/demo/document.typ
	bin/typst compile --root . examples/.calc-build/demo/document.typ examples/.calc-build/demo/document.pdf

docs:
	python3 scripts/build-web-manual.py
deb: all docs
	../packaging/build-deb.sh
clean:
	./scripts/clean-generated.sh

test-layout: cli
	$(FPC) -Fu./src -FU./build -FE./bin tests/testpdfgeometry.pas
	./bin/testpdfgeometry
	$(FPC) -Fu./src -FU./build -FE./bin tests/testappearance.pas
	./bin/testappearance
	$(FPC) -Fu./src -FU./build -FE./bin tests/testvectorlayout.pas
	./bin/testvectorlayout
	$(FPC) -Fu./src -FU./build -FE./bin tests/testvectorpagination.pas
	./bin/testvectorpagination
	$(FPC) -Fu./src -FU./build -FE./bin tests/testvectorheaders.pas
	./bin/testvectorheaders
	$(FPC) -Fu./src -FU./build -FE./bin tests/testmatrixpagination.pas
	./bin/testmatrixpagination
	$(FPC) -Fu./src -FU./build -FE./bin tests/testmatrixheaders.pas
	./bin/testmatrixheaders

# Run interface tests with an isolated TRAMEMATH_STATE_FILE and workspace.
test-preview:
	mkdir -p build bin
	$(FPC) -Fu./src -FU./build -FE./bin tests/testpreviewsettings.pas
	TRAMEMATH_STATE_FILE=/tmp/tramemath-preview-settings-test/state.ini TRAMEMATH_USER_STYLES=/tmp/tramemath-preview-settings-test/styles ./bin/testpreviewsettings
	$(LAZBUILD) --ws=qt5 tests/testpreviewbackend.lpi
	./bin/testpreviewbackend

# Requires a graphical display; all state and documents are isolated in /tmp.
test-startup-fold: bin/libQt5Pas.so
	$(LAZBUILD) --ws=qt5 tests/teststartupfoldgui.lpi
	@set -e; FOLD_TEST_ROOT=$$(mktemp -d /tmp/tramemath-fold-test.XXXXXX); \
	for OPTION in hidden shown; do for CARET in 3 8; do \
	TRAMEMATH_STATE_FILE="$$FOLD_TEST_ROOT/state.ini" TRAMEMATH_USER_STYLES="$$FOLD_TEST_ROOT/styles" \
	./bin/teststartupfoldgui "$$FOLD_TEST_ROOT/workspace" "$$OPTION" "$$CARET"; \
	done; done

# Office container inspection is a developer test, not an application dependency.
test-office: cli
	python3 tests/testdirectives.py
	python3 tests/testlanguages.py
	$(FPC) -Fu./src -FU./build -FE./bin tests/testofficeexport.pas
	./bin/testofficeexport
	python3 tests/checkofficestructure.py /tmp/tramemath-office-regression

test-fem: cli
	mkdir -p build/fem
	$(FPC) -B -Cr -Co -Ci -gl -Fu./src -FU./build/fem -FE./bin tests/testfem.pas
	cd .. && native/bin/testfem

# Renderer/model tests run without a display. The GUI test uses an isolated /tmp worksheet.
test-plot-editor: bin/libQt5Pas.so
	$(LAZBUILD) --ws=qt5 tests/testploteditor.lpi
	./bin/testploteditor
	$(LAZBUILD) --ws=qt5 tests/testploteditorgui.lpi
	./bin/testploteditorgui
	$(LAZBUILD) --ws=qt5 tests/testplotdatagui.lpi
	./bin/testplotdatagui
	$(LAZBUILD) --ws=qt5 tests/testplotsettingsgui.lpi
	@set -e; PLOT_TEST_ROOT=$$(mktemp -d /tmp/tramemath-plot-main.XXXXXX); \
	TRAMEMATH_STATE_FILE="$$PLOT_TEST_ROOT/state.ini" TRAMEMATH_USER_STYLES="$$PLOT_TEST_ROOT/styles" \
	./bin/testplotsettingsgui "$$PLOT_TEST_ROOT/workspace"
	$(LAZBUILD) --ws=qt5 tests/testplotgallerygui.lpi
	./bin/testplotgallerygui

# Read-only calculation/PDF checks for every nested example, in both substitution modes.
test-examples: cli
	python3 tests/test-examples.py

.PHONY: test-qt5
test-qt5: bin/libQt5Pas.so
	$(LAZBUILD) --ws=qt5 tests/testworkspaceqt.lpi
	$(LAZBUILD) --ws=qt5 tests/testtheme.lpi
	$(LAZBUILD) --ws=qt5 tests/testscroll.lpi
	@set -eu; root=$$(mktemp -d /tmp/tramemath-qt5.XXXXXXXX); \
	trap 'rm -rf "$$root"' EXIT; \
	export QT_QPA_PLATFORM=offscreen TRAMEMATH_USER_STYLES="$$root/styles"; \
	cp examples/32-plot-editor.calc docs/tutorial-examples/01-first-worksheet.calc "$$root/"; \
	printf '%s\n' --- 'summary-start: 4' --- '>>' 'a = 1' 'b = xyzunknown + 2' '<<' > "$$root/bad.calc"; \
	TRAMEMATH_STATE_FILE="$$root/workspace.ini" timeout 25 bin/testworkspaceqt "$$root/bad.calc"; \
	TRAMEMATH_STATE_FILE="$$root/theme.ini" timeout 30 bin/testtheme "$$root/01-first-worksheet.calc" "$$root"; \
	test -s "$$root/light.png" && test -s "$$root/dark.png" || exit 1; \
	TRAMEMATH_STATE_FILE="$$root/scroll.ini" timeout 60 bin/testscroll "$$root/32-plot-editor.calc"

.PHONY: test-octave-reductions
test-octave-reductions:
	mkdir -p build bin
	$(FPC) -Fu./src -FU./build -FE./bin tests/testreductions.pas
	octave-cli -qf tests/reductions.m | ./bin/testreductions

.PHONY: test-engineering
test-engineering: cli
	$(FPC) -Fu./src -FU./build -FE./bin tests/testengineering.pas
	python3 tests/test-engineering.py

.PHONY: test-engineering-doc
test-engineering-doc:
	mkdir -p build bin
	$(FPC) -Fu./src -FU./build -FE./bin tests/testengineeringdoc.pas
	./bin/testengineeringdoc

.PHONY: test-smath-degrees
test-smath-degrees:
	mkdir -p build bin
	$(FPC) -Fu./src -FU./build -FE./bin tests/testsmathdegrees.pas
	./bin/testsmathdegrees
