PREFIX ?= /usr
LIBDIR ?= $(PREFIX)/lib
INCLUDEDIR ?= $(PREFIX)/include
PKGCONFIGDIR ?= $(LIBDIR)/pkgconfig
DOCDIR ?= $(PREFIX)/share/doc/liblhdcv5
VERSION ?= 0.2.1
SOVERSION ?= 0
BUILD_DIR ?= build
EXPORT_MAP ?= lhdcv5.map
LIB_NAME := liblhdcv5.so
LIB_SONAME := $(LIB_NAME).$(SOVERSION)
LIB_REAL := $(LIB_NAME).$(VERSION)

CARGO ?= cargo
CARGOFLAGS ?= --locked
CC ?= cc
STRIP ?= strip
WARN_CFLAGS ?= -Wall -Wextra
OPT_CFLAGS ?= -O3
CFLAGS ?=
LDFLAGS ?=
LDLIBS ?= -lm -lpthread -ldl
RUSTFLAGS ?=
LHDC_RUSTFLAGS ?= -C relocation-model=pic
LHDC_X86_RUSTFLAGS ?= -C target-feature=-fma
RUST_TARGET ?=

RUST_HOST := $(shell rustc -vV | sed -n 's/^host: //p')
EFFECTIVE_RUST_TARGET := $(if $(strip $(RUST_TARGET)),$(RUST_TARGET),$(RUST_HOST))
RUST_ARCH := $(firstword $(subst -, ,$(EFFECTIVE_RUST_TARGET)))
RUST_TARGET_ARG := $(if $(strip $(RUST_TARGET)),--target $(RUST_TARGET))
CARGO_TARGET_DIR ?= target
export CARGO_TARGET_DIR
RUST_RELEASE_DIR := $(CARGO_TARGET_DIR)/$(if $(strip $(RUST_TARGET)),$(RUST_TARGET)/)release
RUST_STATICLIB := $(RUST_RELEASE_DIR)/liblhdcv5.a
RUST_SOURCES := $(shell find aosp/src -type f -name '*.rs') Cargo.toml Cargo.lock
LHDC_TARGET_RUSTFLAGS := $(if $(filter x86_64 i686,$(RUST_ARCH)),$(LHDC_X86_RUSTFLAGS))
LHDC_LDFLAGS ?= -Wl,--gc-sections -Wl,--version-script=$(abspath $(EXPORT_MAP)) -Wl,-z,defs

.PHONY: check all clean install strip FORCE

all: $(BUILD_DIR)/$(LIB_REAL) $(BUILD_DIR)/$(LIB_SONAME) $(BUILD_DIR)/$(LIB_NAME) $(BUILD_DIR)/lhdcv5.pc

$(BUILD_DIR):
	mkdir -p $(BUILD_DIR)

$(BUILD_DIR)/log/log.h: log.h | $(BUILD_DIR)
	install -Dm644 $< $@

RUN_CARGO = RUSTFLAGS="$(RUSTFLAGS) $(LHDC_RUSTFLAGS) $(LHDC_TARGET_RUSTFLAGS)" $(CARGO)

$(BUILD_DIR)/include/lhdcv5BT.h: aosp/include/lhdcv5BT.h | $(BUILD_DIR)
	install -Dm644 $< $@

# Add Linux C/C++ header guards without editing the AOSP snapshot.
$(BUILD_DIR)/include/lhdcv5_api.h: aosp/include/lhdcv5_api.h Makefile | $(BUILD_DIR)
	mkdir -p $(@D)
	{ printf '%s\n' '#ifndef LHDCV5_API_H' '#define LHDCV5_API_H' '#ifdef __cplusplus' 'extern "C" {' '#endif'; \
	  sed 's/lhdcv5_enc_ffi_init();/lhdcv5_enc_ffi_init(void);/' $<; \
	  printf '\n%s\n' '#ifdef __cplusplus' '}' '#endif' '#endif'; } > $@

$(RUST_STATICLIB): $(RUST_SOURCES)
	$(RUN_CARGO) build --release $(CARGOFLAGS) --lib $(RUST_TARGET_ARG)

$(BUILD_DIR)/$(LIB_REAL): $(RUST_STATICLIB) aosp/src/lhdcv5BT_enc.c $(BUILD_DIR)/log/log.h $(BUILD_DIR)/include/lhdcv5BT.h $(BUILD_DIR)/include/lhdcv5_api.h $(EXPORT_MAP) | $(BUILD_DIR)
	$(CC) $(WARN_CFLAGS) $(OPT_CFLAGS) $(CFLAGS) -fPIC -ffunction-sections -fdata-sections -shared \
		-I$(BUILD_DIR)/include \
		-I$(BUILD_DIR) \
		aosp/src/lhdcv5BT_enc.c \
		$(RUST_STATICLIB) \
		-Wl,-soname,$(LIB_SONAME) \
		$(LHDC_LDFLAGS) \
		$(LDFLAGS) \
		$(LDLIBS) \
		-o $@

ifneq ($(LIB_REAL),$(LIB_SONAME))
$(BUILD_DIR)/$(LIB_SONAME): $(BUILD_DIR)/$(LIB_REAL)
	ln -sfn $(LIB_REAL) $@
endif

$(BUILD_DIR)/$(LIB_NAME): $(BUILD_DIR)/$(LIB_SONAME)
	ln -sfn $(LIB_SONAME) $@

# Regenerated every run so install-time PREFIX/LIBDIR/INCLUDEDIR are honored.
$(BUILD_DIR)/lhdcv5.pc: lhdcv5.pc.in FORCE | $(BUILD_DIR)
	sed -e "s|@PKGVER@|$(VERSION)|g" \
		-e "s|@PREFIX@|$(PREFIX)|g" \
		-e "s|@LIBDIR@|$(LIBDIR)|g" \
		-e "s|@INCLUDEDIR@|$(INCLUDEDIR)|g" \
		$< > $@

FORCE:

install: all
	install -Dm755 $(BUILD_DIR)/$(LIB_REAL) "$(DESTDIR)$(LIBDIR)/$(LIB_REAL)"
ifneq ($(LIB_REAL),$(LIB_SONAME))
	ln -sfn $(LIB_REAL) "$(DESTDIR)$(LIBDIR)/$(LIB_SONAME)"
endif
	ln -sfn $(LIB_SONAME) "$(DESTDIR)$(LIBDIR)/$(LIB_NAME)"
	install -Dm644 $(BUILD_DIR)/include/lhdcv5BT.h "$(DESTDIR)$(INCLUDEDIR)/lhdcv5/lhdcv5BT.h"
	install -Dm644 $(BUILD_DIR)/include/lhdcv5_api.h "$(DESTDIR)$(INCLUDEDIR)/lhdcv5/lhdcv5_api.h"
	install -Dm644 $(BUILD_DIR)/lhdcv5.pc "$(DESTDIR)$(PKGCONFIGDIR)/lhdcv5.pc"
	install -Dm644 README.md "$(DESTDIR)$(DOCDIR)/README.md"

	install -Dm644 -t "$(DESTDIR)$(PREFIX)/share/licenses/liblhdcv5" LICENSE-APACHE licenses/LICENSE-* licenses/RUST-NOTICES

check: all
	$(RUN_CARGO) test --release $(CARGOFLAGS) --lib $(RUST_TARGET_ARG)
	$(MAKE) DESTDIR="$(abspath $(BUILD_DIR))/stage" install
	CC="$(CC)" CXX="$(CXX)" sh tests/check.sh "$(abspath $(BUILD_DIR))/stage" "$(LIBDIR)" "$(VERSION)" "$(SOVERSION)"

strip: all
	$(STRIP) --strip-unneeded $(BUILD_DIR)/$(LIB_REAL)

clean:
	rm -rf $(BUILD_DIR)
	$(CARGO) clean $(RUST_TARGET_ARG)
