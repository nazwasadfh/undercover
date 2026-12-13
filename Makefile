PREFIX  ?= /usr
DESTDIR ?=
BINDIR   = $(PREFIX)/bin
DATADIR  = $(PREFIX)/share/undercover
ICONDIR  = $(PREFIX)/share/icons
APPDIR   = $(PREFIX)/share/applications
DOCDIR   = $(PREFIX)/share/doc/undercover
LICDIR   = $(PREFIX)/share/licenses/undercover

# each profile's wallpaper drawing, as PNG (wallpapers/PROFILE.jpg wins when present)
WALLPAPERS = share/undercover/wallpaper/win10.png share/undercover/wallpaper/win11.png share/undercover/wallpaper/macos.png
CURSORS   = build/undercover-cursors
MACCURSORS = build/undercover-mac-cursors

# MacShell (github.com/0-ss/MacShell, MIT) draws --macos when it is present:
# `make macshell` fetches the tested commit; `make install` ships it if found
MACSHELL_URL    = https://github.com/0-ss/MacShell
MACSHELL_COMMIT = a4144b3db29f9c075545524efc268e6f66e77ba5
MACSHELL_SRC   ?= build/macshell

.PHONY: all install uninstall check clean icons macshell

all: $(WALLPAPERS) $(CURSORS)

share/undercover/wallpaper/%.png: share/undercover/wallpaper/%.svg
	rsvg-convert -w 3840 -h 2160 -o $@ $<

$(CURSORS): tools/make-cursors.py
	python3 tools/make-cursors.py build

# the shell icons and the Windows 11 and macOS drawings are committed;
# regenerate them after editing the scripts
icons:
	python3 tools/make-icons.py share/undercover/shell/icons
	python3 tools/make-bloom.py share/undercover/wallpaper/win11.svg
	python3 tools/make-waves.py share/undercover/wallpaper/macos.svg

macshell:
	@if [ ! -d "$(MACSHELL_SRC)/.git" ]; then git clone -q "$(MACSHELL_URL)" "$(MACSHELL_SRC)"; fi
	git -C "$(MACSHELL_SRC)" fetch -q origin "$(MACSHELL_COMMIT)" 2>/dev/null || true
	git -C "$(MACSHELL_SRC)" -c advice.detachedHead=false checkout -q -f "$(MACSHELL_COMMIT)"
	@# undercover's fixes on top (patches/macshell), applied afresh every time
	git -C "$(MACSHELL_SRC)" reset -q --hard "$(MACSHELL_COMMIT)"
	for p in patches/macshell/*.patch; do \
		git -C "$(MACSHELL_SRC)" apply --directory=MacShell "$(CURDIR)/$$p" || exit 1; \
	done

install: all
	install -Dm755 bin/undercover "$(DESTDIR)$(BINDIR)/undercover"
	install -Dm644 -t "$(DESTDIR)$(DATADIR)/hypr" share/undercover/hypr/*
	install -Dm644 -t "$(DESTDIR)$(DATADIR)/shell" share/undercover/shell/*.qml
	install -Dm644 -t "$(DESTDIR)$(DATADIR)/shell/icons" share/undercover/shell/icons/*.svg
	install -Dm644 -t "$(DESTDIR)$(DATADIR)/shell/icons/dark" share/undercover/shell/icons/dark/*.svg
	install -Dm644 -t "$(DESTDIR)$(DATADIR)/wallpaper" share/undercover/wallpaper/*
	@# the Windows wallpapers are not in git: install them only if the user added them
	for f in wallpapers/win10.jpg wallpapers/win10.png wallpapers/win11.jpg wallpapers/win11.png; do \
		if [ -f "$$f" ]; then install -Dm644 -t "$(DESTDIR)$(DATADIR)/wallpaper" "$$f" || exit 1; fi; \
	done
	install -Dm644 -t "$(DESTDIR)$(ICONDIR)/undercover-cursors" $(CURSORS)/index.theme
	install -Dm644 -t "$(DESTDIR)$(ICONDIR)/undercover-cursors/cursors" $(CURSORS)/cursors/*
	install -Dm644 -t "$(DESTDIR)$(ICONDIR)/undercover-mac-cursors" $(MACCURSORS)/index.theme
	install -Dm644 -t "$(DESTDIR)$(ICONDIR)/undercover-mac-cursors/cursors" $(MACCURSORS)/cursors/*
	install -Dm644 undercover.desktop "$(DESTDIR)$(APPDIR)/undercover.desktop"
	install -Dm644 -t "$(DESTDIR)$(DOCDIR)" README.md undercover.conf.example
	install -Dm644 LICENSE "$(DESTDIR)$(LICDIR)/LICENSE"
	@if [ -f "$(MACSHELL_SRC)/MacShell/shell.qml" ]; then \
		echo "installing MacShell from $(MACSHELL_SRC)"; \
		mkdir -p "$(DESTDIR)$(DATADIR)/macshell" && \
		cp -r "$(MACSHELL_SRC)/MacShell/." "$(DESTDIR)$(DATADIR)/macshell/" && \
		rm -f "$(DESTDIR)$(DATADIR)/macshell/.gitkeep" && \
		for p in patches/macshell/*.patch; do \
			if patch -d "$(DESTDIR)$(DATADIR)/macshell" -p1 -R --dry-run -s -f <"$$p" >/dev/null 2>&1; then continue; fi; \
			patch -d "$(DESTDIR)$(DATADIR)/macshell" -p1 -s -f --no-backup-if-mismatch <"$$p" || exit 1; \
		done && \
		install -Dm644 "$(MACSHELL_SRC)/LICENSE" "$(DESTDIR)$(LICDIR)/MacShell-LICENSE" || exit 1; \
	fi
	@# MacShell's font (Open Runde, SIL OFL), for the title bars Hyprland draws
	@if ls "$(MACSHELL_SRC)"/MacShell/assets/fonts/*.otf >/dev/null 2>&1; then \
		install -Dm644 -t "$(DESTDIR)$(PREFIX)/share/fonts/undercover" "$(MACSHELL_SRC)"/MacShell/assets/fonts/*.otf || exit 1; \
	fi

uninstall:
	rm -f "$(DESTDIR)$(BINDIR)/undercover" "$(DESTDIR)$(APPDIR)/undercover.desktop"
	rm -rf "$(DESTDIR)$(DATADIR)" "$(DESTDIR)$(DOCDIR)" "$(DESTDIR)$(LICDIR)" \
		"$(DESTDIR)$(ICONDIR)/undercover-cursors" "$(DESTDIR)$(ICONDIR)/undercover-mac-cursors" \
		"$(DESTDIR)$(PREFIX)/share/fonts/undercover"

check:
	bash -n bin/undercover
	@if command -v shellcheck >/dev/null; then shellcheck bin/undercover; fi
	@if command -v luac >/dev/null; then \
		d=$$(mktemp -d) && \
		sed 's/@START_KEY@/true/; s/@START_CMD@/"x"/; s/@WSRULE@/nil/; s/@PROFILE@/"win11"/; s/@MACSHELL@/{ binds = { { "a", "b" } } }/; s/@DARK@/true/g; s/@ANIMS@/{ { leaf = "windowsIn", enabled = true, speed = 3, curve = "spring:easy", style = "" } }/' share/undercover/hypr/on.lua >"$$d/on.lua" && \
		sed 's/@FONT@/"x"/; s/@PROFILE@/"win11"/; s/@MINWS@/"special:uc_min"/; s/@DARK@/false/' share/undercover/hypr/titlebars.lua >"$$d/tb.lua" && \
		luac -o /dev/null -p "$$d/on.lua" "$$d/tb.lua" share/undercover/hypr/off.lua; \
		rc=$$?; rm -f "$$d"/*.lua; rmdir "$$d"; exit $$rc; fi

clean:
	rm -f $(WALLPAPERS)
	rm -rf build
