-- Generated at workflow runtime from GitHub Actions metadata.
-- The run number is unique per workflow and is embedded into the APK.
return {
    label = "papa_koreader-thai-#BUILD_RUN_NUMBER",
    run_id = "BUILD_RUN_ID",
    notes = [[
- Added a "Paragraph layout" submenu to the main Style menu.
- Added per-book controls for paragraph first-line indentation and paragraph spacing.
- Added an enable/disable switch; settings are saved with the current book.
- Default values: 1.50em first-line indent and 0.50em paragraph spacing.
- CSS is applied deterministically after the existing style tweaks; paragraph top margin is reset to avoid unintended extra gaps.
- Based on the APK24 known-good source baseline; no document engine or native rendering code was changed for this feature.
    ]],
}
