.PHONY: all cli gui test test-layout test-preview test-office test-fem test-startup-fold test-plot-editor test-examples demo docs deb clean
all cli gui test test-layout test-preview test-office test-fem test-startup-fold test-plot-editor test-examples demo docs deb clean:
	$(MAKE) -C native $@
