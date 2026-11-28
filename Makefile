RELEASE_BUILD=./.build/arm64-apple-macosx/release
EXECUTABLE=calendars-cli
ARCHIVE=$(EXECUTABLE).tar.gz

.PHONY: clean build-release package install

build-release:
	swift build --configuration release -Xswiftc -warnings-as-errors --arch arm64
	codesign --force --sign - $(RELEASE_BUILD)/$(EXECUTABLE)

package: build-release
	$(RELEASE_BUILD)/$(EXECUTABLE) --generate-completion-script zsh > _calendars
	tar -pvczf $(ARCHIVE) _calendars -C $(RELEASE_BUILD) $(EXECUTABLE)
	tar -zxvf $(ARCHIVE)
	@shasum -a 256 $(ARCHIVE)
	@shasum -a 256 $(EXECUTABLE)
	rm $(EXECUTABLE) _calendars

clean:
	rm -f $(EXECUTABLE) $(ARCHIVE) _calendars
	swift package clean

install: build-release
	sudo mkdir -p /usr/local/bin
	sudo cp $(RELEASE_BUILD)/$(EXECUTABLE) /usr/local/bin/$(EXECUTABLE)
