-- Build identity for the PapaKoReader Rev.002 branch.
-- Android release workflows replace this file with run-specific values.
return {
    project = "KoReader-Thai-PapaKoReader",
    revision = "Rev.002",
    run_number = "not built",
    workstream = "Indent / Paragraph",
    branch = "KoReader-Thai-PapaKoReader_Rev.002",
    base_commit = "de8ecb0bfa5418e6154fea48c8ad47d736cdbc01",
    changeset_commit = "576f594e5e523e74ac1151444d79e7b1e8dfb0e5",
    source_reference = "Paragraph controls prototype from papa_koreader-thai_fork, commit 1ddcab35f569d66f87a94abcf90dca92946fb0a6",
    features = {
        "Per-book paragraph layout enable/disable.",
        "Adjustable first-line paragraph indentation in em units.",
        "Adjustable paragraph spacing in em units.",
        "Paragraph overrides are appended after existing Style Tweaks CSS.",
        "Paragraph layout settings are reapplied when the stylesheet changes.",
        "Guard Alt Status Bar until the first page number is available.",
        "Log reader-open coroutine failures to Android logcat for diagnosis.",
        "Show a modal book-opening dialog with the filename and loading percentage before the reader view appears.",
    },
    release_notes = {
        "Adds paragraph indentation and paragraph spacing controls to the Style menu.",
        "Settings are saved per book and default to disabled.",
        "Prevents an early Alt Status Bar page-number race from aborting document opening.",
        "Logs reader-open coroutine tracebacks to Android logcat.",
        "Restores the modal Opening book dialog with filename and staged loading percentage before showing the book page.",
        "No EPUB files or reading data are modified.",
    },
}
