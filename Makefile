.PHONY: all cli gui test test-layout test-preview test-office test-fem demo docs deb clean
all cli gui test test-layout test-preview test-office test-fem demo docs deb clean:
	$(MAKE) -C native $@
