.PHONY: help view view-h install pack translations
.DEFAULT_GOAL := help

help: ## list targets
	@awk 'BEGIN{FS=":.*##"} /^[a-z][a-zA-Z0-9_-]+:.*##/ {printf "  make %-10s %s\n", $$1, $$2}' $(MAKEFILE_LIST)

view: ## preview widget (planar)
	@if command -v nix >/dev/null 2>&1 && [ -f flake.nix ]; then \
	  nix run .#view; \
	else \
	  plasmoidviewer -a package -f planar; \
	fi

view-h: ## preview widget (horizontal)
	@if command -v nix >/dev/null 2>&1 && [ -f flake.nix ]; then \
	  nix run .#view -- horizontal; \
	else \
	  plasmoidviewer -a package -f horizontal; \
	fi

install: ## install test copy to local Plasma session
	@./test_install.sh

pack: ## build .plasmoid archive
	@if command -v nix >/dev/null 2>&1 && [ -f flake.nix ]; then \
	  nix run .#pack; \
	else \
	  ver=$$(grep -oE '"Version":[[:space:]]*"[^"]+"' package/metadata.json | head -1 | sed -E 's/.*"([^"]+)"$$/\1/'); \
	  name=$$(basename "$$PWD"); \
	  out="$$PWD/$$name-$$ver.plasmoid"; \
	  rm -f "$$out"; \
	  (cd package && zip -r "$$out" . -x '*.swp' '*~'); \
	  echo "wrote $$out"; \
	fi

translations: ## compile po/*.po into the package (needs gettext)
	@id=$$(grep -oE '"Id":[[:space:]]*"[^"]+"' package/metadata.json | sed -E 's/.*"([^"]+)"$$/\1/'); \
	for po in po/*.po; do \
	  dir="package/contents/locale/$$(basename "$$po" .po)/LC_MESSAGES"; \
	  mkdir -p "$$dir"; \
	  msgfmt --check -o "$$dir/plasma_applet_$$id.mo" "$$po" || exit 1; \
	done

tag: ## open a release PR (bump version); merging it tags + publishes
	@./tag.sh