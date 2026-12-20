# The library product declared in Package.swift, so this file is identical in every repo.
MODULE  := $(shell grep -m1 '\.library' Package.swift | cut -d'"' -f2)
SOURCES := Sources Tests Examples Package.swift
# Every platform declared in Package.swift.
PLATFORMS := $(shell grep -oE '\.(iOS|macOS|watchOS|tvOS|visionOS)' Package.swift | tr -d . | sort -u)

.DEFAULT_GOAL := lint
.PHONY: check format lint lint-xcode analyse test build docs demo

# Run before pushing.
check: lint test build

format:
	swift format --in-place --recursive $(SOURCES)

lint:
	swift format lint --strict --recursive $(SOURCES)
	swiftlint --strict --no-cache $(SOURCES)

lint-xcode:
	@if command -v swiftlint >/dev/null; then \
		swiftlint lint $(SOURCES); \
	else \
		echo "warning: SwiftLint not installed, skipping"; \
	fi

# Analyzer rules need a compiler log from a clean build, so this is slow.
analyse:
	@rm -rf .build/analyse && mkdir -p .build
	swift build --scratch-path .build/analyse -v > .build/analyse.log 2>&1 || (tail -20 .build/analyse.log; exit 1)
	swiftlint analyze --compiler-log-path .build/analyse.log

test:
	swift test -Xswiftc -warnings-as-errors

# Build the library for every declared platform, as CI does.
build:
	@for p in $(PLATFORMS); do \
		echo "==> $(MODULE) ($$p)"; \
		xcodebuild build -scheme $(MODULE) -destination "generic/platform=$$p" -quiet || exit 1; \
	done

docs:
	xcodebuild docbuild -scheme $(MODULE) -destination 'generic/platform=iOS' -quiet \
		OTHER_DOCC_FLAGS=--warnings-as-errors

demo:
	open $(MODULE).xcworkspace
