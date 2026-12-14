TARGETS = $(HOME)/.agents/skills $(HOME)/.claude/skills
SKILLS = $(shell find skills -maxdepth 1 -type d ! -name skills -printf '%f\n')

.PHONY: install-skills
install-skills:
	@echo "Installing skills..."
	@for target in $(TARGETS); do \
		if [ ! -d "$$target" ]; then \
			echo "Target directory $$target does not exist." >&2; \
			exit 1; \
		fi; \
	done
	@for target in $(TARGETS); do \
		for skill in $(SKILLS); do \
			dest="$$target/$$skill"; \
			if [ -e "$$dest" ] && [ ! -L "$$dest" ]; then \
				echo "Skipping $$skill: $$dest exists and is not a symlink (remove it to link)." >&2; \
				continue; \
			fi; \
			echo "Linking $$skill into $$target..."; \
			ln -sfn "$(CURDIR)/skills/$$skill" "$$dest"; \
		done; \
	done
	@echo "All skills installed."
