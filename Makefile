.DEFAULT_GOAL := help
HELP-DESCRIPTION-SPACING := 24

include include/default.mk

# The image folder a target works on: make build NAME=nanobot
NAME ?=
IMAGE_DIR = images/$(NAME)

# A folder with tests brings its own Makefile with a `test` target. It gets
# the image to test as IMAGE.
IMAGE_MAKEFILE = $(IMAGE_DIR)/Makefile

# Findings an image accepts, each with a reason and an expiry date.
IGNOREFILE = $(wildcard $(IMAGE_DIR)/.trivyignore.yaml)

SCRIPTS := $(wildcard bin/*)

.PHONY: help build test scan lint changed \
        shell-preflight shell-fmt shell-lint shell-test require-name

require-name:
	@test -n "$(NAME)" || { echo "Error: name an image folder, as in NAME=nanobot" >&2; exit 1; }

# ------- One image ------------------ #

build: require-name ## Build an image: NAME=<folder> [ARCH=amd64|arm64]
	bin/1nf-build-image $(IMAGE_DIR)

test: require-name ## Run an image's own tests, if its folder has any: NAME=<folder>
	@ref=$$(bin/1nf-image-ref $(IMAGE_DIR)) || exit 1; \
	if [ -f $(IMAGE_MAKEFILE) ]; then \
	  $(MAKE) -C $(IMAGE_DIR) test IMAGE="$$ref"; \
	else \
	  echo "$(NAME) has no tests"; \
	fi

scan: require-name ## Fail on a fixable CRITICAL or HIGH finding: NAME=<folder>
	@ref=$$(bin/1nf-image-ref $(IMAGE_DIR)) || exit 1; \
	set -x; \
	trivy image --image-src docker --scanners vuln --pkg-types os,library \
	  --severity CRITICAL,HIGH --ignore-unfixed --exit-code 1 \
	  $(if $(IGNOREFILE),--ignorefile $(IGNOREFILE)) "$$ref"

# ------- The repo ------------------- #

lint: shell-lint ## Lint the scripts, the workflows and the image folders: [NAME=<folder>]
	actionlint
	@for dir in $(if $(NAME),$(IMAGE_DIR),$(wildcard images/*)); do \
	  bin/1nf-image-ref "$$dir" || exit 1; \
	done

changed: ## List the image folders that differ: BASE=<commit> HEAD=<commit>
	@bin/1nf-changed-images "$(BASE)" "$(or $(HEAD),HEAD)"

shell-preflight: shell-fmt shell-lint shell-test ## Shell preflight before commit

shell-fmt: ## Format shell scripts
	shfmt -i 2 -w $(SCRIPTS)

shell-lint: ## Lint shell scripts
	shellcheck $(SCRIPTS)

shell-test: ## Test the shell scripts
	bats tests/
