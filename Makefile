SWIFT_SOURCES := Package.swift Sources Tests
SWIFTPM := --disable-sandbox --cache-path $(CURDIR)/.build/cache
export CLANG_MODULE_CACHE_PATH := $(CURDIR)/.build/clang-cache
export SWIFTPM_MODULECACHE_OVERRIDE := $(CURDIR)/.build/module-cache

.PHONY: check format lint test web app dmg release publish appstore

check: lint test web

format:
	swift format -i -r $(SWIFT_SOURCES)
	pnpm --dir web format

lint:
	swift format lint --strict -r $(SWIFT_SOURCES)
	swift build $(SWIFTPM) -Xswiftc -warnings-as-errors

test:
	swift test $(SWIFTPM)

web:
	pnpm --dir web lint

app:
	./scripts/build.sh

dmg:
	./scripts/dmg.sh

release:
	$(if $(VERSION),,$(error Usage: make release VERSION=1.2.0))
	STILL_VERSION=$(VERSION) ./scripts/dmg.sh --release

publish:
	./scripts/publish.sh

appstore:
	$(if $(and $(VERSION),$(BUILD)),,$(error Usage: make appstore VERSION=1.2.0 BUILD=1))
	STILL_VERSION=$(VERSION) STILL_BUILD=$(BUILD) ./scripts/appstore.sh
