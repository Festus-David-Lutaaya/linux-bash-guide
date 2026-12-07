# Install readqc.  make install PREFIX=$HOME/.local   (default PREFIX: /usr/local)
PREFIX ?= /usr/local
VERSION := $(shell cat VERSION)

.PHONY: install uninstall test

install:
	install -d $(PREFIX)/bin $(PREFIX)/lib/readqc $(PREFIX)/etc/readqc
	install -m 755 bin/readqc $(PREFIX)/bin/readqc
	install -m 644 lib/readqc_common.sh $(PREFIX)/lib/readqc/readqc_common.sh
	install -m 644 config/readqc.conf $(PREFIX)/etc/readqc/readqc.conf
	@echo "installed readqc $(VERSION) in $(PREFIX)"

uninstall:
	rm -f $(PREFIX)/bin/readqc
	rm -rf $(PREFIX)/lib/readqc $(PREFIX)/etc/readqc
	@echo "removed readqc from $(PREFIX)"

test:
	@bash tests/run_tests.sh
