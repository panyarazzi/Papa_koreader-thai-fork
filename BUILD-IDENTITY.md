# Build Identity — KoReader-Thai-PapaKoReader

## Rev.002 — Indent / Paragraph

- **Project:** KoReader-Thai-PapaKoReader
- **Revision:** Rev.002
- **Workstream:** Indent / Paragraph
- **Branch:** KoReader-Thai-PapaKoReader_Rev.002
- **Base commit:** de8ecb0bfa5418e6154fea48c8ad47d736cdbc01 (stable APK #24 baseline)
- **Changeset head:** 576f594e5e523e74ac1151444d79e7b1e8dfb0e5
- **Prototype source:** papa_koreader-thai_fork, commit 1ddcab35f569d66f87a94abcf90dca92946fb0a6 (selective port; not copied wholesale)
- **Build Identity source:** Rev.001, implemented in the same project.
- **APK workflow run:** Populated by GitHub Actions when the APK is built.

### Features

- Per-book paragraph layout enable/disable.
- Adjustable first-line indentation (0–5 em).
- Adjustable paragraph spacing (0–5 em).
- Custom paragraph CSS is appended after existing Style Tweaks CSS.
- Paragraph settings are reapplied when the stylesheet changes.
- Guards the Alt Status Bar until the first page number is available, preventing an early nil page-number calculation.
- Logs reader-open coroutine tracebacks to Android logcat as well as stderr.
- Restores the modal “Opening book…” dialog with the selected filename and percentage before the reader page is displayed.
- Settings default to disabled and are saved per book.

### Artifact naming

Both the ZIP archive and the APK inside it use the same name:

- KoReader-Thai-PapaKoReader_Rev.002#RUN.zip
- KoReader-Thai-PapaKoReader_Rev.002#RUN.apk

RUN is replaced with the GitHub Actions workflow run number.

### Release notes

Rev.002 adds per-book paragraph layout controls to the Style menu. The reader can enable the custom layout and set first-line indentation and paragraph spacing in em units. The feature is off by default. It also guards an early Alt Status Bar page-number race, records reader-open coroutine failures in Android logcat, and restores the modal book-opening dialog with filename and loading percentage before the book page appears. Existing EPUB content and reading data are not modified.

### Test status

- Static source checks completed for settings persistence, CSS integration, menu wiring, and numeric input handling.
- macOS Run #58 built both architectures successfully, but the testfront stage failed on two front-end tests: readerfooter and textboxwidget (74/76 passed on each architecture).
- No Android APK or device validation has yet been completed for Rev.002.
