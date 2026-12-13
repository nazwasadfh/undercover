# Build from this checkout: makepkg -si
# Works on Arch and on Artix (any init): the package has no service files.
pkgname=undercover
pkgver=0.3.0.r10.gfe2faba.d20261213184525
pkgrel=1
pkgdesc="Make a Hyprland session look like Windows 10 or 11, and back again"
arch=('any')
license=('MIT')
depends=('bash' 'hyprland' 'quickshell' 'jq' 'procps-ng' 'util-linux' 'coreutils' 'gawk' 'xdg-utils')
makedepends=('librsvg' 'python')
optdepends=(
	'ttf-selawik: the open font closest to Segoe UI'
	'hyprland-plugins: hyprbars for Windows title bars (install it with hyprpm)'
	'pavucontrol: opens from the volume flyout'
	'networkmanager: Wi-Fi list in the network flyout'
	'brightnessctl: brightness slider in the Action Center / Quick Settings'
	'grim: Screen snip'
	'slurp: Screen snip'
	'wl-clipboard: Screen snip copies to the clipboard'
	'hyprsunset: Night light'
	'power-profiles-daemon: Battery saver / Energy saver'
	'elogind: power menu on non-systemd systems (Artix)'
)
source=()

# Every change gives a new version, so makepkg never reuses an old package:
# 0.3.0.r<commits>.g<hash>, plus .d<timestamp> when there are uncommitted changes.
pkgver() {
	cd "$startdir"
	local base=0.3.0 ver
	if git rev-parse -q --verify HEAD >/dev/null 2>&1; then
		ver="$base.r$(git rev-list --count HEAD).g$(git rev-parse --short HEAD)"
	else
		ver="$base.r0"
	fi
	if [[ -n $(git status --porcelain 2>/dev/null) ]]; then
		ver+=".d$(date +%Y%m%d%H%M%S)"
	fi
	printf '%s\n' "$ver"
}

build() {
	make -C "$startdir" all
}

check() {
	bash -n "$startdir/bin/undercover"
}

package() {
	make -C "$startdir" DESTDIR="$pkgdir" PREFIX=/usr install
}
