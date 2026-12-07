# Papa_KoReader MultiUser Plugin ZIP

This archive contains **both required parts** of the MultiUser feature:

- `plugins/multiuser.koplugin/`: profile-management interface and operations.
- `plugins/profiles.koplugin/`: inert replacement for KOReader's legacy preset-based Profiles plugin. This is required so the old `New` / `New with current book setting` menu is not left active alongside MultiUser.
- `patches/1-multiuser.lua`: early startup adapter. It reads the selected profile and redirects KOReader's DataStorage before reader settings are opened, and makes the shared plugin directory visible to profile-specific plugin discovery.

A plugin loaded only after startup cannot redirect DataStorage retroactively. The startup adapter is therefore required; the ZIP is intentionally a plugin-plus-adapter package, not a plugin-only archive.

## Install

1. Exit KOReader completely.
2. Back up the existing KOReader data folder.
3. Download the `papa-multiuser-install` GitHub Actions artifact and extract that downloaded archive **once** directly into the KOReader data root, preserving its folder structure. The artifact itself contains `plugins/`, `patches/`, and the README at its root; there is no second ZIP inside it. The result must contain:
   - `<KOReader data root>/plugins/multiuser.koplugin/main.lua`
   - `<KOReader data root>/plugins/profiles.koplugin/main.lua`
   - `<KOReader data root>/patches/1-multiuser.lua`
4. Start KOReader. The build must use the standard early `userpatch.applyPatches(userpatch.early)` startup sequence. The adapter is loaded from the data folder's `patches` directory. It preserves KOReader's original patch processing at every lifecycle phase and then applies the active profile's own patches. It replaces both the bundled `multiuser` plugin and the legacy `profiles` plugin with the two data-root copies.
5. Open the Profiles menu. Create a new profile, then switch to it. Switching restarts the Android Activity so the next startup initializes DataStorage against the selected profile.

If the app is an F-Droid flavor, KOReader's upstream userpatch loader intentionally disables user patches; this package's startup adapter will not run there. Do not assume this package works on a build that disables user patches.

## Data layout and safety

- The default profile continues using the existing KOReader data root.
- Additional profiles use `<KOReader data root>/users/<profile name>/`.
- Books remain in their existing shared Books folders. The adapter does not copy, move, rename, or duplicate EPUB/PDF files.
- Profile cloning copies only profile data managed by the plugin (settings, history, document metadata sidecars, fonts and style tweaks). Sidecar metadata may refer to shared book paths; book files themselves are not copied.
- The adapter keeps the MultiUser plugin discoverable from the shared data-root plugin folder when a non-default profile is active.
- Keep a separate backup before testing. Do not delete the old data folder or the ZIP after installation.

## What this package does not claim

A successful ZIP build validates packaging and archive integrity only. It does not prove runtime compatibility on every Android device. In particular, Android Activity recreation and per-profile metadata behavior must be verified on the target device before relying on profile switching for important reading progress.
