.DEFAULT_GOAL := help
HELP-DESCRIPTION-SPACING := 24

include include/default.mk

# The image folder a target works on: make build NAME=nanobot
NAME ?=
REGISTRY ?=
IMAGE_DIR = images/$(NAME)

# A folder with tests brings its own Makefile with a `test` target. It gets
# the image to test as IMAGE. It is called with --always-make: without that, a
# `test` directory beside a target not declared .PHONY makes it "up to date".
IMAGE_MAKEFILE = $(IMAGE_DIR)/Makefile

# Findings an image accepts, each with a reason and an expiry date.
IGNOREFILE = $(wildcard $(IMAGE_DIR)/.trivyignore.yaml)

TRIVY = trivy image --scanners vuln --pkg-types os,library \
  --severity CRITICAL,HIGH --ignore-unfixed --exit-code 1 \
  $(if $(IGNOREFILE),--ignorefile $(IGNOREFILE))

SCRIPTS := $(wildcard bin/*)

.PHONY: help build test scan scan-published lint changed matrix \
        push push-digest push-tags tagged-digest release rehearse \
        shell-preflight shell-fmt shell-lint shell-test require-name

require-name:
	@test -n "$(NAME)" || { echo "Error: name an image folder, as in NAME=nanobot" >&2; exit 1; }

# ------- One image ------------------ #

build: require-name ## Build an image: NAME=<folder> [ARCH=amd64|arm64]
	bin/1nf-build-image $(IMAGE_DIR)

test: require-name ## Run an image's own tests, if its folder has any: NAME=<folder>
	@ref=$$(bin/1nf-image-ref $(IMAGE_DIR)) || exit 1; \
	if [ -f $(IMAGE_MAKEFILE) ]; then \
	  $(MAKE) --always-make -C $(IMAGE_DIR) test IMAGE="$$ref"; \
	else \
	  echo "$(NAME) has no tests"; \
	fi

scan: require-name ## Fail on a fixable CRITICAL or HIGH finding: NAME=<folder>
	@ref=$$(bin/1nf-image-ref $(IMAGE_DIR)) || exit 1; \
	set -x; $(TRIVY) --image-src docker "$$ref"

scan-published: require-name ## Scan what `latest` is in a registry: NAME= REGISTRY= ARCH=
	$(TRIVY) --image-src remote --platform linux/$(ARCH) "$(REGISTRY)/$(NAME):latest"

# ------- Publishing ----------------- #
#
# REGISTRY is where images go, as in ghcr.io/<owner>. It has no default, so
# nothing is published by accident.

push: ## Push the built image by digest, then write its tags: NAME=<folder> REGISTRY=<registry>
	$(MAKE) push-digest
	$(MAKE) push-tags

push-digest: require-name ## Push one architecture without a tag: NAME= REGISTRY=
	bin/1nf-push-digest $(IMAGE_DIR) "$(REGISTRY)"

push-tags: require-name ## Tag the pushed digests of all architectures: NAME= REGISTRY= [ARCHS=]
	bin/1nf-push-tags $(IMAGE_DIR) "$(REGISTRY)"

tagged-digest: require-name ## Print the digest push-tags tagged, for GITHUB_OUTPUT: NAME=
	@release=$$(bin/1nf-release-id $(IMAGE_DIR)) || exit 1; \
	echo "digest=$$(cat .digests/$(NAME)/$$release/tagged)"

release: ## Build, test, scan and push, stopping at the first failure: NAME= REGISTRY=
	$(MAKE) build
	$(MAKE) test
	$(MAKE) scan
	$(MAKE) push

rehearse: ## Release the changed images to a throwaway local registry: BASE=<commit>
	bin/1nf-rehearse-release "$(BASE)"

# ------- The repo ------------------- #

lint: shell-lint ## Lint the scripts, the workflows and the image folders: [NAME=<folder>]
	actionlint
	@for dir in $(if $(NAME),$(IMAGE_DIR),$(wildcard images/*)); do \
	  bin/1nf-image-ref "$$dir" || exit 1; \
	done

changed: ## List the image folders that differ: BASE=<commit> HEAD=<commit>
	@bin/1nf-changed-images "$(BASE)" "$(or $(HEAD),HEAD)"

matrix: ## Print the changed images and their architectures for a workflow: BASE=<commit>
	@bin/1nf-matrix "$(BASE)"

shell-preflight: shell-fmt shell-lint shell-test ## Shell preflight before commit

shell-fmt: ## Format shell scripts
	shfmt -i 2 -w $(SCRIPTS)

shell-lint: ## Lint shell scripts
	shellcheck $(SCRIPTS)

shell-test: ## Test the shell scripts
	bats tests/
