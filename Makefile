# ---
# Settings
# ---

# Release version without the `v` prefix, e.g. `make release-tag VERSION=1.2.3`.
VERSION ?=
BUILD_VERSION := $(or $(VERSION),0.0.0-dev)
GIT_REVISION ?= $(shell git rev-parse HEAD 2>/dev/null)
CONFIGURATION ?= Release
CLI_PROJECT ?= src/TemplateCsharp.Cli
ARGS ?= --help
COVERAGE_MIN_LINES ?= 80
OUTPUT_DIR ?= artifacts
SBOM_FILE ?= $(OUTPUT_DIR)/sbom.cdx.json
# Online audits need GH_TOKEN; CI clears this flag.
ZIZMOR_FLAGS ?= --offline

# Git and Docker
RELEASE_REMOTE ?= origin
RELEASE_BRANCH ?= main
DOCKER_IMAGE ?= template-csharp:$(BUILD_VERSION)
DOCKER_COMMAND ?= greet
DOCKER_EXPECTED_OUTPUT ?= Hello, World!
DOCKER_RUN_FLAGS ?= --rm --network none --read-only --cap-drop ALL --security-opt no-new-privileges

.PHONY: help
help:
	@grep -E '^[a-zA-Z_-]+:.*?## .*$$' $(MAKEFILE_LIST) | sort | awk 'BEGIN {FS = ":.*?## "}; {printf "\033[36m%-20s\033[0m %s\n", $$1, $$2}'
.DEFAULT_GOAL := help

# ---
# Development
# ---

.PHONY: restore
restore: ## restore packages and tools exactly as locked
	dotnet restore --locked-mode
	dotnet tool restore

.PHONY: run
run: ## run the CLI (override arguments with ARGS="greet --name C#")
	dotnet run --project $(CLI_PROJECT) -- $(ARGS)

.PHONY: build
build: restore ## build everything; analyzer and style warnings are errors
	dotnet build --no-restore --configuration $(CONFIGURATION)

.PHONY: format
format: ## format code and apply style fixes
	dotnet format

.PHONY: update-lock
update-lock: ## rewrite packages.lock.json after changing packages or projects
	dotnet restore --force-evaluate

.PHONY: outdated
outdated: restore ## list packages with newer versions
	dotnet package list --outdated --no-restore

# ---
# Checks
# ---

.PHONY: format-check
format-check: restore ## check formatting and code style
	dotnet format --no-restore --verify-no-changes

.PHONY: test
test: build ## run all tests
	dotnet test --no-build --configuration $(CONFIGURATION)

.PHONY: coverage
coverage: build ## run tests and fail below COVERAGE_MIN_LINES percent line coverage
	rm -rf $(OUTPUT_DIR)/coverage
	dotnet test --no-build --configuration $(CONFIGURATION) \
		--collect "XPlat Code Coverage" --results-directory $(OUTPUT_DIR)/coverage/raw
	dotnet reportgenerator "-reports:$(OUTPUT_DIR)/coverage/raw/*/coverage.cobertura.xml" \
		"-targetdir:$(OUTPUT_DIR)/coverage" "-reporttypes:Html;MarkdownSummaryGithub;Cobertura" \
		minimumCoverageThresholds:lineCoverage=$(COVERAGE_MIN_LINES)

# An empty WarningsNotAsErrors overrides Directory.Build.props, so advisories fail here.
.PHONY: audit
audit: ## fail on packages with known vulnerabilities (needs network)
	dotnet restore --locked-mode --force -p:WarningsNotAsErrors=

.PHONY: docs-check
docs-check: ## check links, make targets, and workflow names in Markdown files
	bash scripts/check-docs.sh

.PHONY: lint-workflows
lint-workflows: ## lint GitHub Actions workflows (requires actionlint and zizmor)
	actionlint
	zizmor $(ZIZMOR_FLAGS) .github

.PHONY: scan-fs
scan-fs: ## scan the repository for secrets and misconfigurations (requires trivy)
	trivy fs --scanners secret,misconfig --severity HIGH,CRITICAL --exit-code 1 .

.PHONY: ci-test
ci-test: format-check docs-check coverage ## run the checks required before every commit

# ---
# Packaging
# ---

.PHONY: package
package: ## build and test a release archive for this machine (or RID=linux-x64)
	bash scripts/package.sh "$(BUILD_VERSION)" $(RID)

.PHONY: sbom
sbom: ## write a CycloneDX SBOM of the application packages to SBOM_FILE (requires trivy)
	mkdir -p "$(dir $(SBOM_FILE))"
	trivy fs --format cyclonedx --skip-dirs '**/bin' --skip-dirs '**/obj' --output "$(SBOM_FILE)" src

.PHONY: release-tag
release-tag: ## push tag vVERSION from an up-to-date main to start a release (VERSION=1.2.3)
	@set -eu; \
	bash scripts/check-version.sh "$(VERSION)"; \
	tag="v$(VERSION)"; \
	branch=$$(git rev-parse --abbrev-ref HEAD); \
	if [ "$$branch" != "$(RELEASE_BRANCH)" ]; then \
		echo "Switch to $(RELEASE_BRANCH) first (current branch: $$branch)." >&2; exit 1; \
	fi; \
	if [ -n "$$(git status --porcelain)" ]; then \
		echo "Commit or stash local changes first." >&2; exit 1; \
	fi; \
	git fetch --quiet --tags $(RELEASE_REMOTE); \
	if [ "$$(git rev-parse HEAD)" != "$$(git rev-parse $(RELEASE_REMOTE)/$(RELEASE_BRANCH))" ]; then \
		echo "Local $(RELEASE_BRANCH) differs from $(RELEASE_REMOTE)/$(RELEASE_BRANCH); pull or push first." >&2; exit 1; \
	fi; \
	if git rev-parse --quiet --verify "refs/tags/$$tag" >/dev/null; then \
		echo "Tag $$tag already exists; choose a new VERSION." >&2; exit 1; \
	fi; \
	git tag --annotate "$$tag" --message "$$tag"; \
	git push $(RELEASE_REMOTE) "$$tag"; \
	echo "Pushed $$tag; follow the release workflow in GitHub Actions."

# ---
# Docker
# ---

.PHONY: docker-lint
docker-lint: ## run BuildKit checks on the Dockerfile
	docker build --check .

.PHONY: docker-build
docker-build: ## build the image for this machine
	docker build --tag "$(DOCKER_IMAGE)" \
		--build-arg VERSION="$(BUILD_VERSION)" --build-arg REVISION="$(GIT_REVISION)" .

.PHONY: docker-run
docker-run: ## run the image (override arguments with DOCKER_COMMAND)
	docker run $(DOCKER_RUN_FLAGS) "$(DOCKER_IMAGE)" $(DOCKER_COMMAND)

.PHONY: docker-test
docker-test: ## check user, version, and output with restricted permissions
	@set -eu; \
	check() { \
		if [ "$$2" != "$$3" ]; then printf '%s: expected "%s", got "%s"\n' "$$1" "$$2" "$$3" >&2; exit 1; fi; \
	}; \
	check user 1654 "$$(docker image inspect --format '{{.Config.User}}' "$(DOCKER_IMAGE)")"; \
	check version "$(BUILD_VERSION)$(addprefix +,$(GIT_REVISION))" \
		"$$(docker run $(DOCKER_RUN_FLAGS) "$(DOCKER_IMAGE)" --version)"; \
	check output "$(DOCKER_EXPECTED_OUTPUT)" \
		"$$(docker run $(DOCKER_RUN_FLAGS) "$(DOCKER_IMAGE)" $(DOCKER_COMMAND))"

.PHONY: docker-scan
docker-scan: ## fail on fixable HIGH/CRITICAL vulnerabilities in the image (requires trivy)
	trivy image --scanners vuln --severity HIGH,CRITICAL --ignore-unfixed --exit-code 1 "$(DOCKER_IMAGE)"

.PHONY: ci-test-docker
ci-test-docker: ## run all container checks in order
	$(MAKE) docker-lint
	$(MAKE) docker-build
	$(MAKE) docker-test
	$(MAKE) docker-scan
