# Thermalith

[![License: GPL-3.0-or-later](https://img.shields.io/badge/License-GPLv3-blue.svg)](LICENSE) [![Signed: Authenticode and GPG](https://img.shields.io/badge/signed-Authenticode%20%2B%20GPG-blue)](#verify-your-download)

**Open-Source NIIMBOT System** — a local-first, cross-platform label designer and printer driver for NIIMBOT thermal label printers.

Thermalith is a free, FOSS alternative to the vendor's cloud-tethered desktop app: design labels, bind data, and print — entirely on your machine. No account, no cloud, no telemetry.

> **Not affiliated with NIIMBOT.** "NIIMBOT" is a trademark of its respective owner. Thermalith is an independent community project that is *compatible with* NIIMBOT printers; it is not produced, endorsed, or supported by the trademark owner.

## Status

First public release (1.0.0).

- **Printing works on real hardware.** The full design --> render --> print path is verified end-to-end on the NIIMBOT **B1**, **B4**, and **B3S_P** (203 dpi) and the **D11_H** (300 dpi, side-fed). Other models resolve their geometry from a 79-printer capability catalogue (built from the vendor's device data); broadening verified driver coverage across the printer family is ongoing.
- **The editor is usable.** Text, barcode, QR, serial, date/time, shape, line, image, and table elements; on-canvas drag / resize / align / distribute / group, layers, undo/redo, rulers with grid snap, a printable-area guide, click-to-type editing, and light / dark / system themes.
- **Releases are signed** from 1.3.1 on: the Windows exe with the EvilGeniusLabs.ca code-signing certificate, and every download through a GPG-signed checksum list (see [Verify your download](#verify-your-download)). The macOS app is not yet signed by Apple; see [Running the unsigned macOS build](#running-the-unsigned-macos-build).

## Download

Grab the build for your platform from the [latest release](https://github.com/EvilGeniusLabs-ca/Thermalith/releases/latest). The app is a self-contained single-file binary: nothing to install, not even the .NET runtime. Just download and run.

| Platform | Asset |
|---|---|
| **Windows** | `win-x64` `.zip` |
| **Linux** (Intel/AMD) | `linux-x64` `.tar.gz` |
| **Linux** (ARM, e.g. Raspberry Pi) | `linux-arm64` `.tar.gz` |
| **macOS** (Apple Silicon) | `osx-arm64` `.dmg` |
| **macOS** (Intel) | `osx-x64` `.dmg` |

First launch on macOS shows an unsigned-app warning, which is expected; see [Running the unsigned macOS build](#running-the-unsigned-macos-build) and the Linux note below. Windows may still show a SmartScreen warning while the new signing certificate builds its reputation; **More info** shows the publisher, EvilGeniusLabs.ca. The user manual PDF, the `Niimbot.Net` driver package and `printers.json` are attached to each release too.

## Verify your download

Every release from 1.3.1 on is signed by EvilGeniusLabs.ca, so you can check that a download is the one we published and was not changed on the way.

- **Windows:** `Thermalith.exe` carries an Authenticode signature. Right-click it, choose **Properties**, open **Digital Signatures**: the signer is **EvilGeniusLabs.ca**. In PowerShell: `Get-AuthenticodeSignature .\Thermalith.exe`.
- **Every platform:** each release has `SHA256SUMS`, the checksum of every file, and `SHA256SUMS.asc`, a GPG signature of that list. Download both, and the public key `evilgeniuslabs-release.asc` (also attached to each release), beside your file, then:

```
gpg --import evilgeniuslabs-release.asc
gpg --verify SHA256SUMS.asc SHA256SUMS
sha256sum --check --ignore-missing SHA256SUMS
```

`gpg --verify` must say **Good signature from "EvilGeniusLabs.ca"**, and `sha256sum` must say **OK** for your file. On macOS use `shasum -a 256 --check --ignore-missing SHA256SUMS`. The public key is [packaging/evilgeniuslabs-release.asc](packaging/evilgeniuslabs-release.asc). Its fingerprint is:

```
4EFD 7183 3C99 5763 9C1F  831A 3568 151D EB8B FFE3
```

The macOS app is not yet signed by Apple, so macOS asks before opening it the first time; see [Running the unsigned macOS build](#running-the-unsigned-macos-build). The GPG check above still tells you the download is genuine.

## What's here

One solution, factored so each piece is independently useful:

| Project | What it is |
|---|---|
| `Niimbot.Net` | Standalone protocol + transport library for NIIMBOT printers (its own NuGet). |
| `Thermalith.Core` | UI-agnostic label engine: document model, 5-stage SkiaSharp rendering, `.nlbl` storage, validation, data binding, printer catalogue. |
| `Thermalith.App` | Avalonia cross-platform desktop editor — the main application. |
| `Thermalith.Server` | Headless API / MCP server over the same engine (scaffold; post-Release-1). |

Also in the tree: `tools/print-harness` (a console probe/print tool for hardware bring-up) and `tests/` (78 tests across Niimbot.Net, Thermalith.Core, and Thermalith.Server).

Design docs live in [`Documentation/`](Documentation/): start with the [build spec](Documentation/thermalith-build-spec.md) and the [`.nlbl` format spec](Documentation/label-json-spec.md). Future work and wishlist items are tracked as [GitHub issues](https://github.com/EvilGeniusLabs-ca/Thermalith/issues).

## User manual

A full user manual — a tour of the window, every element type, printing, and keyboard shortcuts, with screenshots — lives in [`Documentation/Manual/`](Documentation/Manual/):

- **Read it online:** start at the [user manual](Documentation/Manual/markdown/00-introduction.md) (Markdown, with screenshots).
- **PDF:** the **Thermalith User Manual** PDF is built in CI and attached to each [release](https://github.com/EvilGeniusLabs-ca/Thermalith/releases) — or build it yourself with `Documentation/Manual/build-pdf.sh`.

## Building

> **Just want to run Thermalith?** You don't need any of this. The published app is a self-contained
> single-file binary — **nothing has to be installed to run it**, not the SDK and not even the .NET
> runtime. Grab the binary for your platform and double-click it. The SDK below is **only** required to
> *build the app yourself from source*.

### Prerequisite: the .NET 10 SDK (not just the runtime)

You **must** have the **.NET 10 SDK** installed. This is non-negotiable — nothing here builds on .NET 8, .NET 9, or the older "Core" SDKs, and the **runtime alone is not enough**: building requires the full **SDK**.

- Download: <https://dotnet.microsoft.com/download/dotnet/10.0> (pick **SDK**, not Runtime, for your OS).
- Verify it's installed and on your PATH:

  ```bash
  dotnet --version
  ```

  The output must start with `10.` (e.g. `10.0.204` or higher). If it shows `8.x`, `9.x`, or `command not found`, stop and install the .NET 10 SDK first — every step below will fail otherwise.

The exact SDK floor is pinned in [`global.json`](global.json) (`10.0.204`, rolling forward to newer 10.0 feature bands). If your installed SDK is older than that, `dotnet` will refuse to build until you update.

### Develop / test (the normal loop)

From the repository root:

```bash
dotnet restore     # pull NuGet dependencies
dotnet build       # compile the whole solution
dotnet test        # run the test suite (78 tests)
```

Run the desktop editor:

```bash
dotnet run --project src/Thermalith.App
```

### Produce distributable binaries (the build scripts)

Two scripts at the repository root build, test and publish **self-contained, single-file** binaries: one standalone executable per platform that **needs no .NET installed on the end user's machine to run** (you only need the SDK to *build* it). Output goes to the gitignored `artifacts/` folder.

- **Linux / macOS / Git Bash**: `build.sh`
- **Windows / PowerShell 7**: `build.ps1` (packaging and signing run through Git Bash)

| What you want | Bash | PowerShell |
|---|---|---|
| This machine's platform | `./build.sh` | `./build.ps1` |
| **One** platform | `./build.sh --runtime win-x64` | `./build.ps1 -Runtime win-x64` |
| **Several** platforms | `./build.sh --runtime win-x64 --runtime linux-x64` | (one per run) |
| **All** platforms | `./build.sh --all` | `./build.ps1 -All` |
| Also make the downloads | add `--package` | add `-Package` |
| Signed Windows release | `./build.sh --runtime win-x64 --sign --package` | `./build.ps1 -Runtime win-x64 -Sign -Package` |

Other options: `--configuration Debug` / `-Configuration Debug`, `--skip-tests` / `-SkipTests`, and `--no-checksums` / `-NoChecksums` (with `--sign`, skip the checksum list; the CI build jobs use it, since the release job sums every platform's files at once). Any one OS can cross-build for every platform; the macOS `.app` and `.dmg` are only made on a Mac.

| Target (RID) | Platform |
|---|---|
| `win-x64` | Windows (64-bit Intel/AMD) |
| `linux-x64` | Linux (64-bit Intel/AMD) |
| `linux-arm64` | Linux (64-bit ARM, e.g. Raspberry Pi) |
| `osx-arm64` | macOS (Apple Silicon, M1 and later) |
| `osx-x64` | macOS (Intel) |

Each run:

1. Builds the solution and runs the tests; a failure stops the run before anything is published.
2. Packs the `Niimbot.Net` library as a NuGet package: `artifacts/nupkgs/Niimbot.Net.<version>.nupkg`.
3. Publishes `Thermalith.App` for every requested target to `artifacts/thermalith/<RID>/`, a single executable named `Thermalith` (`Thermalith.exe` on Windows). Each target's folder is wiped first.
4. With `--sign`: signs the Windows exe with the EvilGeniusLabs.ca code-signing certificate (release builds only).
5. With `--package`: writes the download to `artifacts/packages/` (`.zip` for Windows, `.tar.gz` for Linux, `.dmg` on a Mac). The folder starts empty, so name every target the release needs in the same run.
6. With `--sign` and `--package`: writes `SHA256SUMS` over the downloads and signs it with the EvilGeniusLabs.ca GPG release key as `SHA256SUMS.asc` (`packaging/checksums.sh`).

Signing needs the maintainer's Certum credentials, jsign and the GPG release key; see the headers of `packaging/sign-windows.sh` and `packaging/checksums.sh`. Builds by anyone else are simply unsigned.

## Connecting a printer on Linux (USB-serial permissions)

On Linux a USB NIIMBOT printer enumerates as a USB CDC serial device — typically `/dev/ttyACM0`
(check with `ls -l /dev/serial/by-id/`). That device node is owned by `root:dialout`, so **your user
must be a member of the `dialout` group** to open it. This is a one-time setup step; Windows and macOS
need no equivalent.

If you are not in the group, the symptom is: the app **scans but does not find the printer** (it shows
up as "no printer", and Connect fails) — the port is there, but opening it is denied. Grant access with:

```bash
sudo usermod -aG dialout $USER
```

Then **fully log out and back in** (or reboot). Group membership is only applied to *new* login
sessions, so the change does not take effect in your current session — and an app launched from the old
session still cannot open the port until you re-login.

Verify it worked:

```bash
groups | tr ' ' '\n' | grep -x dialout   # should print: dialout
ls -l /dev/ttyACM0                        # group should be 'dialout'
```

> **Distro note:** the serial group is `dialout` on Debian/Ubuntu (and this project's reference setup).
> Some distributions (e.g. Arch) use `uucp` instead. If `/dev/ttyACM0` shows a different group owner in
> the `ls -l` above, add yourself to *that* group instead.

## Running the unsigned macOS build

The macOS app is **not yet signed or notarized by Apple** (the Windows exe is signed, and every download can be checked with GPG; see [Verify your download](#verify-your-download)). Until Apple signing lands, macOS Gatekeeper will refuse to open the downloaded build with a message like *"Thermalith" cannot be opened because the developer cannot be verified.* This is expected for an app without an Apple signature; nothing is wrong with the download. macOS 15 (Sequoia) removed the old Control-click > **Open** bypass, so use one of these instead:

- **System Settings route (no terminal).** Double-click the app once and dismiss the warning. Then open **System Settings > Privacy & Security**, scroll to the **Security** section, and click **Open Anyway** next to the Thermalith message. Confirm once more; macOS then remembers the choice.
- **Terminal route.** Strip the quarantine flag macOS attaches to downloaded files, then run it:

  ```bash
  xattr -dr com.apple.quarantine /path/to/Thermalith
  chmod +x /path/to/Thermalith        # only needed for the bare single-file binary
  ```

> **Why this is needed:** Apple only suppresses the warning for apps signed with a Developer ID and notarized. Once that ships, future macOS releases open with a normal double-click and these steps go away. Earlier downloads are unaffected either way.

## Platforms

Windows, macOS, and Linux. USB-serial printers first; Bluetooth (BLE) later, behind the same transport interface.

## Acknowledgements

Thermalith's printer driver leans heavily on the NIIMBOT community's protocol work:

- **[niimbluelib](https://github.com/MultiMote/niimbluelib)** by MultiMote: the reference implementation `Niimbot.Net` tracks. The packet formats, print sequences, which model uses which sequence, and the printer error codes all follow it.
- **[NIIMBOT Community Wiki](https://printers.niim.blue/)**: protocol and connection notes.
- **[niimblue-node](https://github.com/MultiMote/niimblue-node)**, **[NiimPrintX](https://github.com/labbots/NiimPrintX)** and **[niimprint](https://github.com/AndBondStyle/niimprint)**: other open implementations used as reference.

Thanks also to everyone who has reported issues, sent logs and contributed fixes.

## License

The Thermalith application and libraries are **GPL-3.0-or-later** — free to use, modify, and redistribute.

Thermalith is **donationware**: free for everyone, with a voluntary in-app tip jar for anyone who'd like to support development.
