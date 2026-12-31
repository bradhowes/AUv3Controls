PLATFORM_IOS = iOS Simulator,name=iPad mini (A20 Pro)
IOS_SIM = 4DF1AA75-A2F8-4E1A-AF15-154F8671CBBC
PLATFORM_MACOS = macOS
PLATFORM_TVOS = tvOS Simulator,name=Apple TV 4K (3rd generation) (at 1080p)
SCHEME = AUv3Controls
XCCOV = xcrun xccov view --report --only-targets
WORKSPACE = $(PWD)/.workspace
BUILD_FLAGS = -skipMacroValidation \
	      -skipPackagePluginValidation \
	      -enableCodeCoverage YES \
	      -collect-test-diagnostics never \
	      -scheme $(SCHEME) \
	      -clonedSourcePackagesDirPath "$(WORKSPACE)"
DOCS = $(PWD)/.docs

ifeq ($(GITHUB_ENV),)
XCB = | xcbeautify --renderer github-actions
endif

default: report

report: percentage-iOS percentage-macOS
	@if [[ -n "$$GITHUB_ENV" ]]; then \
          echo "PERCENTAGE=$$(< coverage/percentage_iOS.txt)" >> $$GITHUB_ENV; \
	fi

percentage-iOS: coverage-iOS
	awk '/ $(SCHEME) / { if ($$3 > 0) print $$4; }' coverage/coverage_iOS.txt > coverage/percentage_iOS.txt
	echo "iOS Coverage Pct:"
	cat coverage/percentage_iOS.txt

percentage-macOS: coverage-macOS
	awk '/ $(SCHEME) / { if ($$3 > 0) print $$4; }' coverage/coverage_macOS.txt > coverage/percentage_macOS.txt
	echo "macOS Coverage Pct:"
	cat coverage/percentage_macOS.txt

percentage-tvOS: coverage-tvOS
	awk '/ $(SCHEME) / { if ($$3 > 0) print $$4; }' coverage/coverage_tvOS.txt > coverage/percentage_tvOS.txt
	echo "tvOS Coverage Pct:"
	cat coverage/percentage_tvOS.txt

coverage-iOS: test-iOS
	-mkdir coverage
	cp -r $(PWD)/.DerivedData-iOS/Logs/Test/*.xcresult coverage/iOS.xcresult
	$(XCCOV) $(PWD)/.DerivedData-iOS/Logs/Test/*.xcresult > coverage/coverage_iOS.txt
	echo "iOS Coverage:"
	cat coverage/coverage_iOS.txt

coverage-macOS: test-macOS
	-mkdir coverage
	cp -r $(PWD)/.DerivedData-macOS/Logs/Test/*.xcresult coverage/macOS.xcresult
	$(XCCOV) $(PWD)/.DerivedData-macOS/Logs/Test/*.xcresult > coverage/coverage_macOS.txt
	echo "macOS Coverage:"
	cat coverage/coverage_macOS.txt

coverage-tvOS: test-tvOS
	-mkdir coverage
	cp -r $(PWD)/.DerivedData-tvOS/Logs/Test/*.xcresult coverage/tvOS.xcresult
	$(XCCOV) $(PWD)/.DerivedData-tvOS/Logs/Test/*.xcresult > coverage/coverage_tvOS.txt
	echo "tvOS Coverage:"
	cat coverage/coverage_tvOS.txt

test-iOS: lint
	rm -rf "$(PWD)/.DerivedData-iOS"
	set -o pipefail && xcodebuild test \
		$(BUILD_FLAGS) \
		-derivedDataPath "$(PWD)/.DerivedData-iOS" \
		-destination platform="$(PLATFORM_IOS)" \
		$(XCB)

test-macOS: lint
	rm -rf "$(PWD)/.DerivedData-macOS"
	set -o pipefail && xcodebuild test \
		$(BUILD_FLAGS) \
		-derivedDataPath "$(PWD)/.DerivedData-macOS" \
		-destination platform="$(PLATFORM_MACOS)" \
		$(XCB)

test-tvOS: lint
	rm -rf "$(PWD)/.DerivedData-tvOS"
	set -o pipefail && xcodebuild test \
		$(BUILD_FLAGS) \
		-derivedDataPath "$(PWD)/.DerivedData-tvOS" \
		-destination platform="$(PLATFORM_TVOS)" \
		$(XCB)

lint: clean
	@if command -v swiftlint; then swiftlint; fi

docs:
	-rm -rf "$(DOCS)"
	-mkdir -p "$(DOCS)"
	swift package --allow-writing-to-directory $(DOCS) \
		generate-documentation \
		--target AUv3Controls \
		--disable-indexing \
		--transform-for-static-hosting \
		--hosting-base-path AUv3Controls \
		--experimental-transform-for-static-hosting-with-content \
		--fallback-display-name AUv3Controls \
		--fallback-bundle-identifier com.braysoft.AUv3Controls \
		--output-path "$(DOCS)/site"
	cp Docs/redirect.html "$(DOCS)/site/index.html"

clean:
	rm -rf "$(PWD)/.DerivedData-macOS" "$(PWD)/.DerivedData-iOS" "$(PWD)/.DerivedData-tvOS" "$(WORKSPACE)" \
	"$(PWD)/docs"

.PHONY: docs test test-iOS test-macOS test-tvOS coverage-iOS coverage-macOS coverage-tvOS percentage-iOS percentage-macOS percentage-tvOS lint
