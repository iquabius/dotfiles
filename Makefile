# Verificações dos scripts de shell. `make` roda tudo.
SCRIPTS := pacotes/bin/.local/bin/skills-sync scripts/testes-da-revisao \
           .githooks/pre-commit .githooks/post-merge pacotes/asdf/.bash_profile \
           pacotes/asdf/.local/bin/node

.PHONY: check lint fmt test

check: lint test

lint:
	shellcheck $(SCRIPTS)
	shfmt -i 4 -d $(SCRIPTS)

fmt:
	shfmt -i 4 -w $(SCRIPTS)

test:
	bats tests/ pacotes/bin/.local/bin/
