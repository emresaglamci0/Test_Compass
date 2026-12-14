# testcompass — Windows installer (.exe) design

Date: 2026-12-14
Status: approved (Emre, 2026-12-14)

## 1. Intent and why

Abdullah Faruk Kılıç will use TestCompass in two courses (Basic Statistics; Measurement and Evaluation in
Education) with undergraduate and graduate students. Students install it on their own Windows computers from a
link (Google Drive or similar). Most of them have never used R. They must get from "download" to "the app is open"
without installing R, packages or anything else, and without seeing R at all.

## 2. Goals, non-goals, anti-goals

**Goals**
- One file, `TestCompass-Setup-<version>.exe`, that installs everything needed (R, packages, testcompass).
- Installs per user, without administrator rights, and works offline after download.
- Desktop and Start-menu shortcut "TestCompass"; clicking it opens the app in an Edge app window. No console
  window, no R visible.
- Closing the Edge window stops R. No R process is left running.
- Uninstall from Windows "Apps" like any other program.
- A one-page guide for Mac students (install R, run two lines) and a short install note for Windows students
  (including the SmartScreen warning).

**Non-goals**
- Mac or Linux installer (Mac students use the guide; decided 2026-12-14).
- CRAN release (separate work, later, by Faruk or Emre; not part of this project).
- Code signing, auto-update, own window (Electron).

**Anti-goals (a failure even if it works)**
- R or a console window visible to the student, or R left running in the background after closing.
- The installed app giving different numbers or behaviour from the package at the same version.
- Asking the student to install, configure or type anything beyond the installer wizard.

## 3. Constraints

- Built on Emre's Windows PC. R 4.6.1 lives at `D:/R-4.6.1` (not on PATH). R on Windows is relocatable, so a copy
  of the R home folder can be shipped as is; no separate "R-Portable" project is needed.
- Inno Setup 6 (free) is the only new build tool. It is not installed yet; Emre approved installing it on drive
  `D:` (2026-12-14). It is a build-machine step, not a package dependency.
- Package dependencies stay as they are in `DESCRIPTION`; the bundle carries only testcompass, its recursive
  `Imports` and R's base/recommended packages, not Emre's whole personal library.
- Edge is present on every Windows 10/11 machine. If it is missing, `run_app()` already falls back to the default
  browser.
- Server-side bookmarks ("Open in browser") are written inside the installed app folder, so that folder must be
  writable; a per-user install under `%LOCALAPPDATA%` is.
- Expected size (estimate, to be measured): installer about 100-150 MB, installed about 300 MB.

## 4. Approaches considered

| Approach | Trade-off | Decision |
|---|---|---|
| **A. Inno Setup installer with bundled R** | Familiar "Next, Next, Finish", shortcuts, uninstall entry, offline, no admin. Large file; unsigned, so SmartScreen warns once. | **Chosen** (Emre, 2026-12-14); also the path named in the original design. |
| B. Zip with the same folder | Easiest to build, but students often run files from inside the zip, no shortcut, no uninstall. | Rejected |
| C. Electron wrapper | Own window, but +~150 MB, unmaintained tooling, many new parts for little gain over Edge app mode. | Rejected |
| (dropped) Small installer that downloads R and packages | Breaks on campus network or CRAN outages; versions drift between students. | Dropped |

## 5. Design

### 5.1 Stop R when the window closes (package change)

In the Shiny server, track open sessions. When a session ends and no session is left, wait a short grace period
(about 10 seconds) and call `shiny::stopApp()` if still no session is open. The grace period keeps the server alive
across a page reload and across the existing "Open in browser" hand-off (the browser session starts before the Edge
window is closed). This applies to every way of starting the app (`run_app()`, RStudio Run App), which is also the
expected behaviour there. App plumbing only; no statistics in Shiny code. Covered by a test where feasible.

### 5.2 Build script

`scripts/build-exe.R` (run with `D:/R-4.6.1/bin/Rscript.exe scripts/build-exe.R`) produces a staging folder
`build/TestCompass/`:
- `R/`: copy of the R home without its `library/`, then a fresh `library/` holding base and recommended packages,
  the binary CRAN packages testcompass imports (recursively), and testcompass installed from this source tree.
- `TestCompass.vbs`: launcher that starts `R\bin\x64\Rscript.exe -e "testcompass::run_app()"` hidden
  (window style 0). `run_app()` opens the Edge app window as it does today; the app asks the language on first
  screen as it does today.
- Then it calls Inno Setup's compiler (`ISCC.exe`) on `installer/testcompass.iss`.

`build/` and `dist/` are git-ignored and build-ignored.

### 5.3 Installer

`installer/testcompass.iss`:
- `PrivilegesRequired=lowest`, install to `{localappdata}\Programs\TestCompass`.
- Wizard in Turkish and English. A language dialog opens first; Turkish is preselected (first `[Languages]`
  entry, `ShowLanguageDialog=yes`, `LanguageDetectionMethod=none`) (Emre, 2026-12-14).
- The chosen installer language is written to the launcher as the app's starting language
  (`run_app(lang = "tr")` or `"en"`); the student can still switch inside the app. (Builder's call, to check.)
- Desktop and Start-menu shortcuts run `wscript.exe "{app}\TestCompass.vbs"` with the TestCompass icon.
- Version taken from `DESCRIPTION`; output `dist/TestCompass-Setup-<version>.exe`.
- Uninstall removes the whole folder.

Clicking the shortcut twice starts a second, independent app (own R, own port, own window); each stops when its
window closes. Acceptable for students.

### 5.4 Student documents

- `installer/Windows-Kurulum.txt` (TR/EN): download, run, "More info → Run anyway" on the SmartScreen warning,
  open from the desktop icon.
- `installer/Mac-Kurulum.txt` (TR/EN): install R from CRAN, then
  `install.packages("remotes"); remotes::install_github("emresaglamci0/Test_Compass")` and
  `testcompass::run_app(lang = "tr")`.

### 5.5 Verification

On this PC: build, install, open from the shortcut, run the demo data through to the Word report, close the window
and confirm no `Rscript`/`R` process from the install folder remains, uninstall. A test on a computer that has never
had R (for example a student's or a lab PC) is needed before handing the file to Faruk; this PC cannot prove that.

## 6. Left to the builder

- The `.ico` for shortcuts (from `inst/app/www/testcompass.svg`).
- Which parts of the R home can be dropped to save space (docs, tests, i386 leftovers) without breaking R.
- Inno compression settings.
- Exact grace period and how session counting is implemented.
