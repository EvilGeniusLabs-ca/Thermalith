#!/usr/bin/env bash
# package-platform.sh - build a distributable archive for one published RID.
#
# Produces a platform-native package in artifacts/packages/, outside the publish
# folder, so a package is never swept into the next one:
#   win-*   -> Thermalith-<ver>-<rid>.zip      (zip of the published payload)
#   linux-* -> Thermalith-<ver>-<rid>.tar.gz   (tarball; preserves the exec bit)
#   osx-*   -> Thermalith-<ver>-<rid>.dmg       (disk image of Thermalith.app; macOS only)
#
# .pdb debug symbols are excluded from the package. The archive is built in a
# temp dir and moved in last, so it never includes itself.
#
# Usage:
#   packaging/package-platform.sh <rid> <publish-dir>
#   packaging/package-platform.sh osx-arm64 artifacts/thermalith/osx-arm64
#
# Called by build.sh --package and build.ps1 -Package after each publish (and after
# signing, so the Windows zip holds the signed exe).

set -euo pipefail

RID="${1:?usage: package-platform.sh <rid> <publish-dir>}"
PUBLISH_DIR="${2:?usage: package-platform.sh <rid> <publish-dir>}"
REPO_ROOT="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
OUT="$REPO_ROOT/artifacts/packages"
mkdir -p "$OUT"

# Version: single source of truth is <Version> in the app csproj.
CSPROJ="$REPO_ROOT/src/Thermalith.App/Thermalith.App.csproj"
VERSION="$(sed -n 's:.*<Version>\(.*\)</Version>.*:\1:p' "$CSPROJ" | head -1)"
VERSION="${VERSION:-0.1.0}"

BASENAME="Thermalith-$VERSION-$RID"
TMP="$(mktemp -d)"
trap 'rm -rf "$TMP"' EXIT

case "$RID" in
    win-*)
        archive="$BASENAME.zip"
        # zip if installed; otherwise bsdtar, which Arch has (libarchive) and Windows 10+
        # ships as System32/tar.exe (Git Bash's own tar is GNU tar and cannot write zip)
        if command -v zip > /dev/null; then
            ( cd "$PUBLISH_DIR" && zip -qr "$TMP/$archive" . -x '*.pdb' -x 'Thermalith.app/*' )
        else
            bsdtar_cmd="$(command -v bsdtar || true)"
            if [ -z "$bsdtar_cmd" ] && [ -n "${SYSTEMROOT:-}" ]; then
                bsdtar_cmd="$(cygpath -u "$SYSTEMROOT")/System32/tar.exe"
            fi
            [ -n "$bsdtar_cmd" ] && [ -x "$bsdtar_cmd" ] || { echo "ERROR: need zip or bsdtar to make $archive" >&2; exit 1; }
            ( cd "$PUBLISH_DIR" && "$bsdtar_cmd" -a -cf "$TMP/$archive" --exclude '*.pdb' --exclude 'Thermalith.app' . )
        fi
        mv "$TMP/$archive" "$OUT/"
        echo "    packaged $OUT/$archive"
        ;;
    linux-*)
        archive="$BASENAME.tar.gz"
        tar --exclude='*.pdb' -czf "$TMP/$archive" -C "$PUBLISH_DIR" .
        mv "$TMP/$archive" "$OUT/"
        echo "    packaged $OUT/$archive"
        ;;
    osx-*)
        # The .dmg wraps the Thermalith.app bundle (not the bare binary). hdiutil is
        # macOS-only, so skip the dmg when cross-building — the .app is still produced.
        if [ "$(uname -s)" != "Darwin" ]; then
            echo "    Skipping .dmg (not running on macOS)"
            exit 0
        fi
        if [ ! -d "$PUBLISH_DIR/Thermalith.app" ]; then
            echo "    Skipping .dmg (no Thermalith.app — run packaging/pack-macapp.sh first)"
            exit 0
        fi
        archive="$BASENAME.dmg"
        # Stage the .app beside an /Applications symlink for drag-to-install UX.
        stage="$TMP/stage"
        mkdir -p "$stage"
        cp -R "$PUBLISH_DIR/Thermalith.app" "$stage/Thermalith.app"
        ln -s /Applications "$stage/Applications"
        hdiutil create -quiet -volname "Thermalith $VERSION" \
            -srcfolder "$stage" -ov -format UDZO "$TMP/$archive"
        mv "$TMP/$archive" "$OUT/"
        echo "    packaged $OUT/$archive"
        ;;
    *)
        echo "    No packaging rule for RID '$RID' — skipped"
        ;;
esac
