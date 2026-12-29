#!/usr/bin/env bash
#
# Builds, tests, and publishes Thermalith. The twin of build.ps1, for Linux and macOS
# (and Git Bash on Windows). Runs from anywhere: paths are taken from the script's folder.
#
# Packs the Niimbot.Net NuGet into artifacts/nupkgs/, then publishes Thermalith.App as a
# self-contained single file into artifacts/thermalith/<runtime>/ (the publish profiles
# in src/Thermalith.App/Properties/PublishProfiles/ hold the publish settings).
#
# Usage:
#   ./build.sh                          test, then publish for this machine
#   ./build.sh --all                    publish for every supported runtime
#   ./build.sh --runtime linux-arm64    publish for one named runtime (repeat for more)
#   ./build.sh --configuration Debug    Debug instead of Release
#   ./build.sh --skip-tests             publish without running the tests first
#   ./build.sh --package                also build the downloads into artifacts/packages/
#                                       (zip, tar.gz; .app and .dmg on a Mac - packaging/)
#   ./build.sh --sign                   sign the release (release builds only): the Windows
#                                       exe with Authenticode before packaging
#                                       (packaging/sign-windows.sh), and with --package,
#                                       SHA256SUMS + SHA256SUMS.asc over the downloads, GPG
#                                       (packaging/checksums.sh)
#   ./build.sh --no-checksums           with --sign, skip SHA256SUMS (CI build jobs: the
#                                       release job sums every platform's files at once)
#
# --package starts artifacts/packages/ empty, so one run makes one complete set: name
# every runtime the release needs in the same run.

set -euo pipefail

root="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
solution="$root/Thermalith.slnx"
# "thermalith", not "Thermalith.App": a folder ending in .App is read as a .app bundle
# by case-insensitive macOS. The publish profiles write here.
publish_root="$root/artifacts/thermalith"

supported=(win-x64 linux-x64 linux-arm64 osx-x64 osx-arm64)

project="$root/src/Thermalith.App/Thermalith.App.csproj"
nuget_projects=("$root/src/Niimbot.Net/Niimbot.Net.csproj")
nupkg_dir="$root/artifacts/nupkgs"

configuration=Release
requested=()
all=false
skip_tests=false
package=false
sign=false
checksums=true

die() { echo "error: $*" >&2; exit 1; }

while [[ $# -gt 0 ]]; do
    case "$1" in
        --all)              all=true; shift ;;
        --runtime|-r)       requested+=("${2:-}"); shift 2 ;;
        --configuration|-c) configuration="${2:-}"; shift 2 ;;
        --skip-tests)       skip_tests=true; shift ;;
        --package)          package=true; shift ;;
        --sign)             sign=true; shift ;;
        --no-checksums)     checksums=false; shift ;;
        -h|--help)          sed -n '3,27p' "${BASH_SOURCE[0]}" | sed 's/^# \{0,1\}//'; exit 0 ;;
        *)                  die "unknown argument: $1" ;;
    esac
done

host_runtime() {
    local os cpu
    case "$(uname -s)" in
        Linux)  os=linux ;;
        Darwin) os=osx ;;
        MINGW*|MSYS*|CYGWIN*) os=win ;;
        *) die "unrecognised operating system: $(uname -s)" ;;
    esac
    case "$(uname -m)" in
        x86_64|amd64)  cpu=x64 ;;
        arm64|aarch64) cpu=arm64 ;;
        *) die "unsupported architecture: $(uname -m)" ;;
    esac
    echo "$os-$cpu"
}

if [[ "$all" == true ]]; then
    runtimes=("${supported[@]}")
elif [[ ${#requested[@]} -gt 0 ]]; then
    for runtime in "${requested[@]}"; do
        [[ " ${supported[*]} " == *" $runtime "* ]] || die "unsupported runtime: $runtime (one of: ${supported[*]})"
    done
    runtimes=("${requested[@]}")
else
    runtimes=("$(host_runtime)")
    [[ " ${supported[*]} " == *" ${runtimes[0]} "* ]] || die "this machine's runtime (${runtimes[0]}) is not a supported target; use --runtime"
    echo "No runtime given, using this machine's: ${runtimes[0]}"
fi

# Only release builds are signed, never development builds.
if [[ "$sign" == true && "$configuration" != Release ]]; then
    die "--sign is for release builds only; drop --configuration $configuration"
fi

echo "Building $configuration"
dotnet build "$solution" -c "$configuration" --nologo

if [[ "$skip_tests" != true ]]; then
    echo "Running tests"
    # VSTest (xunit v2), so the solution is a plain argument here, not --solution.
    dotnet test "$solution" -c "$configuration" --no-build --nologo
fi

mkdir -p "$nupkg_dir"
for nuget in "${nuget_projects[@]}"; do
    echo "Packing $(basename "$nuget" .csproj) --> $nupkg_dir"
    dotnet pack "$nuget" -c "$configuration" -o "$nupkg_dir" --nologo
done

if [[ "$package" == true ]]; then rm -rf "$root/artifacts/packages"; fi

for rid in "${runtimes[@]}"; do
    out="$publish_root/$rid"
    echo "Publishing $rid --> $out"
    rm -rf "$out"

    # The publish profile sets self-contained, single file and the output folder.
    dotnet publish "$project" -c "$configuration" -p:PublishProfile="$rid" --nologo

    # Linux desktop integration: a .desktop entry and icon beside the binary, since an
    # ELF binary cannot carry an icon the way a Windows exe does.
    if [[ "$rid" == linux-* ]]; then
        cp "$root/Assets/Icons/thermalith.desktop" "$out/thermalith.desktop"
        cp "$root/Assets/Icons/thermalith-256.png" "$out/thermalith.png"
    fi

    # Sign before packaging, so the exe inside the zip is the signed one.
    if [[ "$sign" == true && "$rid" == win-* ]]; then
        "$root/packaging/sign-windows.sh" "$out"
    fi

    if [[ "$package" == true ]]; then
        # The .app bundle needs macOS (codesign); elsewhere the osx package is skipped.
        if [[ "$rid" == osx-* && "$(uname -s)" == Darwin ]]; then
            "$root/packaging/pack-macapp.sh" "$out"
        fi
        "$root/packaging/package-platform.sh" "$rid" "$out"
    fi
done

# Last, so the sums cover every download this run made, signed exes included.
if [[ "$sign" == true && "$checksums" == true ]]; then
    if [[ "$package" == true ]]; then
        echo "Writing and signing SHA256SUMS"
        "$root/packaging/checksums.sh" "$root/artifacts/packages"
    else
        echo "No SHA256SUMS: it covers the downloads, so it needs --package."
    fi
fi

echo
echo "Done. Output:"
echo "  $nupkg_dir"
for rid in "${runtimes[@]}"; do echo "  $publish_root/$rid"; done
if [[ "$package" == true ]]; then echo "  $root/artifacts/packages"; fi
