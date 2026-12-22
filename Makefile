FLUTTER ?= flutter
DART ?= dart
ADB ?= adb
DEVICE ?=
EMULATOR ?= medium_phone
GLASS ?= blur
THEME ?=
APP_ID := com.filloft.gongbook
DEVICE_FLAG := $(if $(DEVICE),-d $(DEVICE),)
DEFINES ?= config/dev.json
DEFINES_FLAG := $(if $(wildcard $(DEFINES)),--dart-define-from-file=$(DEFINES),)
BRANCH = $(shell git branch --show-current)
API_SPEC := build/openapi.yaml
API_SPEC_URL = https://github.com/Nitipoom1456/gong-book-api/releases/download/$(shell cat api_spec_version)/openapi.yaml

.DEFAULT_GOAL := help

.PHONY: help setup gen schema api-models api-models-check format format-check analyze test check run run-demo perf devices emulator apk reset-app goldens icons clean

help:
	$(info make setup         flutter pub get, also generates l10n)
	$(info make gen           regenerate Drift code with build_runner)
	$(info make schema        snapshot the Drift schema and generate migration steps and tests)
	$(info make api-models    download the API contract in api_spec_version and generate its Dart models)
	$(info make format        format all Dart files)
	$(info make format-check  fail if any Dart file is not formatted)
	$(info make analyze       flutter analyze)
	$(info make test          flutter test)
	$(info make check         format-check, api-models-check, analyze and test, same as CI)
	$(info make run           run in debug, demo data loads on first launch)
	$(info make run-demo      run a release build with demo data)
	$(info make perf          profile traces of the main flows into build/perf, GLASS=blur|solid|auto, THEME=rain and so on)
	$(info make devices       list connected devices)
	$(info make emulator      start the Android emulator EMULATOR=$(EMULATOR))
	$(info make apk           build a debug APK)
	$(info make reset-app     wipe the app data on the Android device)
	$(info make goldens       regenerate goldens on ubuntu through CI)
	$(info make icons         render the brand images and generate the app icons for iOS and Android)
	$(info make clean         flutter clean)
	$(info Pick a device with DEVICE=id, for example make run DEVICE=emulator-5554)
	$(info run, run-demo and apk read dart defines such as GOOGLE_BOOKS_API_KEY from config/dev.json when it exists)

setup:
	$(FLUTTER) pub get

gen: setup
	$(DART) run build_runner build --delete-conflicting-outputs

schema: setup
	$(DART) run drift_dev make-migrations

api-models:
	curl -fsSL --create-dirs -o $(API_SPEC) $(API_SPEC_URL)
	$(DART) run swagger_parser

api-models-check:
	curl -fsSL --create-dirs -o $(API_SPEC) $(API_SPEC_URL)
	$(DART) run swagger_parser --check

format:
	$(DART) format .

format-check:
	$(DART) format --set-exit-if-changed .

analyze:
	$(FLUTTER) analyze

test:
	$(FLUTTER) test

check: format-check api-models-check analyze test

run:
	$(FLUTTER) run $(DEFINES_FLAG) $(DEVICE_FLAG)

run-demo:
	$(FLUTTER) run --release --dart-define=LOAD_DEMO_DATA=true $(DEFINES_FLAG) $(DEVICE_FLAG)

perf:
	$(FLUTTER) drive --profile --no-dds --endless-trace-buffer $(DEVICE_FLAG) --driver=test_driver/perf_driver.dart --target=integration_test/perf_test.dart --dart-define=GLASS_QUALITY=$(GLASS) --dart-define=THEME=$(THEME)

devices:
	$(FLUTTER) devices

emulator:
	$(FLUTTER) emulators --launch $(EMULATOR)

apk:
	$(FLUTTER) build apk --debug $(DEFINES_FLAG)

reset-app:
	$(ADB) shell pm clear $(APP_ID)

goldens:
	gh workflow run update-goldens.yaml --ref $(BRANCH)
	$(info When the run finishes: gh run download -n goldens, then commit the images)

icons:
	$(FLUTTER) test tool/render_brand_images.dart
	$(DART) run flutter_launcher_icons
	perl -pi -e "s/(GENERATE_SWIFT_ASSET_SYMBOL_EXTENSIONS = )AppIcon;/\$$1YES;/" ios/Runner.xcodeproj/project.pbxproj

clean:
	$(FLUTTER) clean
