OUT := tmp/mac
BUILT := $(OUT)/Bare Minimum.app
APP ?= /Applications/Bare Minimum.app
IDENTITY ?= Developer ID Application
# Signed with your Developer ID when it's in your keychain, ad-hoc otherwise.
SIGN := $(shell security find-identity -v -p codesigning 2>/dev/null | grep -q '"$(IDENTITY)' && echo "$(IDENTITY)" || echo -)
SWIFT := --scratch-path tmp/build

# Release: a universal build signed with your Developer ID, notarised by Apple
# and stapled, so it opens on any Mac without Gatekeeper complaining. Needs the
# Developer ID Application certificate in your keychain and notarytool
# credentials saved as the `notary` profile
# (xcrun notarytool store-credentials notary).
VERSION := $(shell /usr/libexec/PlistBuddy -c 'Print CFBundleShortVersionString' mac/Info.plist)
NOTARY ?= notary
RELEASE := tmp/release
RELEASE_APP := $(RELEASE)/Bare Minimum.app
RELEASE_ZIP := $(RELEASE)/BareMinimum-$(VERSION).zip
UNIVERSAL := -c release --scratch-path tmp/build-universal --arch arm64 --arch x86_64

.PHONY: build test install release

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

release: $(OUT)/AppIcon.icns
	rm -rf $(RELEASE)
	swift build $(UNIVERSAL)
	mkdir -p "$(RELEASE_APP)/Contents/MacOS" "$(RELEASE_APP)/Contents/Resources"
	cp mac/Info.plist "$(RELEASE_APP)/Contents/"
	cp $(OUT)/AppIcon.icns "$(RELEASE_APP)/Contents/Resources/"
	cp "$$(swift build $(UNIVERSAL) --show-bin-path)/BareMinimum" "$(RELEASE_APP)/Contents/MacOS/"
	codesign --force --timestamp --options runtime --sign "$(IDENTITY)" "$(RELEASE_APP)"
	codesign --verify --strict --deep "$(RELEASE_APP)"
	ditto -c -k --keepParent "$(RELEASE_APP)" $(RELEASE)/notarise.zip
	xcrun notarytool submit $(RELEASE)/notarise.zip --keychain-profile $(NOTARY) --wait
	xcrun stapler staple "$(RELEASE_APP)"
	spctl --assess --type execute --verbose "$(RELEASE_APP)"
	ditto -c -k --keepParent "$(RELEASE_APP)" $(RELEASE_ZIP)
	@shasum -a 256 $(RELEASE_ZIP)
