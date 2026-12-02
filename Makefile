# caretak3r.github.io — local dev + ingestion targets
# All targets run in the repo root.

.PHONY: dev build new-post sync-research test clean help

help:
	@echo "Targets:"
	@echo "  dev             — hugo server -D --bind 127.0.0.1 --port 1313"
	@echo "  build           — hugo --minify --gc"
	@echo "  new-post        — create a new post in content/posts/ (TITLE=\"...\" [TAGS=\"...\"] [DESC=\"...\"])"
	@echo "  sync-research   — ingest data/reports/SEF_*.html into content/research/"
	@echo "  test            — run python tests for ingestion script"
	@echo "  clean           — remove public/ and resources/_gen/"

dev:
	hugo server -D --bind 127.0.0.1 --port 1313

build:
	hugo --minify --gc

new-post:
	@if [ -z "$(TITLE)" ]; then \
		echo 'Usage: make new-post TITLE="My quick update" [TAGS="notes,links"] [DESC="Short summary"]'; \
		exit 1; \
	fi
	@./scripts/new-post.sh "$(TITLE)" \
		$(if $(TAGS),--tags "$(TAGS)",) \
		$(if $(DESC),--description "$(DESC)",)

sync-research:
	uv run scripts/sync-research.py

sync-research-dry:
	uv run scripts/sync-research.py --dry-run

test:
	uv run scripts/test_sync_research.py

clean:
	rm -rf public/ resources/_gen/
