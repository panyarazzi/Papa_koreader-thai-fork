# Release Notes — KoReader-Thai-PapaKoReader Rev.002

**Workstream:** Indent / Paragraph

- Adds per-book paragraph layout controls to the Style menu.
- Allows the reader to enable or disable the custom paragraph layout.
- Allows first-line indentation and paragraph spacing to be adjusted independently in em units (0–5 em).
- Saves these values per book.
- Reapplies the paragraph CSS after existing Style Tweaks CSS and when the stylesheet changes.
- Guards the Alt Status Bar during the brief interval before the first page number is available.
- Sends reader-open coroutine tracebacks to Android logcat, rather than relying on stderr alone.
- Restores the modal “Opening book…” dialog, showing the selected filename and loading percentage before the reader page appears.
- The feature is disabled by default.
- Does not copy, move, or modify EPUB files or reading-progress data.

**Build identity:** Help > About displays the project, revision, GitHub Actions run number, workstream, and build-specific changes.
