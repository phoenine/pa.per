APP_NAME := pa.per
APP_VERSION ?= 1.0.0
BUILD_DATE ?= $(shell date +%Y%m%d)
BUILD_DIR := .build
APP_DIR := $(BUILD_DIR)/$(APP_NAME).app
BIN_DIR := $(APP_DIR)/Contents/MacOS
RES_DIR := $(APP_DIR)/Contents/Resources
DMG_STAGING := $(BUILD_DIR)/dmg-staging
DMG_PATH := $(BUILD_DIR)/$(APP_NAME).dmg
SWIFT_SOURCES := $(shell find Sources/PaPerLike -name '*.swift' | sort)

.PHONY: build run dmg clean

build:
	mkdir -p "$(BIN_DIR)" "$(RES_DIR)"
	cp Info.plist "$(APP_DIR)/Contents/Info.plist"
	/usr/libexec/PlistBuddy -c "Set :CFBundleShortVersionString $(APP_VERSION)" "$(APP_DIR)/Contents/Info.plist"
	/usr/libexec/PlistBuddy -c "Set :PaPerBuildDate $(BUILD_DATE)" "$(APP_DIR)/Contents/Info.plist"
	cp Assets/AppIcon.icns "$(RES_DIR)/AppIcon.icns"
	mkdir -p "$(RES_DIR)/Fonts"
	cp Assets/Fonts/Lexend-Regular.ttf "$(RES_DIR)/Fonts/Lexend-Regular.ttf"
	if [ -f Config/Unsplash.local.json ]; then cp Config/Unsplash.local.json "$(RES_DIR)/Unsplash.local.json"; fi
	swiftc -O -parse-as-library -target arm64-apple-macosx13.0 $(SWIFT_SOURCES) -o "$(BIN_DIR)/$(APP_NAME)"

run: build
	open "$(APP_DIR)"

dmg: build
	rm -rf "$(DMG_STAGING)" "$(DMG_PATH)"
	mkdir -p "$(DMG_STAGING)"
	cp -R "$(APP_DIR)" "$(DMG_STAGING)/"
	ln -s /Applications "$(DMG_STAGING)/Applications"
	hdiutil create -volname "$(APP_NAME)" -srcfolder "$(DMG_STAGING)" -ov -format UDZO "$(DMG_PATH)"

clean:
	rm -rf "$(BUILD_DIR)"
