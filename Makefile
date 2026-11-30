.DEFAULT_GOAL := help
.NOTPARALLEL:

steps := $(sort $(notdir $(wildcard runs/[0-9][0-9]_*)))

.PHONY: help all $(steps)

help:
	@printf 'Доступные шаги:\n'
	@printf '  %s\n' $(steps)
	@printf 'Запуск: make <шаг> или make all (без sudo)\n'

$(steps):
	@./runs/$@

all:
	@set -e; for step in $(steps); do \
		printf '==> %s\n' "$$step"; \
		"./runs/$$step"; \
	done
