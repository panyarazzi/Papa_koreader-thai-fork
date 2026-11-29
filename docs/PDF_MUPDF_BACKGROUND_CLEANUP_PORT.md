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


## Detailed upstream port delta (verified commit patches)

The four upstream commits were inspected individually. The final API is not the first SMask prototype:

- `2540fbf1ce66fd5c50d6228ceb5f78900254c462`: prototype adds `isolate_smask`, a custom SMask device, and an FFI entry point. It wraps every page render when the flag is set and falls back to ordinary rendering if device creation fails.
- `94e3e35b14633c57a45321a1ff95e39d0f647923`: changes the public option to `background_cleanup`, gates the special device on page SMask detection, and propagates the option to the k2pdfopt page-pix path.
- `a24ce8ebdea38b75595b96bc8500df52811c9165`: fixes ownership. The wrapper takes a reference to the underlying device, closes it from the wrapper close callback, and drops it from the wrapper drop callback. Lua then drops its original reference after wrapper creation and runs/close/drops the wrapper exactly once.
- `a7813244c5036c1b65692a613503679190b9bafe`: renames the interface to transparency-mask terminology, detects both `PDF_NAME(SMask)` and `PDF_NAME(Mask)`, and uses `mupdf_close_device` (a bool-returning exception-safe wrapper) rather than calling raw close from Lua.

### Final upstream C/FFI interface to port

- `mupdf_new_transparency_mask_device(ctx, dev)`
- `mupdf_page_has_transparency_mask(ctx, page)`
- `mupdf_close_device(ctx, dev)`
- `mupdf_run_page(ctx, page, dev, transform, cookie)` returns success/failure as bool
- Lua DrawContext field: `bool background_cleanup`
- Lua API: `setBackgroundCleanup(bool)` / `getBackgroundCleanup()`

The final C device wraps the base device via `fz_keep_device`; its close/drop callbacks forward to the wrapped device. Its `fill_image` callback paints the image mask to the wrapped device, and the page detector scans the page resource XObject dictionary for either `/SMask` or `/Mask`.

### Important integration caveats

1. The initial prototype's fallback behavior must not be copied blindly into the final port. The final implementation treats failure to create the transparency-mask device as an error and uses explicit reference-count ownership.
2. The `DrawContext` layout must be identical in C and LuaJIT FFI. Papa's existing structure differs from the final upstream structure (Papa's legacy `isolate_smask` field vs upstream's `saturation` plus `background_cleanup` layout), so field order and size must be checked against the exact Papa base headers before changing either side.
3. The upstream detector uses MuPDF PDF internals (`pdf_page_from_fz_page`, resource XObject lookup, `PDF_NAME(SMask)`, `PDF_NAME(Mask)`). Availability and signatures must be verified against the exact MuPDF headers bundled by Papa; the failed attempt to read the nested MuPDF submodule means this compatibility point remains unverified.
4. The upstream patch also adjusts k2pdfopt's `getPagePix` call signature to pass the background-cleanup option. Papa's call sites must be enumerated before porting; otherwise that rendering path may remain inconsistent.
5. The final upstream wrapper introduces a bool-returning wrapper macro for exception-safe void operations. Papa's existing wrapper macro uses a sentinel `void*` return convention for void functions. Do not mix the two conventions or leave generated cdecl declarations stale.

### Work completed in this step

The final upstream commit patches are now recorded above. This is a source-level port specification, not a claim that the native code has been integrated or compiled. The remaining blocker is write access to a Papa-controlled `koreader-base` fork (or another explicitly approved writable base repository) and access to its pinned MuPDF submodule sources. The application branch remains based on APK #33 and unchanged apart from documentation.
