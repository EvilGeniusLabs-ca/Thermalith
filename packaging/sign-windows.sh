#!/usr/bin/env bash
#
# Signs the Windows executables in one publish folder with the EvilGeniusLabs.ca
# code-signing certificate (Certum, key held in Certum's cloud) through jsign.
# Release builds only: build.sh and build.ps1 refuse --sign / -Sign on Debug.
#
# Usage:
#   packaging/sign-windows.sh <publish-dir>
#
# Credentials, first match wins:
#   CERTUM_EMAIL and CERTUM_SEED     CI: masked, protected GitLab variables
#   CERTUM_OTPAUTH_FILE              a file holding the otpauth:// link Certum gave
#                                    when SimplySign was activated
#   ~/.config/certum/simplysign-otpauth.txt   the default for that file
#
# jsign: the jsign command on PATH, or JSIGN_JAR naming the jar (run with java).
# The secret reaches jsign through an environment variable, never the command line.
#
# Called by build.sh and build.ps1 after publish and before packaging, so the
# exe inside the zip is the signed one.

set -euo pipefail

dir="${1:?usage: sign-windows.sh <publish-dir>}"
die() { echo "error: $*" >&2; exit 1; }

[[ -d "$dir" ]] || die "no such folder: $dir"

seed="${CERTUM_SEED:-}"
email="${CERTUM_EMAIL:-}"
if [[ -z "$seed" ]]; then
    file="${CERTUM_OTPAUTH_FILE:-$HOME/.config/certum/simplysign-otpauth.txt}"
    [[ -r "$file" ]] || die "no CERTUM_SEED set and no otpauth file at $file"
    link="$(tr -d '\r\n' < "$file")"
    seed="$(sed -n 's/.*[?&]secret=\([^&]*\).*/\1/p' <<< "$link")"
    if [[ -z "$email" ]]; then
        # otpauth://totp/Certum%3Ame%40example.com?secret=...
        email="$(sed -n 's|^otpauth://totp/\([^?]*\).*|\1|p' <<< "$link" | sed 's/%3A/:/gI; s/%40/@/g; s/^[^:]*://')"
    fi
fi
[[ -n "$seed" ]] || die "could not find the one-time password seed"
[[ -n "$email" ]] || die "could not find the Certum account email (set CERTUM_EMAIL)"

if [[ -n "${JSIGN_JAR:-}" ]]; then
    jsign=(java -jar "$JSIGN_JAR")
elif command -v jsign > /dev/null; then
    jsign=(jsign)
else
    die "jsign not found: put it on PATH or set JSIGN_JAR"
fi

shopt -s nullglob
files=("$dir"/*.exe)
[[ ${#files[@]} -gt 0 ]] || die "no .exe files in $dir"

export JSIGN_STOREPASS="$email|$seed"
for f in "${files[@]}"; do
    echo "    signing $(basename "$f")"
    "${jsign[@]}" --storetype CERTUMCLOUD --storepass env:JSIGN_STOREPASS \
        --alg SHA-256 --tsaurl http://time.certum.pl --replace "$f" > /dev/null
done
unset JSIGN_STOREPASS

# Show who signed it, so a wrong certificate is caught here, not by a user.
if command -v openssl > /dev/null; then
    tmp="$(mktemp -d)"
    trap 'rm -rf "$tmp"' EXIT
    for f in "${files[@]}"; do
        cp "$f" "$tmp/check.exe"
        "${jsign[@]}" extract --format PEM "$tmp/check.exe" > /dev/null
        signer="$(openssl pkcs7 -in "$tmp/check.exe.sig.pem" -print_certs -noout | grep -o 'CN *= *EvilGeniusLabs.ca' | head -1)"
        [[ -n "$signer" ]] || die "$(basename "$f") is not signed by EvilGeniusLabs.ca"
        echo "    signed $(basename "$f") ($signer)"
        rm -f "$tmp"/check.exe*
    done
fi
