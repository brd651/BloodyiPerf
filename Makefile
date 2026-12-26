# Prefer the project-local tools when present, otherwise use PATH.
BLOOD ?= $(if $(wildcard .tools/bin/blood),$(CURDIR)/.tools/bin/blood,blood)
ifneq ($(wildcard .tools/clang/usr/bin/clang-21),)
export BLOOD_CC ?= $(CURDIR)/.tools/clang/usr/bin/clang-21
endif

# The static Linux target avoids loading the dynamic linker and the whole
# host libc into each short-lived endpoint. Leave a host-native build available.
ifneq ($(wildcard .tools/musl/usr/lib/x86_64-linux-musl/libc.a),)
export BLOOD_MUSL_SYSROOT ?= $(CURDIR)/.tools/musl
endif
MUSL_ARCHIVE = $(BLOOD_MUSL_SYSROOT)/usr/lib/x86_64-linux-musl/libc.a
ifeq ($(shell uname -sm),Linux x86_64)
DEFAULT_BUILD = $(if $(wildcard $(MUSL_ARCHIVE)),optimized,native)
endif
DEFAULT_BUILD ?= native

PREFIX ?= /usr/local
DESTDIR ?=
export PREFIX DESTDIR

.PHONY: build optimized native test check monitor release dist install uninstall test-install
build: $(DEFAULT_BUILD)

optimized:
	$(BLOOD) build --release --opt s --target x86_64-unknown-linux-musl -o bloodyiperf

native:
	$(BLOOD) build --release --opt s -o bloodyiperf

test:
	$(BLOOD) test --engine native
	cd bench && $(BLOOD) test --engine native

check:
	$(BLOOD) check
	$(BLOOD) lint
	cd bench && $(BLOOD) check && $(BLOOD) lint

monitor:
	cd bench && $(BLOOD) build --release --opt s $(if $(filter optimized,$(DEFAULT_BUILD)),--target x86_64-unknown-linux-musl) -o monitor

dist: release

release: build monitor
	./packaging/release.sh

install: build monitor
	./install.sh

uninstall:
	./uninstall.sh

test-install: release
	./packaging/test-install.sh
