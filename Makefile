NAME = service.lt2http
GIT = git
GIT_VERSION = $(shell $(GIT) describe --always)
GIT_USER = ElementumOrg
GIT_REPOSITORY = service.lt2http
VERSION = $(shell sed -ne "s/.*version=\"\([0-9a-z\.\+\-]*\)\"\sprovider.*/\1/p" addon.xml)
ZIP_SUFFIX = zip
ZIP_FILE = $(NAME)-$(VERSION).$(ZIP_SUFFIX)

all: clean zip

.PHONY: zip

# $(ARCHS):
# 	$(MAKE) clean_arch ZIP_SUFFIX=$@.zip
# 	$(MAKE) zip ARCHS=$@ ZIP_SUFFIX=$@.zip

# BINARIES=1 also packs the lt2http binaries from resources/bin/<os>-<arch>/ (the CI build does that)
BINARIES ?=

$(ZIP_FILE):
	rm -rf $(NAME)
	mkdir $(NAME)
	# Tracked files as they are in the working tree, so the version CI writes into addon.xml is kept
	git ls-files -z ':!:resources/bin' | xargs -0 cp --parents -t $(NAME)
ifdef BINARIES
	mkdir -p $(NAME)/resources/bin
	cp -r resources/bin/*-*/ $(NAME)/resources/bin/
endif
	zip -9 -r -q $(ZIP_FILE) $(NAME)
	rm -rf $(NAME)

zip: $(ZIP_FILE)

# zipfiles: addon.xml
# 	for arch in $(ARCHS); do \
# 		$(MAKE) $$arch; \
# 	done

upload:
	# ifneq would be decided when the Makefile is read, before the check runs, so check in the shell
	# The changes of the add-on are in the changelog of lt2http, in the section of the same version
	notes=$$(wget -qO- https://raw.githubusercontent.com/ElementumOrg/lt2http/master/changelog.md | \
		awk '/^## / { found = $$2 == "$(VERSION)"; next } found && NF'); \
	github-release info --user $(GIT_USER) --repo $(GIT_REPOSITORY) --tag v$(VERSION) >/dev/null 2>&1 || \
	github-release release \
		--user $(GIT_USER) \
		--repo $(GIT_REPOSITORY) \
		--tag v$(VERSION) \
		--name "$(VERSION)" \
		--description "$${notes:-$(VERSION)}"
	# A new release takes a few seconds to be found by its tag
	for i in 1 2 3 4 5 6; do \
		github-release upload \
			--user $(GIT_USER) \
			--repo $(GIT_REPOSITORY) \
			--replace \
			--tag v$(VERSION) \
			--file $(NAME)-$(VERSION).zip \
			--name $(NAME)-$(VERSION).zip && exit 0; \
		sleep 5; \
	done; exit 1

clean:
	rm -f $(ZIP_FILE)
	rm -rf $(NAME)

binaries:
	rm -rf service.lt2http
	wget https://github.com/ElementumOrg/lt2http-binaries/archive/master.zip && \
	unzip master.zip && \
	mv lt2http-binaries-master/* resources/bin/ && \
	rm -rf lt2http-binaries-master && \
	rm master.zip
