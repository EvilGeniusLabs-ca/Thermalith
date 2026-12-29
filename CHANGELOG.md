# Changelog

All notable changes to Thermalith are recorded here. The format follows
[Keep a Changelog](https://keepachangelog.com/en/1.1.0/), and the project aims to follow
[Semantic Versioning](https://semver.org/spec/v2.0.0.html) once it reaches 1.0.

## [Unreleased]

## [1.3.1] - 2026-12-29

The same features as 1.3.0, signed, and faster.

### Added
- **Signed releases.** The Windows exe is signed with the EvilGeniusLabs.ca code-signing certificate (Authenticode), and every release has `SHA256SUMS` and `SHA256SUMS.asc`, signed with the EvilGeniusLabs.ca GPG release key, plus the public key `evilgeniuslabs-release.asc`. How to check a download is in the readme, under "Verify your download".

### Changed
- **Label rendering is much faster**, most of all on low-end hardware such as a Raspberry Pi: the renderer reads pixel memory directly instead of one native call per pixel. By BadgerCode. (#31)

## [1.3.0] - 2026-11-09

### Added
- **Inverted text.** A fourth style button next to Bold, Italic and Underline fills the text box black and prints the text white. (#22)
- **Printer errors in plain language.** A failed print says what went wrong, e.g. "error code 0x14 (couldn't write to the label roll's RFID tag - the roll may be third-party, refilled, or used up)". Thermalith now knows niimbluelib's full list of printer error codes. (#29)

### Changed
- **Each printer model gets the print sequence niimbluelib uses for it**, with niimbluelib's protocol-version rule for models it doesn't list. The K3, B21 Pro, C1 and EP1C move to the newer sequence; the B21S-C2B to the D110 sequence; the D101 and D110_M to the B1 sequence (D110_M on protocol 4 to the newer one). The B1, B4, B3S and D11_H are unchanged. (#21)
- **Third-party and used-up rolls print.** RFID tag errors (0x14, 0x1D, 0x22) no longer stop a print; if the printer itself stops, the error says so. (#29)
- **Positions and sizes are 0.1 mm throughout.** Center H/V, auto-size text, scaling and new elements no longer round to whole millimetres. Auto-size boxes in existing files tighten by up to 0.9 mm when opened.
- Driver: `Niimbot.Net` 1.4.0.

### Fixed
- **The B1 Pro no longer hangs after printing.** It used the wrong print sequence and the job waited for a feed signal the B1 Pro never sends. Diagnosed by thujones. (#21)
- **Linux: emoji print instead of showing as squares**, using the bundled monochrome Noto Emoji font. Reported and fixed by BadgerCode. (#24, #25)
- **Linux: file dialogs no longer crash** when the desktop's file-dialog service refuses. Thermalith falls back to its own dialog; `THERMALITH_NO_PORTAL=1` forces it. (#19)
- **Center V on small labels** left the selection against the top edge instead of centred.

## [1.2.0] - 2026-08-08

### Added
- **macOS: the menus are now in the system menu bar at the top of the screen**, where a Mac app's
  menus belong, instead of inside the window. Windows and Linux are unchanged. (#9)
- **Clip art is now on the Insert menu**, not only on the Insert palette down the side of the window.
- **The printer panel now shows which roll it matched.** When the printer reads a roll tag Thermalith
  already knows, it used to apply the saved size and paper type without saying so. It now shows the
  roll's name, size, paper type and labels remaining, with an **Edit** button that reopens the saved
  definition so you can correct it - useful when a roll was characterised wrongly the first time.
  Unknown rolls still open the definition dialog as before. (#18)

### Fixed
- **macOS: the application menu says "Thermalith"** instead of "Avalonia Application".
- **A rotated label no longer comes back un-rotated after a restart.** The app remembers your last
  canvas so a new label starts at the right size, but it was dropping the rotation, so a sideways
  label reopened the wrong way round. Saved `.nlbl` files were never affected. (#6)
- **Labels printed about a quarter too small on 300 dpi printers.** Thermalith read each printer's
  resolution from the wrong field in NIIMBOT's device list, so every 300 dpi model was recorded as a
  "229 dpi" printer that does not exist, with a print head narrower than the real one. Everything sent
  to those printers came out at roughly 76% of its designed size. 22 of the 79 catalogued models were
  affected, among them the **B21 Pro**, **B1 Pro**, **B2 Pro**, **B32**, **D11 Pro**, **C1**, **P1** and
  the **M2 / M3 / EP** families. The 203 dpi printers - including the B1, B4 and B3S - were never
  affected, and their settings are unchanged. Reported for the B21 Pro (#17).

## [1.1.0] - 2026-07-12

### Added
- **Data merge / variable data** — print a batch of labels from a CSV, one label per row. Bind any
  text, barcode, or QR value to a column with a `{"Column name"}` or `{3}` (column-number) token; the
  new **Data Merge** menu loads the file and its **Columns** entry inserts the right token for the field
  you're editing. Auto-size text grows to fit each row's value. **Preview Merge Data** steps through the
  rows on the canvas so you can see the real labels, and **Print Merge** prints them — it shows how many
  labels the run needs, and on RFID rolls won't start more than the roll holds (it prints what fits and
  lets you reprint the rest after a roll change). A progress bar lets you cancel part-way through.
- **Insertable clip art** — a browsable, searchable palette of pictograms (from the bundled Material
  Design Icons set) on the Insert palette. Click one to drop it on the label. Clip art is vector, so it
  prints crisp at any size on a thermal printer.

### Changed
- The toolbar and inspector now use one consistent Material Design icon set throughout (alignment, the
  Insert palette, eye/lock, and bold/italic/underline), replacing the older hand-drawn glyphs. The
  eye and lock icons now change to show the current state.

### Fixed
- The selection box and alignment now match what's actually drawn. The dashed box hugs serial numbers,
  dates, and overflowing text (instead of a fixed box that the text spilled out of), follows a rotated
  element, and **Align** / **Distribute** line up the visible edges. Auto-size text now shows resize
  handles — grab one to switch it to a fixed, word-wrapping box (no need to hunt for the checkbox).

## [1.0.2] - 2026-07-09

### Added
- Connection logging for printer troubleshooting. **Help ▸ Connection Logging** records the connection
  conversation — ports found, whether each opened, bytes sent, and what came back — to a timestamped log
  file under the app-data `logs/` folder; **Help ▸ Open Log Folder…** reveals it. Can also be armed before
  launch with `--debug` or `THERMALITH_DEBUG=1`. The log holds only local device information, nothing from
  label designs.
- `Niimbot.Net` 1.2.0: `NiimbotTrace`, an opt-in, dependency-free diagnostic sink underlying the above, so
  other integrations can capture the same trace.

## [1.0.1] - 2026-06-17

### Added
- Verified support for the NIIMBOT D11 / D11_H — the compact 300 dpi side-fed label maker. It prints at
  the correct size and position, one label per copy, and is the first verified side-fed D-series model
  (alongside the B1 and B4).
- Side-fed printers now auto-rotate a fresh canvas to match the printer's narrow head on connect, so the
  design fits the printable width instead of being cropped. An existing or already-rotated design is left
  as you set it.

### Fixed
- The D11_H printed at the wrong scale. Its catalogue resolution and print width were wrong — it is
  300 dpi with a 142-pixel head — so content now rasterises at the right size and fills the label.
- The D11_H printed several labels for a single copy. It uses a different print sequence (D110M-v4) than
  the other D-series models; Thermalith now drives that sequence correctly, so a 1-copy job prints exactly
  one label.

## [1.0.0] - 2026-06-16

First public release.

### Added
- Label orientation: rotate-left / rotate-right buttons that turn the label between portrait and
  landscape. The canvas reshapes and the print output is rotated to match; your placed controls keep
  their own angle.
- A user-set soft safe margin (per label, in the canvas properties) that draws an edge guide to keep
  content clear of a printer's skew. It's a guide only, nothing is cropped to it, and it's remembered as
  the default for new labels.
- B4 printer support (the 4-inch, 104 mm shipping-label model), verified on hardware.
- Broader NIIMBOT model support: printer profiles are now derived from the device catalogue, so a
  connected model resolves its real print width, dpi, and density automatically.
- Tooltips on every inspector property field.
- About dialog: "Check for updates" and "Request beta access" links.
- A first user manual (PDF), built in CI.

### Fixed
- Tall, mostly-blank labels printed only the top strip and stopped. Row runs longer than 255 lines were
  truncating; they now split correctly so a full 148 mm label prints end to end.
- Reconnecting or re-detecting a printer no longer snaps a rotated canvas back to un-rotated.
- Several B4 bring-up issues: connection, fit-to-window on large labels, and USB vs Bluetooth labelling in
  the port list.

## [0.5.0-beta] - 2026-06-12

Initial public beta: the cross-platform desktop label designer (Windows, macOS, Linux) with the
WYSIWYG editor, text / barcode / QR / shape / line / image / table / serial / date-time elements, the
`.nlbl` file format, and the verified B1 print path over USB and Bluetooth.

[Unreleased]: https://github.com/EvilGeniusLabs-ca/Thermalith/compare/v1.3.1...HEAD
[1.3.1]: https://github.com/EvilGeniusLabs-ca/Thermalith/compare/v1.3.0...v1.3.1
[1.3.0]: https://github.com/EvilGeniusLabs-ca/Thermalith/compare/v1.2.0...v1.3.0
[1.2.0]: https://github.com/EvilGeniusLabs-ca/Thermalith/compare/v1.1.0...v1.2.0
[1.1.0]: https://github.com/EvilGeniusLabs-ca/Thermalith/compare/v1.0.2...v1.1.0
[1.0.2]: https://github.com/EvilGeniusLabs-ca/Thermalith/compare/v1.0.1...v1.0.2
[1.0.1]: https://github.com/EvilGeniusLabs-ca/Thermalith/compare/v1.0.0...v1.0.1
[1.0.0]: https://github.com/EvilGeniusLabs-ca/Thermalith/compare/v0.5.0-beta...v1.0.0
[0.5.0-beta]: https://github.com/EvilGeniusLabs-ca/Thermalith/releases/tag/v0.5.0-beta
