# Prefer the project-local tools when present, otherwise use PATH.
BLOOD ?= $(if $(wildcard .tools/bin/blood),$(CURDIR)/.tools/bin/blood,blood)
ifneq ($(wildcard .tools/clang/usr/bin/clang-21),)
export BLOOD_CC ?= $(CURDIR)/.tools/clang/usr/bin/clang-21
endif

# Native executables and the native test runner link OpenSSL 3.
ifneq ($(wildcard .tools/native-crypto/libcrypto.so),)
export LIBRARY_PATH := $(CURDIR)/.tools/native-crypto$(if $(LIBRARY_PATH),:$(LIBRARY_PATH))
endif

# The static Linux target avoids loading the dynamic linker and the whole
# host libc into each short-lived endpoint. Leave a host-native build available.
ifneq ($(wildcard .tools/musl/usr/lib/x86_64-linux-musl/libc.a),)
export BLOOD_MUSL_SYSROOT ?= $(CURDIR)/.tools/musl
endif
MUSL_LIB = $(BLOOD_MUSL_SYSROOT)/usr/lib/x86_64-linux-musl
ifeq ($(shell uname -sm),Linux x86_64)
DEFAULT_BUILD = $(if $(and $(wildcard $(MUSL_LIB)/libc.a),$(wildcard $(MUSL_LIB)/libcrypto.a)),optimized,native)
endif
DEFAULT_BUILD ?= native

PREFIX ?= /usr/local
DESTDIR ?=
export PREFIX DESTDIR

IPERF3 ?= $(if $(wildcard .tools/iperf3-openssl/iperf3),$(CURDIR)/.tools/iperf3-openssl/iperf3,iperf3)

.PHONY: build optimized native musl-crypto test test-interop check monitor release dist install uninstall test-install
build: $(DEFAULT_BUILD)

# Verify the exact 1.6.0 sources, including the absence of extra modules.
.PHONY: verify-runtime
verify-runtime:
	@find vendor/blood-runtime -type f -print0 | LC_ALL=C sort -z | xargs -0 sha256sum | diff -u vendor/blood-runtime.sha256 -

optimized native monitor windows windows-monitor check test: verify-runtime

# Build only libcrypto in a separate directory using a pristine, verified
# OpenSSL 3 source tree. Never download source or write to a system sysroot.
musl-crypto:
	@test -f "$(OPENSSL_SRC)/Configure" -a -f ".tools/musl/usr/lib/x86_64-linux-musl/musl-gcc.specs" || \
		{ echo 'Supply OPENSSL_SRC and extract musl-dev under .tools/musl (see INSTALL.md)' >&2; exit 1; }
	@set -eu; musl="$(CURDIR)/.tools/musl"; lib="$$musl/usr/lib/x86_64-linux-musl"; \
		build=$$(mktemp -d "$(CURDIR)/.tools/openssl.XXXXXXXX"); \
		trap 'rm -rf -- "$${build:?}"' EXIT; \
		sed "s@/usr/\(include\|lib\)/x86_64-linux-musl@$$musl/usr/\1/x86_64-linux-musl@g" \
			"$$lib/musl-gcc.specs" > "$$build/musl.specs"; \
		cd "$$build"; mkdir kernel; \
		ln -s /usr/include/linux /usr/include/asm-generic /usr/include/x86_64-linux-gnu/asm kernel/; \
		CC="gcc -specs=$$build/musl.specs" "$(abspath $(OPENSSL_SRC))/Configure" linux-x86_64 \
			no-shared no-async no-tests no-dso no-module no-engine no-afalgeng no-legacy no-docs no-filenames \
			no-autoload-config --prefix=/usr --openssldir=/etc/ssl -Os -ffunction-sections -fdata-sections; \
		$(MAKE) build_generated; $(MAKE) CPPFLAGS="-I$$build/kernel" libcrypto.a; \
		install -m 644 libcrypto.a "$$lib/libcrypto.a"

.PHONY: windows windows-monitor windows-crypto windows-package
windows-crypto:
	OPENSSL_SRC="$(OPENSSL_SRC)" ./packaging/windows.sh crypto

windows:
	BLOOD="$(BLOOD)" ./packaging/windows.sh build

windows-monitor:
	BLOOD="$(BLOOD)" ./packaging/windows.sh monitor

windows-package: windows windows-monitor
	./packaging/windows.sh package

optimized:
	$(BLOOD) build --release --opt s --target x86_64-unknown-linux-musl -o bloodyiperf

native:
	$(BLOOD) build --release --opt s -o bloodyiperf

test:
	$(BLOOD) test bloodyiperf monitor --engine native --skip-tag interop

test-interop: build
	BLOOD_NO_VERDICT_CACHE=1 BLOODYIPERF_TEST_BIN="$(CURDIR)/bloodyiperf" IPERF3="$(IPERF3)" \
		$(BLOOD) test bloodyiperf --engine native --tag interop --timeout 90 --show-output

check:
	$(BLOOD) check
	$(BLOOD) lint bloodyiperf monitor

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
