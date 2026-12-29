OUT := tmp/mac
BUILT := $(OUT)/Bare Minimum.app
APP ?= /Applications/Bare Minimum.app
IDENTITY ?= Developer ID Application
# Signed with your Developer ID when it's in your keychain, ad-hoc otherwise.
SIGN := $(shell security find-identity -v -p codesigning 2>/dev/null | grep -q '"$(IDENTITY)' && echo "$(IDENTITY)" || echo -)
SWIFT := --scratch-path tmp/build

.PHONY: build test install

build: $(OUT)/AppIcon.icns
	swift build -c release $(SWIFT)
	rm -rf "$(BUILT)"
	mkdir -p "$(BUILT)/Contents/MacOS" "$(BUILT)/Contents/Resources"
	cp mac/Info.plist "$(BUILT)/Contents/"
	cp $(OUT)/AppIcon.icns "$(BUILT)/Contents/Resources/"
	cp tmp/build/release/BareMinimum "$(BUILT)/Contents/MacOS/"
	codesign --force --options runtime --sign "$(SIGN)" "$(BUILT)"

$(OUT)/AppIcon.icns: mac/icon.swift
	mkdir -p $(OUT)/AppIcon.iconset
	swift mac/icon.swift $(OUT)/icon.png
	for n in 16 32 128 256 512; do \
	  sips -z $$n $$n $(OUT)/icon.png --out $(OUT)/AppIcon.iconset/icon_$${n}x$${n}.png >/dev/null; \
	  sips -z $$((n * 2)) $$((n * 2)) $(OUT)/icon.png --out $(OUT)/AppIcon.iconset/icon_$${n}x$${n}@2x.png >/dev/null; \
	done
	iconutil -c icns $(OUT)/AppIcon.iconset -o $@

test:
	swift test $(SWIFT)

# Replaces the installed copy, quitting it first if it's running.
install: build
	-pkill -x BareMinimum
	rsync -a --delete "$(BUILT)/" "$(APP)/"
