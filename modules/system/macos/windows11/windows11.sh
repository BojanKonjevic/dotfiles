set -euo pipefail
recipe=$1
shift
cache="$HOME/Library/Caches/windows11"
media="$cache/WindowsSetup.iso"
guest="$cache/utm-guest-tools.iso"

case ${1:-} in
prepare | install) ;;
*)
  echo 'Usage: windows11 prepare | windows11 install /path/to/windows-arm64.iso [name]' >&2
  exit 2
  ;;
esac

mkdir -p "$cache"
work=$(mktemp -d "$cache/work.XXXXXXXX")
trap 'rm -r "$work"' EXIT
mkdir "$work/media"
cp "$recipe"/{Autounattend.xml,bootstrap.ps1,start-pins.json} "$work/media/"
/usr/bin/hdiutil makehybrid -iso -joliet -default-volume-name WIN11SETUP \
  -o "$work/setup.iso" "$work/media"
mv -f "$work/setup.iso" "$media"
echo "$media"
[[ $1 == install ]] || exit 0

iso=${2:?Supply the official English Windows 11 ARM64 ISO path}
name=${3:-Windows 11}
[[ $iso == /* && -f $iso ]] || {
  echo 'Supply an existing absolute ISO path' >&2
  exit 2
}
shasum -a 256 -c <<<"$(cat "$recipe/windows.sha256")  $iso"
if [[ ! -f $guest ]]; then
  curl -fL --retry 2 https://getutm.app/downloads/utm-guest-tools-latest.iso -o "$work/guest.iso"
  shasum -a 256 -c <<<"$(cat "$recipe/guest-tools.sha256")  $work/guest.iso"
  mv "$work/guest.iso" "$guest"
fi
shasum -a 256 -c <<<"$(cat "$recipe/guest-tools.sha256")  $guest"
share="$HOME/WindowsShare"
mkdir -p "$share"
/usr/bin/osascript "$recipe/create.applescript" "$name" "$iso" "$guest" "$media" "$share"
