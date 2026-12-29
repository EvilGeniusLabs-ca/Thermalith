#!/usr/bin/env bash
#
# Writes SHA256SUMS over every download in one folder and signs it with the
# EvilGeniusLabs.ca release key (GPG), as SHA256SUMS.asc. This is the signature
# for every platform: Windows exes are also Authenticode-signed (sign-windows.sh),
# Linux and macOS downloads are covered only by this.
#
# Usage:
#   packaging/checksums.sh <folder>
#
# Users check a download with:
#   gpg --verify SHA256SUMS.asc SHA256SUMS && sha256sum --check --ignore-missing SHA256SUMS
#
# Key, first match wins:
#   GPG_SIGNING_KEY + GPG_PASSPHRASE   CI: masked, protected GitLab variables. The key
#                                      is the armored private key, base64-encoded to
#                                      one line so GitLab can mask it (a File variable
#                                      holding the armored key also works).
#   local keyring + GPG_PASSPHRASE_FILE   default ~/.config/egl-gpg/passphrase
#
# The key must be the one whose fingerprint is below; anything else is refused, so
# a wrong key is caught here, not by a user.
#
# Called by build.sh --sign --package and build.ps1 -Sign -Package (local releases),
# and once over all release files by the release:github CI job.

set -euo pipefail

# The EvilGeniusLabs.ca release key (made 2026-12-28, expires 2028-12-27). Public:
# packaging/evilgeniuslabs-release.asc. Change this only when the key is replaced.
fingerprint=4EFD71833C9957639C1F831A3568151DEB8BFFE3

dir="${1:?usage: checksums.sh <folder>}"
die() { echo "error: $*" >&2; exit 1; }
[[ -d "$dir" ]] || die "no such folder: $dir"
command -v gpg > /dev/null || die "gpg not found"

if command -v sha256sum > /dev/null; then sha=(sha256sum); else sha=(shasum -a 256); fi

cd "$dir"
rm -f SHA256SUMS SHA256SUMS.asc
shopt -s nullglob
files=()
for f in *; do [[ -f "$f" ]] && files+=("$f"); done
[[ ${#files[@]} -gt 0 ]] || die "no files to sum in $dir"
"${sha[@]}" "${files[@]}" > SHA256SUMS
echo "    SHA256SUMS: ${#files[@]} files"

# In CI the key is imported into a throwaway keyring, removed when the script ends.
if [[ -n "${GPG_SIGNING_KEY:-}" ]]; then
    export GNUPGHOME="$(mktemp -d)"
    trap 'rm -rf "$GNUPGHOME"' EXIT
    if [[ -f "$GPG_SIGNING_KEY" ]]; then key="$(cat "$GPG_SIGNING_KEY")"
    elif [[ "$GPG_SIGNING_KEY" == -----BEGIN* ]]; then key="$GPG_SIGNING_KEY"
    else key="$(printf '%s' "$GPG_SIGNING_KEY" | base64 -d)"; fi
    [[ -n "${GPG_PASSPHRASE:-}" ]] || die "GPG_SIGNING_KEY is set but GPG_PASSPHRASE is not"
    printf '%s\n' "$key" | gpg --batch --quiet --import 2> /dev/null || die "could not import GPG_SIGNING_KEY"
    passphrase="$GPG_PASSPHRASE"
else
    file="${GPG_PASSPHRASE_FILE:-$HOME/.config/egl-gpg/passphrase}"
    [[ -r "$file" ]] || die "no GPG_SIGNING_KEY set and no passphrase file at $file"
    passphrase="$(tr -d '\r\n' < "$file")"
fi

gpg --batch --quiet --list-secret-keys "$fingerprint" > /dev/null 2>&1 \
    || die "the release key $fingerprint is not in the keyring"

printf '%s' "$passphrase" | gpg --batch --yes --quiet --pinentry-mode loopback --passphrase-fd 0 \
    --local-user "$fingerprint" --armor --detach-sign --output SHA256SUMS.asc SHA256SUMS

# Check it the way a user will, and that it is our key that signed.
status="$(gpg --batch --status-fd 1 --verify SHA256SUMS.asc SHA256SUMS 2> /dev/null)" \
    || die "SHA256SUMS.asc does not verify"
grep -q "VALIDSIG $fingerprint" <<< "$status" || die "SHA256SUMS.asc is not signed by $fingerprint"
echo "    signed SHA256SUMS.asc (EvilGeniusLabs.ca, ${fingerprint: -16})"
