.DEFAULT_GOAL := help
.NOTPARALLEL:

steps := $(sort $(notdir $(wildcard runs/[0-9][0-9]_*)))

.PHONY: help all $(steps)

help:
	@printf 'Available steps:\n'
	@printf '  %s\n' $(steps)
	@printf 'Usage: make <step> or make all (without sudo)\n'

$(steps):
	@./runs/$@

all:
	@set -e; for step in $(steps); do \
		printf '==> %s\n' "$$step"; \
		"./runs/$$step"; \
	done
