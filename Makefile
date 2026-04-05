.DEFAULT_GOAL := help
HELP-DESCRIPTION-SPACING := 24

.PHONY: lint fmt help generate-docs

# SSH_PRIVATE_KEY=$$HOME/.ssh/id_rsa.contentreich-automation

include include/default.mk

init: ## Initialize environment
	echo 


.PHONY: preflight
shell-preflight: shell-fmt shell-lint shell-test  ## Shell preflight before commit

shell-fmt: ## Format shell scripts
	shfmt -i 2 -w bin/

shell-lint: ## Lint shell scripts
	shellcheck bin/*

shell-test: ## Run shell tests
	if [ -d "tests" ] ; then bats tests/; fi

list-all-image-tags: ## List all used images along with their tags
	cat envs/$(TF_ENV)/group_vars/all/vars.yml | bin/1nf-show-images | xargs -I {} ./bin/1nf-list-image-tags {}
