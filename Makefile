PACKAGE_OWNER ?= somi
ifeq ($(PACKAGE_OWNER),)
  PACKAGE_PREFIX =
else
  PACKAGE_PREFIX = $(PACKAGE_OWNER)-
endif
PACKAGE_NAME ?= $(PACKAGE_PREFIX)libpqxx
PACKAGE_VERSION ?= 7.10.7
PACKAGE_SRC ?= https://github.com/jtv/libpqxx/archive/refs/tags/7.10.7.tar.gz
PACKAGE_FILE = $(PACKAGE_OWNER)-libpqxx-$(PACKAGE_VERSION).tar.gz
FILENAME = SOURCES/$(PACKAGE_FILE)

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
	if [ -e build ] ; then rm -rf build ; fi
	mkdir -p build/deb/$(PACKAGE_NAME)-$(PACKAGE_VERSION)
	ln -s ../../SOURCES/$(PACKAGE_FILE) build/deb/$(PACKAGE_NAME)_$(PACKAGE_VERSION).orig.tar.gz
	cd build/deb/$(PACKAGE_NAME)-$(PACKAGE_VERSION) ; tar -xzf ../../../SOURCES/$(PACKAGE_FILE) --strip-components=1
	cp -af debian build/deb/$(PACKAGE_NAME)-$(PACKAGE_VERSION)
	cd build/deb/$(PACKAGE_NAME)-$(PACKAGE_VERSION)/debian ; for f in $$(ls -1 *.in | sed -e "s/\.in$$//"); do sed \
	    -e "s/\$${package_owner}/$(PACKAGE_OWNER)/g" \
	    -e "s/\$${package_prefix}/$(PACKAGE_PREFIX)/g" \
	    $$f.in > $$f ; rm -f $$f.in ; done
	cd build/deb/$(PACKAGE_NAME)-$(PACKAGE_VERSION)/debian ; for f in $$(ls -1 *.dirs); do sed \
	    -e "s/\$${package_owner}/$(PACKAGE_OWNER)/g" \
	    -e "s/\$${package_prefix}/$(PACKAGE_PREFIX)/g" \
	    $$f > $(PACKAGE_PREFIX)$$f ; rm -f $$f ; done
	cd build/deb/$(PACKAGE_NAME)-$(PACKAGE_VERSION)/debian ; for f in $$(ls -1 *.install); do sed \
	    -e "s/\$${package_owner}/$(PACKAGE_OWNER)/g" \
	    -e "s/\$${package_prefix}/$(PACKAGE_PREFIX)/g" \
	    $$f > $(PACKAGE_PREFIX)$$f ; rm -f $$f ; done
	cd build/deb/$(PACKAGE_NAME)-$(PACKAGE_VERSION)/debian ; for f in $$(ls -1 *.docs); do sed \
	    -e "s/\$${package_owner}/$(PACKAGE_OWNER)/g" \
	    -e "s/\$${package_prefix}/$(PACKAGE_PREFIX)/g" \
	    $$f > $(PACKAGE_PREFIX)$$f ; rm -f $$f ; done
	cd build/deb/$(PACKAGE_NAME)-$(PACKAGE_VERSION)/debian ; for f in $$(ls -1 *.doc-base); do sed \
	    -e "s/\$${package_owner}/$(PACKAGE_OWNER)/g" \
	    -e "s/\$${package_prefix}/$(PACKAGE_PREFIX)/g" \
	    $$f > $(PACKAGE_PREFIX)$$f ; rm -f $$f ; done

deb: sources prepare
	@if [ -n "$$DH_BSIGN_KEYID" ]; then sudo apt-get install --no-install-recommends -y bsign ; fi
	cd build/deb/$(PACKAGE_NAME)-$(PACKAGE_VERSION) ; sudo mk-build-deps -i -r -t "apt-get --no-install-recommends -y"
	cd build/deb/$(PACKAGE_NAME)-$(PACKAGE_VERSION) ; dpkg-buildpackage -uc -us -j$(shell nproc) -P$(GROK_BUILD_PROFILES)

clean:
	rm -f control-stamp
	if [ -e build ] ; then rm -rf build ; fi
