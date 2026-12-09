FLUTTER ?= flutter
DART ?= dart
ADB ?= adb
DEVICE ?=
EMULATOR ?= medium_phone
APP_ID := dev.nitipoom.book_shelved
DEVICE_FLAG := $(if $(DEVICE),-d $(DEVICE),)
DEFINES ?= config/dev.json
DEFINES_FLAG := $(if $(wildcard $(DEFINES)),--dart-define-from-file=$(DEFINES),)
BRANCH = $(shell git branch --show-current)

.DEFAULT_GOAL := help

.PHONY: help setup gen schema format format-check analyze test check run run-demo devices emulator apk reset-app goldens clean

help:
	$(info make setup         flutter pub get, also generates l10n)
	$(info make gen           regenerate Drift code with build_runner)
	$(info make schema        dump the Drift schema into drift_schemas)
	$(info make format        format all Dart files)
	$(info make format-check  fail if any Dart file is not formatted)
	$(info make analyze       flutter analyze)
	$(info make test          flutter test)
	$(info make check         format-check, analyze and test, same as CI)
	$(info make run           run in debug, demo data loads on first launch)
	$(info make run-demo      run a release build with demo data)
	$(info make devices       list connected devices)
	$(info make emulator      start the Android emulator EMULATOR=$(EMULATOR))
	$(info make apk           build a debug APK)
	$(info make reset-app     wipe the app data on the Android device)
	$(info make goldens       regenerate goldens on ubuntu through CI)
	$(info make clean         flutter clean)
	$(info Pick a device with DEVICE=id, for example make run DEVICE=emulator-5554)
	$(info run, run-demo and apk read dart defines such as GOOGLE_BOOKS_API_KEY from config/dev.json when it exists)

setup:
	$(FLUTTER) pub get

gen: setup
	$(DART) run build_runner build --delete-conflicting-outputs

schema: setup
	$(DART) run drift_dev schema dump lib/core/data/drift/app_database.dart drift_schemas/

format:
	$(DART) format .

format-check:
	$(DART) format --set-exit-if-changed .

analyze:
	$(FLUTTER) analyze

test:
	$(FLUTTER) test

check: format-check analyze test

run:
	$(FLUTTER) run $(DEFINES_FLAG) $(DEVICE_FLAG)

run-demo:
	$(FLUTTER) run --release --dart-define=LOAD_DEMO_DATA=true $(DEFINES_FLAG) $(DEVICE_FLAG)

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

clean:
	$(FLUTTER) clean
