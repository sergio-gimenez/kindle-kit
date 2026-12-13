#!/usr/bin/env bash
# Build a ready-to-copy KOReader kit for one person.
#
#   ./build.sh <persona>          uses site.env + personas/<persona>.env
#
# Output: out/<persona>/  — copy its contents to the root of the Kindle's USB drive
#         (or, for TARGET=android, the koreader/ folder to the phone's internal storage).
set -euo pipefail
cd "$(dirname "$0")"

persona=${1:?usage: ./build.sh <persona>}
penv=personas/$persona.env
[[ -f site.env ]] || { echo "missing site.env (copy site.example.env)"; exit 1; }
[[ -f $penv ]] || { echo "missing $penv (copy personas/example.env)"; exit 1; }

# shellcheck source=/dev/null
source versions.env
TARGET=$(sed -n 's/^TARGET=//p' "$penv" | tr -d '"'); TARGET=${TARGET:-kindlehf}
case $TARGET in kindlehf|kindlepw2|android) ;; *) echo "unknown TARGET=$TARGET"; exit 1;; esac

cache=.cache; out=out/$persona
mkdir -p "$cache"

# fetch <repo> <tag> <asset> [pinned sha256]
# Verifies against the digest GitHub publishes for the asset, and the pinned one if given.
fetch() {
    local repo=$1 tag=$2 asset=$3 pinned=${4:-} file=$cache/$3
    if [[ ! -f $file ]]; then
        echo "download $repo $tag $asset"
        curl -fsSL -o "$file.part" "https://github.com/$repo/releases/download/$tag/$asset"
        mv "$file.part" "$file"
    fi
    local got published
    got=$(sha256sum "$file" | cut -d' ' -f1)
    published=$(curl -fsSL "https://api.github.com/repos/$repo/releases/tags/$tag" \
        | python3 -I -c "import json,sys; a=[x for x in json.load(sys.stdin)['assets'] if x['name']=='$asset']; print((a[0].get('digest') or '').removeprefix('sha256:') if a else '')")
    if [[ -n $published && $got != "$published" ]]; then
        echo "sha256 mismatch for $asset (GitHub says $published, got $got)"; rm -f "$file"; exit 1
    fi
    if [[ -n $pinned && $got != "$pinned" ]]; then
        echo "sha256 mismatch for $asset (pinned $pinned, got $got)"; rm -f "$file"; exit 1
    fi
    echo "ok $asset ${published:+(GitHub digest)}${pinned:+ (pinned)}"
}

fetch "$SIMPLEUI_REPO" "$SIMPLEUI_VERSION" simpleui.koplugin.zip "$SIMPLEUI_SHA256"
fetch "$OPDSPLUS_REPO" "$OPDSPLUS_VERSION" opds_plus.koplugin.zip "$OPDSPLUS_SHA256"
if [[ $TARGET != android ]]; then
    pin=""; [[ $TARGET == kindlehf ]] && pin=$KOREADER_KINDLEHF_SHA256
    fetch koreader/koreader "$KOREADER_VERSION" "koreader-$TARGET-$KOREADER_VERSION.zip" "$pin"
fi

rm -rf "$out"; mkdir -p "$out"
profile=$(mktemp -d); trap 'rm -rf "$profile"' EXIT
python3 -I gen_profile.py "$PWD/site.env" "$PWD/$penv" "$PWD/versions.env" "$profile"

if [[ $TARGET == android ]]; then
    # Fresh install only: these files replace KOReader's own settings.
    mkdir -p "$out/koreader/plugins" "$out/koreader/settings"
    unzip -q "$cache/simpleui.koplugin.zip" -d "$out/koreader/plugins"
    unzip -q "$cache/opds_plus.koplugin.zip" -d "$out/koreader/plugins"
    cp "$profile/settings.reader.lua" "$out/koreader/settings.reader.lua"
    rm -rf "$profile/SSH"  # no KOReader SSH server on Android
    (cd "$profile" && find . -path ./settings.reader.lua -prune -o -type f -print) | while read -r f; do
        mkdir -p "$out/koreader/settings/$(dirname "$f")"; cp "$profile/$f" "$out/koreader/settings/$f"
    done
else
    unzip -q "$cache/koreader-$TARGET-$KOREADER_VERSION.zip" -d "$out"
    unzip -q "$cache/simpleui.koplugin.zip" -d "$out/koreader/plugins"
    unzip -q "$cache/opds_plus.koplugin.zip" -d "$out/koreader/plugins"
    cp -r device/extensions/kindlekit "$out/extensions/"
    mkdir -p "$out/kindle-kit"
    cp device/kindle-kit/setup.lua device/kindle-kit/koreader-autostart.conf "$out/kindle-kit/"
    cp -r "$profile" "$out/kindle-kit/profile"
fi
chmod -R go-rwx "$out"

echo
echo "Built $out ($TARGET). It contains passwords: don't share it."
if [[ $TARGET == android ]]; then
    echo "Android: install KOReader (F-Droid or GitHub APK), DON'T open it yet,"
    echo "copy $out/koreader/ to the phone's internal storage (/sdcard/koreader/), then open KOReader."
else
    echo "Kindle: plug in over USB, copy everything inside $out/ to the root of the Kindle drive, eject,"
    echo "then KUAL -> kindle-kit -> '1. Set up KOReader', then '2. Start KOReader on boot'."
fi
