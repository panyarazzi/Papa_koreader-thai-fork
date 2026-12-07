--[[
MultiUser patch for KOReader
File: koreader/patches/1-multiuser.lua
--]]

local lfs = require("libs/libkoreader-lfs")

local function loadLuaTable(path)
    local f = io.open(path, "r")
    if not f then return nil end
    local content = f:read("*a")
    f:close()
    if type(content) ~= "string" or content == "" then return nil end
    local fn = loadstring("return " .. content, "@" .. path)
    if not fn then return nil end
    local ok, result = pcall(fn)
    if not ok or type(result) ~= "table" then return nil end
    return result
end

local function saveLuaTable(path, tbl)
    local f = io.open(path, "w")
    if not f then return false end
    f:write("{\n")
    for k, v in pairs(tbl) do
        if type(v) == "string" then
            f:write(string.format('    [%q] = %q,\n', k, v))
        elseif type(v) == "boolean" then
            f:write(string.format('    [%q] = %s,\n', k, tostring(v)))
        elseif type(v) == "number" then
            f:write(string.format('    [%q] = %s,\n', k, tostring(v)))
        end
    end
    f:write("}\n")
    f:close()
    return true
end

local function mkdir_p(path)
    if lfs.attributes(path, "mode") == "directory" then return true end
    local parts = {}
    for part in path:gmatch("[^/]+") do table.insert(parts, part) end
    local current = path:sub(1,1) == "/" and "/" or ""
    for _, part in ipairs(parts) do
        current = current .. part .. "/"
        if lfs.attributes(current, "mode") ~= "directory" then
            lfs.mkdir(current)
        end
    end
    return lfs.attributes(path, "mode") == "directory"
end

local isAndroid, android = pcall(require, "android")

local function getKOReaderBaseDir()
    local ko_home = os.getenv("KO_HOME")
    if ko_home and ko_home ~= "" then
        return ko_home
    end
    if isAndroid then
        -- The launcher normally returns /storage/emulated/0. Do not let a
        -- missing JNI path abort reader.lua before the UI can start.
        local ok, external_path = pcall(android.getExternalStoragePath)
        if ok and type(external_path) == "string" and external_path ~= "" then
            return external_path .. "/koreader"
        end
        local DS = package.loaded["datastorage"]
        if DS and type(DS.getDataDir) == "function" then
            local ds_ok, data_dir = pcall(DS.getDataDir, DS)
            if ds_ok and type(data_dir) == "string" and data_dir ~= "" then
                return data_dir
            end
        end
        return lfs.currentdir() or "."
    end
    if os.getenv("UBUNTU_APPLICATION_ISOLATION") then
        local app_id = os.getenv("APP_ID")
        local package_name = app_id:match("^(.-)_")
        return string.format("%s/%s", os.getenv("XDG_DATA_HOME"), package_name)
    end
    if os.getenv("APPIMAGE") or os.getenv("FLATPAK") or os.getenv("KO_MULTIUSER") then
        if os.getenv("XDG_CONFIG_HOME") then
            local xdg = os.getenv("XDG_CONFIG_HOME")
            if lfs.attributes(xdg, "mode") ~= "directory" then
                lfs.mkdir(xdg)
            end
            return string.format("%s/%s", xdg, "koreader")
        end
        local user_rw = string.format("%s/%s", os.getenv("HOME"), jit.os == "OSX" and "Library/Application Support" or ".config")
        if lfs.attributes(user_rw, "mode") ~= "directory" then
            lfs.mkdir(user_rw)
        end
        return string.format("%s/%s", user_rw, "koreader")
    end
    return "."
end

local base_dir = getKOReaderBaseDir()
if base_dir == "." then
    local cwd = lfs.currentdir()
    if cwd and cwd ~= "" then
        base_dir = cwd
    end
end
if base_dir ~= "." and lfs.attributes(base_dir, "mode") ~= "directory" then
    local created = mkdir_p(base_dir)
    if not created then
        local DS = package.loaded["datastorage"]
        local ok, data_dir = false, nil
        if DS and type(DS.getDataDir) == "function" then
            ok, data_dir = pcall(DS.getDataDir, DS)
        end
        if ok and type(data_dir) == "string" and data_dir ~= "" then
            base_dir = data_dir
        else
            base_dir = lfs.currentdir() or "."
        end
    end
end

local users_file = base_dir .. "/users.lua"
local users_data = loadLuaTable(users_file)

if not users_data then
    users_data = { current = "default" }
    saveLuaTable(users_file, users_data)
end

local current_user = users_data.current
local invalid_profile_name = type(current_user) ~= "string"
    or current_user == "" or current_user == "." or current_user == ".."
    or current_user:match('[/\\:*?"<>|%z]') ~= nil
if invalid_profile_name then
    current_user = "default"
    users_data.current = current_user
    saveLuaTable(users_file, users_data)
end

MULTIUSER_CURRENT    = current_user
MULTIUSER_BASE_DIR   = base_dir
MULTIUSER_USERS_FILE = users_file

-- Android declares canRestart=false because KOReader normally exits when its
-- NativeActivity is closed. Recreate the NativeActivity instead: Android starts
-- a fresh native-app-glue/Lua session without asking the user to relaunch.
if isAndroid then
    MULTIUSER_RECREATE_ANDROID_ACTIVITY = function()
        local ffi = require("ffi")
        local activity = android.app.activity
        if not activity or activity.clazz == nil or activity.vm == nil then
            return false, "Android Activity/JVM is unavailable"
        end

        local jvm = activity.vm
        local env = ffi.new("JNIEnv*[1]")
        local status = jvm[0].GetEnv(jvm, ffi.cast("void**", env), 0x00010006)
        local attached_here = false
        if status == -2 then -- JNI_EDETACHED
            status = jvm[0].AttachCurrentThread(jvm, env, nil)
            if status ~= 0 then
                return false, "Could not attach to the Android JVM"
            end
            attached_here = true
        elseif status ~= 0 then
            return false, "Could not access the Android JVM"
        end

        local jni = env[0]
        local clazz = jni[0].GetObjectClass(jni, activity.clazz)
        local method = jni[0].GetMethodID(jni, clazz, "recreate", "()V")
        if method == nil then
            local exception = jni[0].ExceptionOccurred(jni)
            if exception ~= nil then
                jni[0].ExceptionClear(jni)
                jni[0].DeleteLocalRef(jni, exception)
            end
            jni[0].DeleteLocalRef(jni, clazz)
            if attached_here then jvm[0].DetachCurrentThread(jvm) end
            return false, "Android Activity.recreate() is unavailable"
        end

        jni[0].CallVoidMethod(jni, activity.clazz, method)
        local exception = jni[0].ExceptionOccurred(jni)
        if exception ~= nil then
            -- Preserve the Java exception details for the profile-switch
            -- dialog. ExceptionDescribe alone only writes to logcat, which
            -- is not practical for users to retrieve on e-ink devices.
            jni[0].ExceptionDescribe(jni)
            jni[0].ExceptionClear(jni)

            local exception_detail
            local detail_ok, detail = pcall(function()
                local exception_class = jni[0].GetObjectClass(jni, exception)
                if exception_class == nil then return nil end
                local to_string = jni[0].GetMethodID(
                    jni, exception_class, "toString", "()Ljava/lang/String;"
                )
                local result
                if to_string ~= nil then
                    local message = jni[0].CallObjectMethod(jni, exception, to_string)
                    if message ~= nil then
                        local chars = jni[0].GetStringUTFChars(jni, message, nil)
                        if chars ~= nil then
                            result = ffi.string(chars)
                            jni[0].ReleaseStringUTFChars(jni, message, chars)
                        end
                        jni[0].DeleteLocalRef(jni, message)
                    end
                end
                jni[0].DeleteLocalRef(jni, exception_class)
                return result
            end)
            if detail_ok and type(detail) == "string" and detail ~= "" then
                exception_detail = detail
            end

            jni[0].DeleteLocalRef(jni, exception)
            jni[0].DeleteLocalRef(jni, clazz)
            if attached_here then jvm[0].DetachCurrentThread(jvm) end
            return false, "Android Activity recreation failed"
                .. (exception_detail and (": " .. exception_detail) or "")
        end

        jni[0].DeleteLocalRef(jni, clazz)
        if attached_here then jvm[0].DetachCurrentThread(jvm) end
        return true
    end
end

local is_default_user = current_user == "default"

if not is_default_user then
local user_data_dir = base_dir .. "/users/" .. current_user
local profile_dirs_ok = mkdir_p(user_data_dir)
for _, sub in ipairs({
    "cache", "clipboard", "data", "data/dict", "data/tessdata", "ota",
    "plugins", "patches", "screenshots", "settings", "fonts", "styletweaks",
    "docsettings", "hashdocsettings", "history",
}) do
    if not mkdir_p(user_data_dir .. "/" .. sub) then
        profile_dirs_ok = false
        break
    end
end
if not profile_dirs_ok then
    -- Keep the stock DataStorage root active if a profile directory cannot
    -- be prepared; a broken profile must never prevent the reader from booting.
    MULTIUSER_CURRENT = "default"
    return
end

local function patchDataStorage(DS)
    DS.getDataDir = function(self) return user_data_dir end
end

if package.loaded["datastorage"] then
    patchDataStorage(package.loaded["datastorage"])
else
    local orig_loader = package.preload["datastorage"]
    package.preload["datastorage"] = function()
        package.preload["datastorage"] = orig_loader
        local DS = require("datastorage")
        patchDataStorage(DS)
        package.loaded["datastorage"] = DS
        package.preload["datastorage"] = function() return DS end
        return DS
    end
end

local userpatch = package.loaded["userpatch"]
if userpatch then
    local orig_applyPatches = userpatch.applyPatches
    local user_patch_dir = user_data_dir .. "/patches"
    local ok_sort, sort = pcall(require, "sort")
    local natsort = ok_sort and sort.natsort_cmp() or nil

    local function runUserPatches(dir, priority)
        if lfs.attributes(dir, "mode") ~= "directory" then return end
        local patches = {}
        for entry in lfs.dir(dir) do
            if lfs.attributes(dir.."/"..entry, "mode") == "file"
               and entry:match("^"..priority.."%d*%-") then
                table.insert(patches, entry)
            end
        end
        if #patches == 0 then return end
        table.sort(patches, natsort)
        for _, entry in ipairs(patches) do
            local fullpath = dir .. "/" .. entry
            if fullpath:match("%.lua$") then
                local ok, err = pcall(dofile, fullpath)
                if not ok then
                    require("logger").warn("MultiUser: patch failed:", err)
                end
            end
        end
    end

    userpatch.applyPatches = function(priority)
        -- Preserve KOReader's normal patch processing for every lifecycle
        -- phase (early, late, before_exit, and on_exit). The original loader
        -- continues to use the shared data-root patch directory captured by
        -- userpatch.lua; profile-specific patches are then applied separately.
        orig_applyPatches(priority)
        runUserPatches(user_patch_dir, priority)
    end
end
end -- not is_default_user

local function mergeSharedPluginsIntoDiscovered(discovered)
    -- The legacy bundled Profiles plugin is incompatible with the MultiUser
    -- menu owner. Do not shadow it with a second profiles.koplugin: loading
    -- that stub caused startup crashes on the target Android build. Remove
    -- the bundled entry from discovery and let MultiUser own menu_items.profiles.
    for i = #discovered, 1, -1 do
        if discovered[i].name == "profiles" then
            table.remove(discovered, i)
        end
    end

    local shared_root = base_dir .. "/plugins"
    if lfs.attributes(shared_root, "mode") ~= "directory" then
        return discovered
    end
    local G = rawget(_G, "G_reader_settings")
    local plugins_disabled = G and G:readSetting("plugins_disabled")
    if type(plugins_disabled) ~= "table" then
        plugins_disabled = {}
    end

    -- A plugin with the same name may already have been discovered from
    -- KOReader's bundled plugins/ directory. The shared MultiUser package
    -- must replace that entry, not be skipped as a duplicate.
    for entry in lfs.dir(shared_root) do
        local plugin_root = shared_root .. "/" .. entry
        if lfs.attributes(plugin_root, "mode") == "directory" and entry:sub(-9) == ".koplugin" then
            local name = entry:sub(1, -10)
            local mainfile = plugin_root .. "/main.lua"
            local metafile = plugin_root .. "/_meta.lua"
            local disabled = plugins_disabled[name] == true
            if disabled then
                mainfile = metafile
            end

            local replacement = {
                main = mainfile,
                meta = metafile,
                path = plugin_root,
                disabled = disabled,
                name = name,
            }
            local existing_index
            for i, plugin in ipairs(discovered) do
                if plugin.name == name then
                    existing_index = i
                    break
                end
            end
            if existing_index then
                discovered[existing_index] = replacement
            else
                table.insert(discovered, replacement)
            end
        end
    end
    return discovered
end

local function attachPluginLoaderMerge(mod)
    if mod.__koreader_multiuser_pl_hook then
        return
    end
    mod.__koreader_multiuser_pl_hook = true
    local orig = mod._discover
    function mod:_discover()
        local discovered
        local ok_disc, disc = pcall(orig, self)
        if ok_disc and type(disc) == "table" then
            discovered = disc
        else
            discovered = {}
        end
        local ok_m, merged = pcall(mergeSharedPluginsIntoDiscovered, discovered)
        if ok_m and type(merged) == "table" then
            return merged
        end
        return discovered
    end
end

local function resolvePluginLoaderFilePath()
    if package.searchpath then
        local p = package.searchpath("pluginloader", package.path)
        if p and lfs.attributes(p, "mode") == "file" then
            return p
        end
    end
    for template in package.path:gmatch("[^;]+") do
        local fpath = string.gsub(template, "%?", "pluginloader")
        if lfs.attributes(fpath, "mode") == "file" then
            return fpath
        end
    end
    return nil
end

local function loadPluginLoaderModuleNoRequire()
    local path = resolvePluginLoaderFilePath()
    if not path then
        return nil
    end
    local chunk, err = loadfile(path)
    if not chunk then
        return nil
    end
    local ok, mod = pcall(chunk)
    if not ok or type(mod) ~= "table" then
        return nil
    end
    return mod
end

local function hookPluginLoaderSharedPlugins()
    local PL = package.loaded["pluginloader"]
    if PL and PL._discover then
        attachPluginLoaderMerge(PL)
        return
    end

    local chained_preload = package.preload["pluginloader"]
    package.preload["pluginloader"] = function(name)
        local mod
        if type(chained_preload) == "function" then
            mod = chained_preload(name)
        else
            mod = loadPluginLoaderModuleNoRequire()
            if not mod then
                package.preload["pluginloader"] = nil
                mod = require(name)
            end
        end
        if type(mod) ~= "table" then
            return mod
        end
        package.loaded["pluginloader"] = mod
        attachPluginLoaderMerge(mod)
        package.preload["pluginloader"] = function()
            return mod
        end
        return mod
    end
end

hookPluginLoaderSharedPlugins()