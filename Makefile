PACKAGE_OWNER ?= somi
ifeq ($(PACKAGE_OWNER),)
  PACKAGE_PREFIX =
else
  PACKAGE_PREFIX = $(PACKAGE_OWNER)-
endif
PACKAGE_NAME ?= $(PACKAGE_PREFIX)libpqxx
PACKAGE_VERSION ?= 7.10.7
PACKAGE_SRC ?= https://github.com/jtv/libpqxx/archive/refs/tags/7.10.7.tar.gz
PACKAGE_FILE = $(PACKAGE_PREFIX)libpqxx-$(PACKAGE_VERSION).tar.gz
FILENAME = SOURCES/$(PACKAGE_FILE)

DIST_SUFFIX ?=
DIST_NAME ?= unstable

BUILD_NPROC ?= 16
REAL_NPROC := $(shell nproc)
# Выбираем минимальное значение между BUILD_NPROC и REAL_NPROC
JOBS := $(shell printf "%s\n%s\n" $(BUILD_NPROC) $(REAL_NPROC) | sort -n | head -n1)

BUILD_DIR = build/deb/$(PACKAGE_NAME)-$(PACKAGE_VERSION)

sources: $(FILENAME)
	rm -f control-stamp

$(info Download source from release url $(PACKAGE_SRC))
$(FILENAME):
	mkdir -p SOURCES
	/usr/bin/curl -sSL -o "$(FILENAME)" $(PACKAGE_SRC)
	tar -tzf $(FILENAME) || rm -f $(FILENAME)

control-stamp: debian/control.in debian/rules.in
	date >control-stamp

prepare: control-stamp
	rm -rf build
	mkdir -p $(BUILD_DIR)
	ln -s ../../SOURCES/$(PACKAGE_FILE) build/deb/$(PACKAGE_NAME)_$(PACKAGE_VERSION).orig.tar.gz
	tar --no-same-owner -xzf SOURCES/$(PACKAGE_FILE) -C $(BUILD_DIR) --strip-components=1
	cp -af debian $(BUILD_DIR)/
	
	# Обработка .in файлов
	cd $(BUILD_DIR)/debian && for f in *.in; do \
	[ -e "$$f" ] || continue; \
	sed -e "s/\$${package_owner}/$(PACKAGE_OWNER)/g" \
	    -e "s/\$${package_prefix}/$(PACKAGE_PREFIX)/g" \
	    "$$f" > "$${f%.in}" && rm -f "$$f"; \
	done
	
	# Обработка файлов debhelper (.dirs, .install, .docs, .doc-base)
	cd $(BUILD_DIR)/debian && for ext in dirs install docs doc-base; do \
	    for f in *.$$ext; do \
	    [ -e "$$f" ] || continue; \
	    sed -e "s/\$${package_owner}/$(PACKAGE_OWNER)/g" \
		-e "s/\$${package_prefix}/$(PACKAGE_PREFIX)/g" \
		"$$f" > "$(PACKAGE_PREFIX)$$f" && rm -f "$$f"; \
	    done; \
	done
	
	# Модификация версии в копии debian/changelog
	if [ -n "$(DIST_SUFFIX)" ]; then \
	    cd $(BUILD_DIR) && \
	        BASE_VER=$$(dpkg-parsechangelog -S Version) && \
	        sed -i "1s/($${BASE_VER}) [^;]*/($${BASE_VER}~$(DIST_SUFFIX)) $(DIST_NAME)/" debian/changelog; \
	fi

deb: sources prepare
	@if [ -n "$$DH_BSIGN_KEYID" ]; then sudo apt-get install --no-install-recommends -y bsign ; fi
	cd $(BUILD_DIR) && sudo mk-build-deps -i -r -t "apt-get --no-install-recommends -y"
	@echo "Используем потоков: $(JOBS) (лимит: $(BUILD_NPROC), доступно: $(REAL_NPROC))"
	cd $(BUILD_DIR) && dpkg-buildpackage -uc -us -j$(JOBS)

clean:
	rm -f control-stamp
	rm -rf build
