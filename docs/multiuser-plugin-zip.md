# Papa_KoReader MultiUser Plugin ZIP

This package contains the existing `multiuser.koplugin` implementation, packaged as a KOReader user plugin.

## Important compatibility boundary

The plugin provides profile management UI and profile operations. **A plugin loaded after KOReader startup cannot, by itself, select a different DataStorage root before `settings.reader.lua`, DocSettings, history, and other storage paths are initialized.** Full per-profile data isolation therefore still requires a small, separately reviewed startup integration in the Papa_KoReader source.

This ZIP is not represented as a standalone full MultiUser solution until that startup integration is implemented and tested. Do not use it to switch profiles on a production reading setup yet.

## Data safety

- EPUB/PDF/book files are never copied, moved, renamed, or duplicated by profile creation.
- Profile cloning is limited to profile-owned settings and reading metadata handled by the plugin.
- Profile-specific sidecar handling must be verified before enabling non-default profiles.
- Keep an independent backup of existing KOReader settings before testing.

## Package layout

Extract the archive at the KOReader data root so that the plugin directory is:

`plugins/multiuser.koplugin/`

KOReader discovers user plugins in its data directory plugin path. If your installation uses a custom `extra_plugin_paths`, install the directory under that configured path instead.

## Current development status

This is a packaging and architecture migration step, not a claim that the current MultiUser runtime is fixed. The next implementation task is to isolate the minimum startup adapter from the old bootstrap and add tests for DataStorage selection before settings are opened.
