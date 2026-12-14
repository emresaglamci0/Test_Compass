# Windows Installer (.exe) Implementation Plan

> **For agentic workers:** REQUIRED SUB-SKILL: Use superpowers:subagent-driven-development or superpowers:executing-plans to implement this plan task-by-task. Steps use checkbox (`- [ ]`) syntax for tracking.

**Goal:** Build `dist/TestCompass-Setup-0.3.exe`, a per-user Windows installer that ships R + testcompass, opens the app in an Edge window from a desktop icon, and stops R when the window closes.

**Architecture:** A small package change stops the Shiny server when the last session has been gone for 10 s. A build script stages a trimmed copy of `D:/R-4.6.1` with only the needed packages plus a hidden VBScript launcher; Inno Setup wraps the staging folder into one installer with a Turkish/English language dialog.

**Tech Stack:** R 4.6.1, shiny, later (already installed as a shiny dependency), VBScript, Inno Setup 6.

**Spec:** `docs/superpowers/specs/2026-12-14-windows-exe-design.md`

## Global Constraints

- R is called by full path: `D:/R-4.6.1/bin/Rscript.exe`; put R code with `~` or `<-` in a script file.
- Windows only; no Mac/Linux installer, no code signing, no auto-update, no CRAN work.
- `PrivilegesRequired=lowest`; install dir `{localappdata}\Programs\TestCompass`.
- Installer language dialog first, Turkish preselected; chosen language becomes the app's starting language.
- Closing the last app window stops R after a grace period of 10 seconds.
- Bundle only testcompass, its recursive Imports and R's base/recommended packages.
- Inno Setup 6 is installed on drive `D:` (approved by Emre).
- No statistical logic in Shiny code; every user-facing string in the app goes through `inst/i18n/messages.csv` (en + tr).
- `build/` and `dist/` are git-ignored and build-ignored; `installer/` is build-ignored.

## Review Focus

1. Windows user name with a space or Turkish letters (`C:\Users\Ayşe Yılmaz\...`): the launcher must still start R. → Task 4 Step 4 installs into such a path.
2. A student who already has R and packages in `~\AppData\Local\R\win-library`: the bundled app must load only bundled packages. → Task 2 launcher pins `.libPaths(.Library)`; Task 4 Step 3 checks it.
3. Page reload or "Open in browser" hand-off within 10 s must not kill the server. → Task 1 tests.
4. Running the app tests (`shiny::testServer`) must not stop or break anything when sessions end outside a running app. → Task 1 test `stopper only stops a running app`.
5. Double-click twice: two independent apps, each stops on close. → Task 4 Step 2.

---

### Task 1: Stop the app when the last session ends

**Files:**
- Modify: `R/run_app.R` (add internal `idle_stopper()`)
- Modify: `inst/app/app.R` (create one stopper per app process; open/close per session)
- Modify: `DESCRIPTION` (add `later` to Imports; it is already installed as a shiny dependency, so no new install)
- Test: `tests/testthat/test-run_app.R` (new)

**Interfaces:**
- Produces: `idle_stopper(grace = 10, stop = <fn>, schedule = later::later)` → list with `open()` and `close()`; internal (not exported). Default `stop` is `function() if (shiny::isRunning()) shiny::stopApp()`.

- [ ] **Step 1: Write the failing tests** in `tests/testthat/test-run_app.R`, with a fake scheduler that records callbacks and a fake stop that counts calls:

```r
fake <- function() {
  e <- new.env(); e$jobs <- list(); e$stops <- 0
  e$schedule <- function(f, delay) { e$jobs[[length(e$jobs) + 1]] <- list(f = f, delay = delay) }
  e$stop <- function() e$stops <- e$stops + 1
  e
}
test_that("last session closing stops the app after the grace period", {
  e <- fake(); s <- idle_stopper(grace = 10, stop = e$stop, schedule = e$schedule)
  s$open(); s$close()
  expect_equal(e$jobs[[1]]$delay, 10)
  e$jobs[[1]]$f(); expect_equal(e$stops, 1)
})
test_that("a session opened within the grace period keeps the app alive (reload, open in browser)", {
  e <- fake(); s <- idle_stopper(stop = e$stop, schedule = e$schedule)
  s$open(); s$close(); s$open()
  e$jobs[[1]]$f(); expect_equal(e$stops, 0)
})
test_that("closing one of two sessions does not stop the app", {
  e <- fake(); s <- idle_stopper(stop = e$stop, schedule = e$schedule)
  s$open(); s$open(); s$close()
  for (j in e$jobs) j$f(); expect_equal(e$stops, 0)
})
test_that("stopper only stops a running app", {
  s <- idle_stopper(schedule = function(f, delay) f())
  expect_silent({ s$open(); s$close() })
})
```

- [ ] **Step 2: Run** `D:/R-4.6.1/bin/Rscript.exe -e "devtools::test(filter = 'run_app')"` (from a script file) — Expected: FAIL, `idle_stopper` not found.
- [ ] **Step 3: Implement `idle_stopper()`** in `R/run_app.R`: a closure holding an open-session count; `close()` decrements and, when it reaches 0, schedules a check after `grace` seconds that calls `stop()` only if the count is still 0.
- [ ] **Step 4: Wire it in `inst/app/app.R`:** before `server`, `idle <- testcompass:::idle_stopper()`; first lines of `server`: `idle$open(); session$onSessionEnded(idle$close)`. Add `later` to `DESCRIPTION` Imports.
- [ ] **Step 5: Run the full suite** — Expected: all new tests PASS; only the 2 known `.sav` failures in `test-read_data.R` (haven 2.6.0) remain.
- [ ] **Step 6: Manual check:** `testcompass::run_app()` from a script after `devtools::install()`; close the Edge window; the Rscript process exits within ~15 s.
- [ ] **Step 7: Commit** `feat: stop the app when the last window closes`.

### Task 2: Launcher and staging build script

**Files:**
- Create: `installer/TestCompass.vbs`
- Create: `installer/testcompass.ico` (from `inst/app/www/testcompass.svg`; use `magick` or `rsvg` if installed, otherwise any converter — one-time, committed)
- Create: `scripts/build-exe.R`
- Modify: `.gitignore` (`build/`, `dist/`), `.Rbuildignore` (`^build$`, `^dist$`, `^installer$`)

**Interfaces:**
- Produces: staging folder `build/TestCompass/` containing `R/` (trimmed R home), `TestCompass.vbs`, `testcompass.ico`. Launcher reads `lang.txt` next to itself (`tr`/`en`, default `tr` if missing).

- [ ] **Step 1: Write `installer/TestCompass.vbs`:** resolves its own folder, reads `lang.txt`, runs hidden (window style 0, no wait) `"<root>\R\bin\x64\Rscript.exe" --vanilla -e ".libPaths(.Library); testcompass::run_app(lang = '<lang>')"`. Every path quoted.
- [ ] **Step 2: Write `scripts/build-exe.R`:**
  - wipe and create `build/TestCompass/`;
  - copy `R.home()` without `library/`, `doc/manual`, `tests/` (builder may drop more if R still starts);
  - packages = base/recommended (`installed.packages(.Library, priority = c("base","recommended"))`) ∪ `tools::package_dependencies(<Imports from DESCRIPTION>, db = installed.packages(), which = c("Depends","Imports","LinkingTo"), recursive = TRUE)` ∪ the Imports themselves; copy each from its installed location into `build/TestCompass/R/library/` (offline, same versions the tests ran against);
  - `R CMD INSTALL` this source tree into that library using the staged `R/bin/R.exe`;
  - copy `installer/TestCompass.vbs` and `installer/testcompass.ico`; print the staging size.
- [ ] **Step 3: Run** `D:/R-4.6.1/bin/Rscript.exe scripts/build-exe.R` — Expected: finishes, prints size; `build/TestCompass/R/library/testcompass` exists.
- [ ] **Step 4: Smoke test the staging folder:** write `tr` to `build/TestCompass/lang.txt`, double-click `TestCompass.vbs` — Expected: no console window, Edge app window opens in Turkish; closing it ends the staged `Rscript.exe` within ~15 s (check with `Get-Process Rscript -ErrorAction SilentlyContinue | Select Path`).
- [ ] **Step 5: Commit** `build: staging script and hidden launcher for the Windows installer`.

### Task 3: Inno Setup installer

**Files:**
- Create: `installer/testcompass.iss`
- Modify: `scripts/build-exe.R` (call `ISCC.exe` at the end)

**Interfaces:**
- Consumes: `build/TestCompass/` from Task 2.
- Produces: `dist/TestCompass-Setup-<Version from DESCRIPTION>.exe`.

- [ ] **Step 1: Install Inno Setup 6** from the official site (jrsoftware.org) to `D:/Inno Setup 6/` (approved). Verify `D:/Inno Setup 6/ISCC.exe` exists.
- [ ] **Step 2: Write `installer/testcompass.iss`:**
  - `AppName=TestCompass`, `AppVersion` passed by `/DAppVersion=...`, `PrivilegesRequired=lowest`, `DefaultDirName={localappdata}\Programs\TestCompass`, `DisableProgramGroupPage=yes`, `OutputDir=..\dist`, `OutputBaseFilename=TestCompass-Setup-{#AppVersion}`, `SetupIconFile=testcompass.ico`, `UninstallDisplayIcon={app}\testcompass.ico`, `ShowLanguageDialog=yes`, `LanguageDetectionMethod=none`;
  - `[Languages]`: `turkish` (`compiler:Languages\Turkish.isl`) first, then `english` (`compiler:Default.isl`);
  - `[Files]`: `..\build\TestCompass\*` recursesubdirs;
  - `[Icons]`: Start menu and desktop (desktop as a default-checked task) → `{sys}\wscript.exe`, parameters `"{app}\TestCompass.vbs"`, icon `{app}\testcompass.ico`;
  - `[Code]`: on `ssPostInstall`, `SaveStringToFile(ExpandConstant('{app}\lang.txt'), 'tr' or 'en' from ActiveLanguage, False)`;
  - `[UninstallDelete]`: `{app}` (removes bookmarks and lang.txt);
  - `[Run]`: optional "Launch TestCompass" checkbox at the end.
- [ ] **Step 3: Call ISCC from `scripts/build-exe.R`** with `/DAppVersion=<DESCRIPTION Version>`; fail loudly if `ISCC.exe` is missing.
- [ ] **Step 4: Run the build** — Expected: `dist/TestCompass-Setup-0.3.exe` exists; record its size.
- [ ] **Step 5: Commit** `build: Inno Setup installer with Turkish/English language dialog`.

### Task 4: Student notes and end-to-end check

**Files:**
- Create: `installer/Windows-Kurulum.txt` (Turkish first, then English): download, run, SmartScreen "Ek bilgi → Yine de çalıştır", choose language, open from desktop icon, close the window to quit, uninstall from Apps.
- Create: `installer/Mac-Kurulum.txt` (Turkish first, then English): install R from cran.r-project.org, then run
  `install.packages("remotes"); remotes::install_github("emresaglamci0/Test_Compass")` and `testcompass::run_app(lang = "tr")`.
- Modify: `README.md`, `README.tr.md` (one short "Windows installer" paragraph pointing to the notes)

- [ ] **Step 1: Write both notes and the README paragraphs.**
- [ ] **Step 2: Install with Turkish, open from the desktop icon, run the demo data to the Word report; double-click the icon twice** — Expected: two windows; closing each ends its own Rscript within ~15 s; no `Rscript.exe` from `%LOCALAPPDATA%\Programs\TestCompass` remains.
- [ ] **Step 3: Library isolation** — with Emre's own R library present, in the app's R run `.libPaths()` via a temporary debug print or `Get-Process` path check — Expected: only `...\TestCompass\R\library`.
- [ ] **Step 4: Path with space and Turkish letters** — install with English to a custom folder `C:\Users\<user>\AppData\Local\Programs\Test Ağaç Ş\` — Expected: app opens in English and works.
- [ ] **Step 5: Uninstall** from Windows Apps — Expected: folder and shortcuts gone.
- [ ] **Step 6: Commit** `docs: Windows and Mac install notes for students`.
- [ ] **Step 7: Tell Emre** the installer size and that a test on a PC that never had R is still needed before handing it to Faruk.
