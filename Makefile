# Verificações dos scripts de shell e das suítes das skills. `make` roda tudo.
SCRIPTS := pacotes/bin/.local/bin/skills-sync pacotes/bin/.local/bin/agentes-globais \
           scripts/testes-da-revisao \
           .githooks/pre-commit .githooks/post-merge pacotes/asdf/.bash_profile \
           pacotes/asdf/.local/bin/node \
           pacotes/claude/.claude/hooks/worktree-sibling-dir.sh \
           pacotes/claude/.claude/hooks/worktree-remove.sh

.PHONY: check lint fmt test

check: lint test

lint:
	shellcheck $(SCRIPTS)
	shfmt -i 4 -d $(SCRIPTS)

fmt:
	shfmt -i 4 -w $(SCRIPTS)

# Suítes Python das skills (skills/<nome>/.agents/skills/<nome>/tests): cada
# uma roda da raiz da skill, só com a biblioteca padrão e sem rede.
PYTESTS := $(wildcard skills/*/.agents/skills/*/tests)

# Suítes Python dos scripts do bin, ao lado do script, como as bats.
BINPYTESTS := $(wildcard pacotes/bin/.local/bin/*.test.py)

test:
	bats tests/ pacotes/bin/.local/bin/
	@for t in $(BINPYTESTS); do \
		echo "unittest $$t"; \
		python3 -B "$$t" || exit 1; \
	done
	@for t in $(PYTESTS); do \
		echo "unittest $$t"; \
		(cd "$$t/.." && python3 -B -m unittest discover -s tests -q) || exit 1; \
	done
