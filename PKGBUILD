# Build from this checkout: makepkg -si
# Works on Arch and on Artix (any init): the package has no service files.
pkgname=undercover
pkgver=0.4.0.r19.gf1f3ffb.d20261214001132
pkgrel=1
pkgdesc="Make a Hyprland session look like Windows 10, 11, macOS or an operations console, and back again"
arch=('any')
license=('MIT')
depends=('bash' 'hyprland' 'quickshell' 'jq' 'procps-ng' 'util-linux' 'coreutils' 'gawk' 'xdg-utils')
makedepends=('librsvg' 'python' 'git' 'patch')
optdepends=(
	'ttf-selawik: the open font closest to Segoe UI'
	'hyprland-plugins: hyprbars for Windows title bars (install it with hyprpm)'
	'pavucontrol: opens from the volume flyout'
	'networkmanager: Wi-Fi list in the network flyout'
	'brightnessctl: brightness slider in the Action Center / Quick Settings'
	'grim: Screen snip'
	'slurp: Screen snip'
	'wl-clipboard: Screen snip and the Spotlight calculator copy to the clipboard'
	'hyprsunset: Night light'
	'power-profiles-daemon: Battery saver / Energy saver'
	'elogind: power menu on non-systemd systems (Artix)'
)
# MacShell draws --macos (MIT; the commit undercover was tested with)
source=("macshell::git+https://github.com/0-ss/MacShell#commit=a4144b3db29f9c075545524efc268e6f66e77ba5")
sha256sums=('SKIP')

# Every change gives a new version, so makepkg never reuses an old package:
# 0.3.0.r<commits>.g<hash>, plus .d<timestamp> when there are uncommitted changes.
pkgver() {
	cd "$startdir"
	local base=0.4.0 ver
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
	make -C "$startdir" DESTDIR="$pkgdir" PREFIX=/usr MACSHELL_SRC="$srcdir/macshell" install
}
