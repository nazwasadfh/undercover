PREFIX  ?= /usr
DESTDIR ?=
BINDIR   = $(PREFIX)/bin
DATADIR  = $(PREFIX)/share/undercover
ICONDIR  = $(PREFIX)/share/icons
APPDIR   = $(PREFIX)/share/applications
DOCDIR   = $(PREFIX)/share/doc/undercover
LICDIR   = $(PREFIX)/share/licenses/undercover

# each profile's wallpaper drawing, as PNG (wallpapers/PROFILE.jpg wins when present)
WALLPAPERS = share/undercover/wallpaper/win10.png share/undercover/wallpaper/win11.png
CURSORS   = build/undercover-cursors

.PHONY: all install uninstall check clean icons

all: $(WALLPAPERS) $(CURSORS)

share/undercover/wallpaper/%.png: share/undercover/wallpaper/%.svg
	rsvg-convert -w 3840 -h 2160 -o $@ $<

$(CURSORS): tools/make-cursors.py
	python3 tools/make-cursors.py build

# the shell icons and the Windows 11 drawing are committed; regenerate them
# after editing the scripts
icons:
	python3 tools/make-icons.py share/undercover/shell/icons
	python3 tools/make-bloom.py share/undercover/wallpaper/win11.svg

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
	install -Dm644 undercover.desktop "$(DESTDIR)$(APPDIR)/undercover.desktop"
	install -Dm644 -t "$(DESTDIR)$(DOCDIR)" README.md undercover.conf.example
	install -Dm644 LICENSE "$(DESTDIR)$(LICDIR)/LICENSE"

uninstall:
	rm -f "$(DESTDIR)$(BINDIR)/undercover" "$(DESTDIR)$(APPDIR)/undercover.desktop"
	rm -rf "$(DESTDIR)$(DATADIR)" "$(DESTDIR)$(DOCDIR)" "$(DESTDIR)$(LICDIR)" \
		"$(DESTDIR)$(ICONDIR)/undercover-cursors"

check:
	bash -n bin/undercover
	@if command -v shellcheck >/dev/null; then shellcheck bin/undercover; fi
	@if command -v luac >/dev/null; then \
		d=$$(mktemp -d) && \
		sed 's/@START_KEY@/true/; s/@START_CMD@/"x"/; s/@WSRULE@/nil/; s/@PROFILE@/"win11"/' share/undercover/hypr/on.lua >"$$d/on.lua" && \
		sed 's/@FONT@/"x"/; s/@PROFILE@/"win11"/' share/undercover/hypr/titlebars.lua >"$$d/tb.lua" && \
		luac -o /dev/null -p "$$d/on.lua" "$$d/tb.lua" share/undercover/hypr/off.lua; \
		rc=$$?; rm -f "$$d"/*.lua; rmdir "$$d"; exit $$rc; fi

clean:
	rm -f $(WALLPAPERS)
	rm -rf build
