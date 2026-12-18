APP := WorksWithoutSignal
DEVICE ?= $(shell xcrun simctl list devices available | awk '/iPhone/ {print $$(NF-1)}' | tr -d '()' | tail -1)
BUILD := xcodebuild -quiet -project $(APP).xcodeproj -scheme $(APP) -configuration Debug -derivedDataPath .build -destination 'platform=iOS Simulator,id=$(DEVICE)'

.PHONY: run test
run:
	$(BUILD) build
	xcrun simctl bootstatus $(DEVICE) -b
	@developer="$$(xcode-select -p)"; \
	if [ -d "$$developer/../Applications/DeviceHub.app" ]; then \
		open "$$developer/../Applications/DeviceHub.app"; \
	else \
		open "$$developer/Applications/Simulator.app" --args -CurrentDeviceUDID $(DEVICE); \
	fi
	xcrun simctl install $(DEVICE) .build/Build/Products/Debug-iphonesimulator/$(APP).app
	xcrun simctl launch --terminate-running-process $(DEVICE) org.example.WorksWithoutSignal

test:
	$(BUILD) -parallel-testing-enabled NO $(TEST_FLAGS) test
