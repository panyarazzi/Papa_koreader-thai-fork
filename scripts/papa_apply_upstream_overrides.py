#!/usr/bin/env python3
"""Reapply Papa-specific UI/Alt Status behavior after merging latest KOReader Thai."""

from pathlib import Path

ROOT = Path(__file__).resolve().parents[1]


def patch_once(relative_path, old, new, label):
    path = ROOT / relative_path
    text = path.read_text(encoding="utf-8")
    if new in text:
        return
    count = text.count(old)
    if count != 1:
        raise SystemExit(f"{label}: expected one anchor in {relative_path}, found {count}")
    path.write_text(text.replace(old, new, 1), encoding="utf-8")


# Keep the Alt Status bar in Noto Sans and preserve the tested 10 dp top offset.
cre_path = ROOT / "frontend/document/credocument.lua"
cre = cre_path.read_text(encoding="utf-8")
if 'header_font = "Noto Sans"' not in cre:
    if cre.count('header_font = "Sarabun"') == 1:
        cre = cre.replace('header_font = "Sarabun"', 'header_font = "Noto Sans"', 1)
    else:
        raise SystemExit("Alt Status font anchor not found in credocument.lua")
offset_marker = 'crengine.page.header.top.offset'
if offset_marker not in cre:
    anchor = '    self._document:adjustFontSizes(CanvasContext:getDPI())'
    if cre.count(anchor) != 1:
        raise SystemExit("Alt Status offset anchor not found in credocument.lua")
    offset = '''    self._document:adjustFontSizes(CanvasContext:getDPI())

    -- Preserve the verified 10 dp offset for the complete CRengine Alt Status bar.
    self._document:setIntProperty("crengine.page.header.top.offset",
        math.floor(10 * CanvasContext:getDPI() / 160 + 0.5))'''
    cre = cre.replace(anchor, offset, 1)
cre_path.write_text(cre, encoding="utf-8")


# Keep Sarabun as the application UI font while retaining the latest upstream
# Font implementation and fallback handling.
font_path = ROOT / "frontend/ui/font.lua"
font = font_path.read_text(encoding="utf-8")
font_marker = "-- Papa UI font override: Sarabun across menus, dialogs, settings and labels."
if font_marker not in font:
    anchor = 'if G_reader_settings and G_reader_settings:has("font_ui_fallbacks") then'
    if font.count(anchor) != 1:
        raise SystemExit("UI font insertion anchor not found")
    override = '''-- Papa UI font override: Sarabun across menus, dialogs, settings and labels.
local papa_sarabun_regular = "./fonts-thai/Sarabun/Sarabun-Regular.ttf"
local papa_sarabun_bold = "./fonts-thai/Sarabun/Sarabun-Bold.ttf"
_bold_font_variant[papa_sarabun_regular] = papa_sarabun_bold
_regular_font_variant[papa_sarabun_bold] = papa_sarabun_regular
Font.fontmap.cfont = papa_sarabun_regular
Font.fontmap.tfont = papa_sarabun_bold
Font.fontmap.smalltfont = papa_sarabun_bold
Font.fontmap.x_smalltfont = papa_sarabun_bold
Font.fontmap.ffont = papa_sarabun_regular
Font.fontmap.smallffont = papa_sarabun_regular
Font.fontmap.largeffont = papa_sarabun_regular
Font.fontmap.rifont = papa_sarabun_regular
Font.fontmap.pgfont = papa_sarabun_regular
Font.fontmap.scfont = papa_sarabun_regular
Font.fontmap.hpkfont = papa_sarabun_regular
Font.fontmap.hfont = papa_sarabun_regular
Font.fontmap.infont = papa_sarabun_regular
Font.fontmap.smallinfont = papa_sarabun_regular
Font.fontmap.infofont = papa_sarabun_regular
Font.fontmap.smallinfofont = papa_sarabun_regular
Font.fontmap.smallinfofontbold = papa_sarabun_bold
Font.fontmap.x_smallinfofont = papa_sarabun_regular
Font.fontmap.xx_smallinfofont = papa_sarabun_regular

'''
    font = font.replace(anchor, override + anchor, 1)
    font_path.write_text(font, encoding="utf-8")


# Use the bundled Sarabun font for the reader footer, independently of the
# Noto Sans font used by the CRengine Alt Status bar.
patch_once(
    "frontend/apps/reader/modules/readerfooter.lua",
    '    text_font_face = "./fonts/noto/NotoSans-Regular.ttf",',
    '    text_font_face = "./fonts-thai/Sarabun/Sarabun-Regular.ttf",',
    "Reader footer Sarabun default",
)


# Avoid passing unreadable fonts to crengine.registerFont().
fontlist_path = ROOT / "frontend/fontlist.lua"
fontlist = fontlist_path.read_text(encoding="utf-8")
fontlist_marker = 'logger.warn("FontList: skipping font with no readable face:", path)'
if fontlist_marker not in fontlist:
    old = '''        -- Add it to the list
        table.insert(self.fontlist, path)

        -- And into cached info table
        mark[path] = true
        if self.fontinfo[path] and (self.fontinfo[path].change == attr.change) then
            return
        end
        local fi = collectFaceInfo(path)
        if not fi or not next(fi) then return end
        fi.change = attr.change
        self.fontinfo[path] = fi
        mark.cache_dirty = true'''
    new = '''        -- Only expose fonts that FreeType can actually inspect.
        local cached = self.fontinfo[path]
        if cached and cached.change == attr.change then
            table.insert(self.fontlist, path)
            mark[path] = true
            return
        end

        local fi = collectFaceInfo(path)
        if not fi or not next(fi) then
            logger.warn("FontList: skipping font with no readable face:", path)
            return
        end

        fi.change = attr.change
        self.fontinfo[path] = fi
        table.insert(self.fontlist, path)
        mark[path] = true
        mark.cache_dirty = true'''
    if fontlist.count(old) != 1:
        raise SystemExit("FontList registration anchor not found exactly once")
    fontlist_path.write_text(fontlist.replace(old, new, 1), encoding="utf-8")


# Keep Android window/content-rect resize handling, while retaining the
# latest upstream open-book coroutine/progress behavior.
device_path = ROOT / "frontend/device/android/device.lua"
device = device_path.read_text(encoding="utf-8")
device_marker = "Android content/window geometry changed"
if device_marker not in device:
    anchor = "            elseif ev.code == C.APP_CMD_RESUME then"
    if device.count(anchor) != 1:
        raise SystemExit("Android resize event insertion anchor not found")
    resize = '''            elseif ev.code == C.APP_CMD_CONTENT_RECT_CHANGED
                or ev.code == C.APP_CMD_WINDOW_RESIZED then
                -- System bars may appear or disappear without a display
                -- configuration change. Refresh the framebuffer and UI geometry.
                logger.info("Android content/window geometry changed", ev.code)
                this.device.screen:resize()
                local new_size = this.device.screen:getSize()
                logger.info("Refreshing screen geometry to", new_size)
                local FileManager = require("apps/filemanager/filemanager")
                UIManager:broadcastEvent(Event:new("SetDimensions", new_size))
                UIManager:broadcastEvent(Event:new("ScreenResize", new_size))
                UIManager:broadcastEvent(Event:new("RedrawCurrentPage"))
                if FileManager.instance then
                    FileManager.instance:reinit(FileManager.instance.path,
                        FileManager.instance.focused_file)
                end
'''
    device_path.write_text(device.replace(anchor, resize + anchor, 1), encoding="utf-8")


# Fail early if the two requested Papa features were lost in the merge.
typeset = (ROOT / "frontend/apps/reader/modules/readertypeset.lua").read_text(encoding="utf-8")
listener = (ROOT / "frontend/apps/reader/modules/readercoptlistener.lua").read_text(encoding="utf-8")
if "Paragraph layout" not in typeset or "getCombinedStyleTweaksCss" not in typeset:
    raise SystemExit("Papa numeric paragraph controls are missing after upstream merge")
if "chapterTitleContent" not in listener and "addAdditionalHeaderContent" not in listener:
    raise SystemExit("Papa Alt Status chapter-title integration is missing after upstream merge")

print("Papa overrides applied: Sarabun UI/footer, Noto Alt Status, 10dp offset, font registration guard, Android resize handling.")
