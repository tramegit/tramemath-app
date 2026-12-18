.PHONY: all cli gui test test-layout test-qt5 test-preview test-office test-fem test-startup-fold test-plot-editor test-examples test-engineering test-octave-reductions test-engineering-doc demo docs deb clean
all cli gui test test-layout test-qt5 test-preview test-office test-fem test-startup-fold test-plot-editor test-examples test-engineering test-octave-reductions test-engineering-doc demo docs deb clean:
	$(MAKE) -C native $@

.PHONY: rpm
rpm:
	./packaging/build-rpm.sh
