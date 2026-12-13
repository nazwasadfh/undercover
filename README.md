# undercover

Jedna komenda zmienia sesję Hyprland w coś, co z daleka wygląda jak Windows 10.
Druga przywraca wszystko, tak jak `kali-undercover` w Kali Linux.

```
undercover          # włącz albo wyłącz
undercover on
undercover off
undercover status
```

Działa na **Arch** i na **Artix** (dinit, OpenRC, runit, s6). Nie korzysta z
żadnego menedżera usług: wszystko dzieje się w sesji użytkownika. Menu
zasilania używa `loginctl`, które jest i w systemd, i w elogind.

## Co się zmienia

| Element | Jak |
| --- | --- |
Cały pulpit rysuje własna powłoka w Quickshellu (`/usr/share/undercover/shell`),
uruchamiana jako `qs -p`, więc nie dotyka Twoich configów Quickshella.

| Element | Jak |
| --- | --- |
| Pasek zadań | Start, pole „Type here to search”, Task View, przypięte i otwarte aplikacje (podkreślenie, podgląd okien na żywo po najechaniu, lista skoków pod prawym przyciskiem, środkowy klik otwiera nowe okno), zasobnik z ukrytymi ikonami, sieć, głośność (kółko myszy), bateria, układ klawiatury (np. POL/PL), zegar z datą, Centrum akcji z licznikiem, pasek „pokaż pulpit” |
| Menu Start | szyna z ikonami (rozwija się z podpisami), lista A–Z z nagłówkami liter i siatką alfabetu, kafelki „Productivity” i „Explore” z kafelkiem kalendarza na żywo, menu zasilania (Sleep, Shut down, Restart) i konta (Lock). Otwiera je też samo stuknięcie klawisza Windows |
| Wyszukiwanie | panel jak w Windows 10: karty All/Apps/Documents/Web, „Best match”, szczegóły z akcjami aplikacji, „Search the web” (Bing) |
| Centrum akcji | powiadomienia pogrupowane według aplikacji, szybkie akcje (sieć, Bluetooth, tryb skupienia, światło nocne, wycinek ekranu, oszczędzanie baterii...), jasność |
| Wysuwane panele | kalendarz z zegarem, głośność, sieć (lista Wi-Fi z łączeniem), bateria |
| Powiadomienia | własny serwer powiadomień z dymkami Windows 10 w prawym dolnym rogu |
| Task View | podglądy wszystkich okien na żywo |
| Hasło administratora | okno „Kontrola konta użytkownika” jako agent polkit |
| Układ okien | okna pływają i nachodzą na siebie, każde ma własny rozmiar i miejsce, jak zostawiłby je człowiek (bez stałej siatki ani równych odstępów); nowe okna też. Okna, które już pływały (dialogi, Twoje reguły), zostają nietknięte. `undercover off` z powrotem je kafelkuje |
| Jeden pulpit | Windows nie ma obszarów roboczych, więc wszystkie okna przychodzą na obszar otwarty w chwili włączenia. Kliknięcie na pasku zadań przenosi okno do Ciebie zamiast przełączać obszar; nowe okna wysłane regułami gdzie indziej też trafiają tutaj; przełączenie obszaru (skrótem albo przez aplikację proszącą o fokus) zabiera jego okna na ten pulpit. Okna z obszarów specjalnych (scratchpady) przychodzą po kliknięciu. `undercover off` odsyła każde okno tam, skąd przyszło |
| Okna | biały pasek tytułu z ─ □ ✕ (wtyczka hyprbars, jeśli jest zainstalowana), brak przerw, kwadratowe rogi, ramka 1 px #0078D7, cień, bez rozmycia i animacji; efekty wtyczek borders-plus-plus i dynamic-cursors są wyłączane na ten czas |
| Kursor | dołączony motyw `undercover-cursors` w stylu Windows (albo zainstalowany motyw typu `Windows-10`/`We10X`) |
| Tapeta | `share/undercover/wallpaper/wallpaper.jpg`, jeśli jest; bez niej własna grafika w stylu tapety Windows 10. Na pulpicie ikona Kosza |

## Czego nie rusza

**Żadnych Twoich plików konfiguracyjnych.** Nie zmienia `hyprland.conf`/`hyprland.lua`,
`gsettings`/dconf, configów Quickshella ani niczego innego.

- Opcje Hyprlanda są zmieniane tylko w działającej sesji. W trybie Lua
  (Hyprland ≥ 0.55) idą przez `hyprctl eval`: poprzednie wartości są
  zapamiętywane w pamięci Hyprlanda i odtwarzane przy `undercover off`. Dodany
  skrót klawisza Windows jest usuwany przez jego własny uchwyt, więc Twoje
  skróty na SUPER zostają. W klasycznym configu (hyprlang) zmiany idą przez
  `hyprctl keyword`, a `undercover off` robi `hyprctl reload config-only`.
- Wtyczka hyprbars jest ładowana przez `hyprctl plugin load` tylko na czas
  działania i wyładowywana przy `off`. Jeśli masz ją już włączoną, undercover
  zostawia Twoje paski tytułu.
- Okna zminimalizowane z paska zadań trafiają na specjalny obszar roboczy
  `special:uc_min`, a `undercover off` przenosi je z powrotem.
- Stan trzymany jest w `$XDG_RUNTIME_DIR/undercover/` (tmpfs), więc znika po wylogowaniu.

## Co się dzieje z obecnym paskiem (Quickshell itp.)

`undercover on` szuka procesów, które rysują warstwy na ekranie (`hyprctl layers`):
Quickshell, inny Waybar, ags, eww, hyprpaper, swww i podobne. Do tego dochodzą
demony powiadomień (mako, dunst, swaync, fnott). Dla każdego zapisuje polecenie,
katalog roboczy i środowisko z `/proc`, a potem go zatrzymuje.
`undercover off` uruchamia je ponownie z tymi samymi danymi. Na przykład
`qs -c ~/.config/quickshell/…` wraca dokładnie tak, jak go uruchomił Hyprland.

Procesów uruchomionych jako usługi (`systemd --user`, dinit, runit, s6)
undercover nie zabija, bo menedżer mógłby uruchomić je drugi raz. Wypisuje
wtedy komunikat i zostawia je w spokoju. Za usługę uznaje proces, którego
rodzicem jest menedżer usług, a w systemd dodatkowo tylko taki, który ma
własną cgroupę `*.service`. Osierocone procesy przejęte przez `systemd --user`
albo przez init (dinit/runit jako PID 1 na Artix) nie są usługami. Nie są nimi
też procesy przywrócone przez `undercover off`.

## Instalacja

```
git clone <repo> undercover && cd undercover
makepkg -si
```

Bez pakietu: `make && sudo make install` (albo `make PREFIX=$HOME/.local install`).
Można też uruchomić prosto z katalogu repozytorium: `./bin/undercover`.

Zależności: `hyprland quickshell jq procps-ng util-linux xdg-utils`; do budowy
`librsvg` i `python`. Opcjonalnie: `ttf-selawik` z AUR (otwarty odpowiednik
czcionki Segoe UI), hyprbars z `hyprland-plugins` (przez `hyprpm`), `networkmanager`,
`brightnessctl`, `grim` + `slurp` + `wl-clipboard`, `hyprsunset`,
`power-profiles-daemon`, `pavucontrol` oraz `elogind` na Artix.

## Skrót klawiszowy

undercover celowo nie dopisuje niczego do Twojego configu. Jeśli chcesz mieć
skrót, dodaj go sam.

Hyprland z configiem Lua:

```lua
hl.bind("SUPER + CTRL + U", hl.dsp.exec_cmd("undercover"))
```

Klasyczny `hyprland.conf`:

```
bind = SUPER CTRL, U, exec, undercover
```

Jest też wpis „Undercover” w menu aplikacji. Inne polecenia, przydatne do
własnych skrótów: `undercover start-menu`, `undercover search`, `undercover action-center`.

## Ustawienia

Wszystko jest opcjonalne. Skopiuj `/usr/share/doc/undercover/undercover.conf.example`
do `~/.config/undercover/undercover.conf`. Można tam ustawić m.in.: procesy, których
nie ukrywać (`UNDERCOVER_KEEP`), własną tapetę, motywy, wyłączenie klawisza
Windows albo pasków tytułu, przypięte aplikacje i kafelki menu Start.

## Ograniczenia

- Bez wtyczki hyprbars okna nie mają paska tytułu.
- Nie ma ekranu blokady w stylu Windows: „Lock” uruchamia `loginctl lock-session`,
  czyli Twój zwykły hyprlock.
- Jeśli Twój Quickshell jest usługą, a nie zwykłym procesem, zostaje włączony
  i zajmuje serwer powiadomień oraz agenta polkit. Wtedy dymki i okno UAC
  undercover nie działają.
- Już otwarte aplikacje GTK/Qt zachowują swój motyw. Motyw `GTK_THEME` dostają
  tylko aplikacje uruchomione z menu Start, i tylko jeśli taki motyw jest zainstalowany.
- Skrót klawisza Windows w configu hyprlang: przy `off` config jest przeładowywany
  w całości, więc ponownie wykonają się linie `exec=` (nie `exec-once=`).

## Licencja

MIT. Ikony, kursory i zapasowa tapeta (`undercover.svg`) to własne rysunki z tego
repozytorium. `wallpaper.jpg` to tapeta Windows 10 firmy Microsoft: nie jest objęta
licencją MIT i nie należy jej publikować razem z repozytorium.
