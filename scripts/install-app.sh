#!/bin/zsh
# Install the verified release. Retain the previous bundle outside Spotlight.
set -eu
cd "$(dirname "$0")/.."
export TMPDIR=/private/tmp/
./scripts/verify.sh check
source_app="$TMPDIR/creative-math-build/Creative Math.app"
target="$HOME/Applications/Creative Math.app"
registry=/System/Library/Frameworks/CoreServices.framework/Frameworks/LaunchServices.framework/Support/lsregister
backup_root="$HOME/Library/Application Support/Creative Math/Backups.noindex"
mkdir -p "$HOME/Applications" "$backup_root"
stage=$(mktemp -d "$backup_root/update.XXXXXXXX")
ditto "$source_app" "$stage/new.app"
verify_copy() {
    codesign --verify --deep --strict "$1" &&
    cmp "$source_app/Contents/MacOS/CreativeMath" "$1/Contents/MacOS/CreativeMath" &&
    cmp "$source_app/Contents/Info.plist" "$1/Contents/Info.plist"
}
verify_copy "$stage/new.app"
if [[ -e "$target" ]]; then
    [[ ! -L "$target" && "$(plutil -extract CFBundleIdentifier raw "$target/Contents/Info.plist")" == dev.creativemath.CreativeMath ]] || {
        print -u2 "Unexpected app at $target. Leaving it unchanged."
        exit 1
    }
    mv "$target" "$stage/previous.app"
    print "Previous build saved at $stage/previous.app"
fi
if ! mv "$stage/new.app" "$target" || ! verify_copy "$target"; then
    if [[ -e "$target" ]]; then mv "$target" "$stage/failed.app"; fi
    if [[ -e "$stage/previous.app" ]]; then mv "$stage/previous.app" "$target"; fi
    exit 1
fi
"$registry" -u "$source_app" || true
"$registry" -f "$target"
mdimport "$target"
print "Installed $target (build $(plutil -extract CFBundleVersion raw "$target/Contents/Info.plist")). Quit older windows before relaunching."
