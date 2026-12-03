BUILD_DIR = build
LIBRARY = libusbgetdev
PROGRAM = listdevs
URL = https://github.com/Mr-Bossman/libusbgetdev
VERSION = 0.1.0

CFLAGS :=	-Wall \
		-Wextra \
		-fPIC

LDFLAGS :=

PREFIX ?= /usr/local
LIBDIR ?= ${PREFIX}/lib
PKG_CONFIG ?= pkg-config
FEDPKG_RELEASE ?= $(shell rpm -E %fedora)

HOST := $(shell $(CC) -dumpmachine)
C_SOURCES := src/libusbgetdev.c
OBJECTS += $(addprefix $(BUILD_DIR)/,$(notdir $(C_SOURCES:.c=.o)))
DEPS = $(OBJECTS:%.o=%.d)

vpath %.c $(sort $(dir $(C_SOURCES)))
vpath %.o $(BUILD_DIR)

ifneq (, $(shell $(PKG_CONFIG) --version 2>/dev/null))
	CFLAGS += $(shell $(PKG_CONFIG) --cflags libusb-1.0)
	LDFLAGS += $(shell $(PKG_CONFIG) --libs libusb-1.0)
else
	CFLAGS += -I/usr/include/libusb-1.0
	LDFLAGS += -lusb-1.0
endif

run_check = printf "$(1)" | $(CC) -x c -c -S -Wall -Werror $(CFLAGS) -o - - > /dev/null 2>&1; echo $$?

have_get_session_data=\#include <libusb.h>\n int main(void) { return sizeof(libusb_get_session_data); }

ifeq (0, $(shell $(call run_check,$(have_get_session_data))))
CFLAGS += -DHAVE_GET_SESSION_DATA
endif

ifneq (, $(findstring linux, $(HOST)))
C_SOURCES += src/linux_lib.c
SONAME = $(LIBRARY).so
LDCONFIG ?= ldconfig
else ifneq (, $(findstring darwin, $(HOST)))
C_SOURCES += src/darwin_lib.c
SONAME = $(LIBRARY).dylib
LDFLAGS += -framework IOKit -framework CoreFoundation -framework Security
LIB_LDFLAGS += -dynamiclib
SET_SONAME = install_name_tool -id $(LIBDIR)/$(SONAME) $(BUILD_DIR)/$(SONAME)
# MSYS2 provides both native MSYS and MinGW-w64 toolchains.
else ifneq (, $(findstring msys, $(HOST))$(findstring mingw, $(HOST))$(findstring windows, $(HOST)))
PREFIX := /usr
C_SOURCES += src/windows_lib.c
SONAME = $(LIBRARY).dll
LDFLAGS += -lsetupapi
LIBS = -lsetupapi
else
$(error 'Could not determine the host type. Please set the $$HOST variable.')
endif

define newline


endef
_file = @printf "$(subst $(newline),\n,$(1))" $(2) "$(3)"

define PKG_CONFIG_FILE
prefix=$(PREFIX)
exec_prefix=\$${prefix}
includedir=\$${prefix}/include
libdir=$(LIBDIR)

Name: $(LIBRARY)
Description: A cross-platform library to correlate USB devices to block or character devices
URL: $(URL)
Version: $(VERSION)
Requires: libusb-1.0
Cflags: -I\$${includedir}/$(LIBRARY)
Libs: -L\$${libdir} -l$(LIBRARY:lib%=%) $(LIBS)

endef

.PHONY: all clean debug example rpm

all: $(BUILD_DIR)/$(SONAME) $(BUILD_DIR)/$(LIBRARY).a $(BUILD_DIR)/$(LIBRARY).pc

debug: CFLAGS += -g
debug: all

example:
	@$(MAKE) $(PROGRAM) C_SOURCES="$(C_SOURCES) src/listdevs.c"

$(OBJECTS): | $(BUILD_DIR)

$(BUILD_DIR):
	mkdir -p $@

-include $(DEPS)
$(BUILD_DIR)/%.o: %.c
	$(CC) -MMD -c $(CFLAGS) $< -o $@

$(PROGRAM): $(OBJECTS)
	$(CC) $^ $(LDFLAGS) -o $@

$(BUILD_DIR)/$(SONAME): $(OBJECTS)
	$(CC) -shared $^ $(LDFLAGS) $(LIB_LDFLAGS) -o $@
	$(SET_SONAME)

$(BUILD_DIR)/$(LIBRARY).a: $(OBJECTS)
	$(AR) rcs $@ $^


$(BUILD_DIR)/$(LIBRARY).pc: $(BUILD_DIR) Makefile
	@echo "Generating $@"
	$(call _file,$(PKG_CONFIG_FILE),>,$@)

rpm: dist/$(LIBRARY).spec | $(BUILD_DIR)
	spectool -g -C "$(BUILD_DIR)" "dist/$(LIBRARY).spec"
	cp "dist/$(LIBRARY).spec" "$(BUILD_DIR)/"
	fedpkg --release "f$(FEDPKG_RELEASE)" --path "$(BUILD_DIR)" mockbuild
	cp $(BUILD_DIR)/results_$(LIBRARY)/$(VERSION)/*fc$(FEDPKG_RELEASE)/*.rpm .

install: all
	install -m 755 -d $(PREFIX)/include/$(LIBRARY)
	install -m 644 src/$(LIBRARY).h $(PREFIX)/include/$(LIBRARY)
	install -m 644 $(BUILD_DIR)/$(SONAME) $(LIBDIR)
	install -m 644 $(BUILD_DIR)/$(LIBRARY).a $(LIBDIR)
	install -m 644 $(BUILD_DIR)/$(LIBRARY).pc $(LIBDIR)/pkgconfig
	$(LDCONFIG)

uninstall:
	-rm -rf $(PREFIX)/include/$(LIBRARY)
	-rm -f $(LIBDIR)/pkgconfig/$(LIBRARY).pc
	-rm -f $(LIBDIR)/$(SONAME)
	-rm -f $(LIBDIR)/$(LIBRARY).a

clean:
	-rm -rf $(BUILD_DIR)
	-rm -f $(PROGRAM)
	-rm -f *.rpm
