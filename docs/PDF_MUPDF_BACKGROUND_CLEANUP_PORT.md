# PDF / MuPDF Background Cleanup Integration

## Baseline

- Papa application baseline: `f0965a537ede8f0d80e63920b06c477b13be17dd` (APK #33).
- Working branch: `work/pdf-mupdf-background-cleanup`.
- Papa's current `koreader-base` submodule revision: `93333a2` (MuPDF 1.26.12).
- Upstream comparison revision: `cd97cfb` (MuPDF 1.28.6).

This branch is intentionally based on APK #33. Do not rebase it onto upstream main or replace Papa's application tree wholesale.

## Source audit findings

Papa's base revision contains an `isolate_smask` member in `DrawContext` and exposes `setIsolateSMask()` in Lua, but its MuPDF rendering path does not consume that flag. The wrapper currently exposes ordinary draw/bbox devices and page rendering only.

The upstream implementation evolved in distinct steps:

1. `2540fbf` — add an isolated SMask device and connect the DrawContext flag to page rendering.
2. `94e3e35` — rename the feature to background cleanup and detect SMask pages before using the special device.
3. `a24ce8e` — correct device reference counting and close/drop lifetime handling.
4. `a781324` — extend detection from SMask to both `/SMask` and `/Mask`, using a transparency-mask device.

The final upstream implementation changes these interfaces together:
- `drawcontext.h` and `ffi/drawcontext.lua`
- `ffi/mupdf.lua` and `ffi/mupdf_h.lua`
- `wrap-mupdf.c` and `wrap-mupdf.h`
- `ffi-cdecl/wrap-mupdf_cdecl.c`

The application layer must also set the new DrawContext option when rendering PDF pages. These changes must be treated as one ABI/API unit; changing only the Lua flag or only the C wrapper is unsafe.

## Integration constraints

- Preserve Papa's current MuPDF baseline until compatibility with its exact headers and ABI is demonstrated.
- Do not copy the complete upstream `koreader-base` tree or advance the submodule pointer as a shortcut. The compared base revisions are separated by hundreds of commits and include unrelated changes.
- Preserve Papa's existing DrawContext layout where possible. In particular, do not import upstream saturation fields or unrelated MuPDF API changes without a separate compatibility review.
- Preserve Papa application changes: Alt Status Bar chapter display, Sarabun UI, Android rotation/key handling, G7S key-repeat suppression, and existing PDF behavior.
- The background-cleanup device must retain the wrapped device correctly, close it exactly once, and drop references on all success/error paths.
- The page detector must cover both `/SMask` and `/Mask` resources without changing normal PDF rendering when the option is disabled.

## Required implementation sequence

1. Port the final transparency-mask wrapper and its lifetime handling to the exact Papa base source revision.
2. Keep the DrawContext C/FFI structure layout synchronized; add a backward-compatible Lua setter alias if needed.
3. Wire the option from Papa's document rendering layer.
4. Regenerate/check FFI declarations from the same headers; do not hand-wave ABI compatibility.
5. Build the native MuPDF wrapper against the pinned MuPDF 1.26.12 headers. If the required internal API is unavailable, stop and prepare a narrowly scoped base upgrade proposal instead of silently advancing the submodule.
6. Run native/unit checks and the Android ARM64 build before requesting device tests.

## Validation matrix

- Ordinary PDF without transparency masks, option off and on.
- PDF with `/SMask`, option off and on.
- PDF with `/Mask`, option off and on.
- Grayscale and color rendering.
- Full-page and partial/tiled rendering.
- Zoom and page rotation.
- Repeated page open/close and render failure paths to detect device lifetime errors.
- Regression checks for the existing Papa PDF baseline and G7S controls.

## Current status

Branch created from APK #33. This commit records the source-audit result and the safe integration boundary only. No runtime code, submodule pointer, APK, or release artifact has been changed or built yet. The next code step requires writable access to the exact `captainboto/koreader-base` submodule source (or an explicitly approved Papa-owned base fork); the connected GitHub source access could read the matching mirror commit but could not fetch the configured fork's file content.
