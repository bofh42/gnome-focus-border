# SPDX-License-Identifier: GPL-2.0-or-later
# Copyright (C) 2026-present Peter Tuschy (foss@bofh42.de)

UUID    := gnome-focus-border@bofh42.github.com
CSS     := gnome-focus-border.css
IMPORT  := @import url("$(CSS)");
DATA    := $(or $(XDG_DATA_HOME),$(HOME)/.local/share)
CONF    := $(or $(XDG_CONFIG_HOME),$(HOME)/.config)
EXT_DIR := $(DATA)/gnome-shell/extensions/$(UUID)
FP_FILE := $(DATA)/flatpak/overrides/global

# Which parts were asked for: the questions only name files of these parts
WANT_EXT := $(filter %install %install-extension,$(MAKECMDGOALS))
WANT_CSS := $(filter %install %install-css,$(MAKECMDGOALS))
WANT_FP  := $(filter %install %install-flatpak,$(MAKECMDGOALS))

# $(call ask,question): goes on only after y, or with YES=1
ask = if [ "$(YES)" != 1 ]; then \
		[ -t 0 ] || { echo "No terminal to ask, use YES=1. Nothing changed." >&2; exit 1; }; \
		printf '%s [y/N] ' "$(1)"; read -r a; \
		case "$$a" in [yY]|[yY][eE][sS]) ;; *) echo "Stopped, nothing changed."; exit 1 ;; esac; \
	fi

.NOTPARALLEL:
.PHONY: help install uninstall check-user confirm-overwrite confirm-delete \
	install-extension install-css install-flatpak \
	uninstall-extension uninstall-css uninstall-flatpak

help:
	@echo "make install              border + title colours + flatpak access (all three below)"
	@echo "make install-extension    only the border (GNOME Shell extension)"
	@echo "make install-css          only the title colours (GTK 3 + 4)"
	@echo "make install-flatpak      let flatpak apps read the title colours"
	@echo "make uninstall            undo everything, uninstall-<part> works too"
	@echo "Asks before it changes existing files or deletes anything, YES=1 answers yes."

install: install-extension install-css install-flatpak
	@echo "Done. Log out and in again, GNOME only finds new extensions at login."

uninstall: uninstall-extension uninstall-css uninstall-flatpak
	@echo "Done. Restart open apps to get their normal title colours back."

check-user:
	@[ "$$(id -u)" -ne 0 ] || { echo "Run this as your desktop user, not as root." >&2; exit 1; }

# Install never changes an existing file without asking. Same content = no question
confirm-overwrite: check-user
	@n=0; \
	warn() { [ $$n -eq 1 ] || echo "WARNING: existing files will be changed:"; n=1; echo "  $$1"; }; \
	check() { [ ! -e "$$2" ] || cmp -s "$$1" "$$2" || warn "overwrite, content differs: $$2"; }; \
	if [ -n "$(WANT_EXT)" ]; then \
		for f in extension.js metadata.json; do check "extension/$$f" "$(EXT_DIR)/$$f"; done; \
	fi; \
	if [ -n "$(WANT_CSS)" ]; then \
		for v in 3 4; do \
			d="$(CONF)/gtk-$$v.0"; check "gtk/$(CSS)" "$$d/$(CSS)"; \
			[ ! -s "$$d/gtk.css" ] || grep -qxF '$(IMPORT)' "$$d/gtk.css" || \
				warn "add one @import line at the top: $$d/gtk.css"; \
		done; \
	fi; \
	[ $$n -eq 0 ] || { $(call ask,Go on?); }

confirm-delete: check-user
	@n=0; \
	item() { [ $$n -eq 1 ] || echo "This will be removed:"; n=1; echo "  $$1"; }; \
	if [ -n "$(WANT_EXT)" ] && [ -d "$(EXT_DIR)" ]; then \
		item "$(EXT_DIR)/"; \
		for f in extension.js metadata.json; do \
			cmp -s "extension/$$f" "$(EXT_DIR)/$$f" || echo "    $$f differs from this repo, maybe your own edit"; \
		done; \
	fi; \
	if [ -n "$(WANT_CSS)" ]; then for v in 3 4; do \
		d="$(CONF)/gtk-$$v.0"; \
		if [ -e "$$d/$(CSS)" ]; then \
			item "$$d/$(CSS)"; \
			cmp -s "gtk/$(CSS)" "$$d/$(CSS)" || echo "    differs from this repo, maybe your own edit"; \
		fi; \
		! grep -qsxF '$(IMPORT)' "$$d/gtk.css" || item "the @import line in $$d/gtk.css"; \
	done; fi; \
	if [ -n "$(WANT_FP)" ] && grep -qs 'xdg-config/gtk-[34]\.0:ro;' "$(FP_FILE)"; then \
		item "flatpak access to $(CONF)/gtk-3.0 and gtk-4.0"; \
	fi; \
	[ $$n -eq 0 ] || { $(call ask,Remove?); }

# The running shell does not know a new extension yet, so add it to the settings for the next login
install-extension: confirm-overwrite
	install -Dm644 -t "$(EXT_DIR)" extension/extension.js extension/metadata.json
	@gnome-extensions enable $(UUID) 2>/dev/null || { \
		cur=$$(gsettings get org.gnome.shell enabled-extensions) || exit 1; \
		case "$$cur" in \
			*"'$(UUID)'"*) exit 0 ;; \
			*"[]") new="['$(UUID)']" ;; \
			*) new="$${cur%]}, '$(UUID)']" ;; \
		esac; \
		gsettings set org.gnome.shell enabled-extensions "$$new"; }

uninstall-extension: confirm-delete
	@gnome-extensions disable $(UUID) 2>/dev/null || true
	@for key in enabled-extensions disabled-extensions; do \
		cur=$$(gsettings get org.gnome.shell $$key) || continue; \
		new=$$(printf '%s' "$$cur" | sed "s/, '$(UUID)'//; s/'$(UUID)', //; s/'$(UUID)'//"); \
		[ "$$cur" = "$$new" ] || gsettings set org.gnome.shell $$key "$$new"; \
	done
	rm -rf "$(EXT_DIR)"

# An existing gtk.css stays: it only gets one @import line at the top
install-css: confirm-overwrite
	@for v in 3 4; do \
		d="$(CONF)/gtk-$$v.0"; f="$$d/gtk.css"; \
		echo "install $$d/$(CSS)"; \
		install -Dm644 gtk/$(CSS) "$$d/$(CSS)" && touch "$$f" || exit 1; \
		grep -qxF '$(IMPORT)' "$$f" && continue; \
		old=$$(cat "$$f"; echo x) && printf '%s\n%s' '$(IMPORT)' "$${old%x}" > "$$f" || exit 1; \
	done

uninstall-css: confirm-delete
	@for v in 3 4; do \
		d="$(CONF)/gtk-$$v.0"; f="$$d/gtk.css"; \
		echo "remove $$d/$(CSS)"; \
		rm -f "$$d/$(CSS)"; \
		[ -f "$$f" ] || continue; \
		sed -i --follow-symlinks '\|^$(IMPORT)$$|d' "$$f"; \
		[ -s "$$f" ] || rm -f "$$f"; \
	done

# Flatpak apps cannot see ~/.config/gtk-*, give them read-only access
install-flatpak: check-user
	@command -v flatpak >/dev/null || { echo "flatpak not found, skipped"; exit 0; }; \
	for v in 3 4; do \
		grep -qs "xdg-config/gtk-$$v\.0" "$(FP_FILE)" && continue; \
		echo "flatpak override gtk-$$v.0"; \
		flatpak override --user --filesystem=xdg-config/gtk-$$v.0:ro || exit 1; \
	done

# "flatpak override" can only reset everything, so take out just our two entries
uninstall-flatpak: confirm-delete
	@[ -f "$(FP_FILE)" ] || exit 0; \
	echo "remove flatpak override"; \
	sed -i -e '/^filesystems=/s|xdg-config/gtk-[34]\.0:ro;||g' -e '/^filesystems=$$/d' "$(FP_FILE)"; \
	grep -qvE '^(\[Context\])?$$' "$(FP_FILE)" || rm -f "$(FP_FILE)"
