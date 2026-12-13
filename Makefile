PREFIX  ?= /usr
DESTDIR ?=
BINDIR   = $(PREFIX)/bin
DATADIR  = $(PREFIX)/share/undercover
ICONDIR  = $(PREFIX)/share/icons
APPDIR   = $(PREFIX)/share/applications
DOCDIR   = $(PREFIX)/share/doc/undercover
LICDIR   = $(PREFIX)/share/licenses/undercover

WALLPAPER = share/undercover/wallpaper/undercover.png
CURSORS   = build/undercover-cursors

.PHONY: all install uninstall check clean icons

all: $(WALLPAPER) $(CURSORS)

$(WALLPAPER): share/undercover/wallpaper/undercover.svg
	rsvg-convert -w 1920 -h 1080 -o $@ $<

$(CURSORS): tools/make-cursors.py
	python3 tools/make-cursors.py build

# the shell icons are committed; regenerate them after editing the script
icons:
	python3 tools/make-icons.py

install: all
	install -Dm755 bin/undercover "$(DESTDIR)$(BINDIR)/undercover"
	install -Dm644 -t "$(DESTDIR)$(DATADIR)/hypr" share/undercover/hypr/*
	install -Dm644 -t "$(DESTDIR)$(DATADIR)/shell" share/undercover/shell/*.qml
	install -Dm644 -t "$(DESTDIR)$(DATADIR)/shell/icons" share/undercover/shell/icons/*
	install -Dm644 -t "$(DESTDIR)$(DATADIR)/wallpaper" share/undercover/wallpaper/*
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
		sed 's/@START_KEY@/true/; s/@START_CMD@/"x"/; s/@WSRULE@/nil/' share/undercover/hypr/on.lua >"$$d/on.lua" && \
		sed 's/@FONT@/"x"/' share/undercover/hypr/titlebars.lua >"$$d/tb.lua" && \
		luac -o /dev/null -p "$$d/on.lua" "$$d/tb.lua" share/undercover/hypr/off.lua; \
		rc=$$?; rm -f "$$d"/*.lua; rmdir "$$d"; exit $$rc; fi

clean:
	rm -f $(WALLPAPER)
	rm -rf build
