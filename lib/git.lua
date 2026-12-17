-- mise-git, https://github.com/omergoktas/mise-git
-- SPDX-License-Identifier: MIT
-- Copyright (c) 2026 Ömer Göktaş

-- GitHub Desktop's dugite-native release lookup, platform asset resolution,
-- and launcher paths shared by the hooks.

local cmd = require("cmd")
local file = require("file")
local http = require("http")
local json = require("json")

local M = {}

local API = "https://api.github.com/repos/desktop/dugite-native"
local CACHE_TTL = 300

local suffixes = {
    ["darwin-arm64"] = "-macOS-arm64.tar.gz",
    ["darwin-amd64"] = "-macOS-x64.tar.gz",
    ["linux-arm64"] = "-ubuntu-arm64.tar.gz",
    ["linux-amd64"] = "-ubuntu-x64.tar.gz",
    ["linux-arm"] = "-ubuntu-arm.tar.gz",
    ["linux-386"] = "-ubuntu-x86.tar.gz",
    ["windows-arm64"] = "-windows-arm64.tar.gz",
    ["windows-amd64"] = "-windows-x64.tar.gz",
    ["windows-386"] = "-windows-x86.tar.gz",
}

local HEADERS = {
    ["Accept"] = "application/vnd.github+json",
    ["User-Agent"] = "mise-git",
}

local function fetch_text(url)
    -- mise's HTTP client attaches its configured GitHub credentials
    -- (github.credential_command or GITHUB_TOKEN) to api.github.com itself.
    local resp, err = http.get({ url = url, headers = HEADERS })
    if err then
        error("request to " .. url .. " failed: " .. tostring(err), 0)
    end
    if resp.status_code == 403 or resp.status_code == 429 then
        error(
            "GitHub API returned HTTP "
                .. tostring(resp.status_code)
                .. " for "
                .. url
                .. "; configure GitHub credentials in mise (such as github.credential_command or GITHUB_TOKEN) to avoid anonymous rate limits",
            0
        )
    end
    if resp.status_code ~= 200 then
        error("HTTP " .. tostring(resp.status_code) .. " fetching " .. url, 0)
    end
    return resp.body
end

local function fetch_json(url)
    local ok, data = pcall(json.decode, fetch_text(url))
    if not ok or type(data) ~= "table" then
        error("invalid JSON from " .. url, 0)
    end
    return data
end

local function unique()
    local address = tostring({}):match("(%x+)$") or ""
    return tostring(os.time()) .. "-" .. address .. "-" .. tostring(math.random(100000, 999999))
end

-- Caches a release's metadata briefly so `mise lock` across six platforms hits
-- GitHub's API once per version rather than six times.
local function fetch_release(version)
    local tag = version:sub(1, 1) == "v" and version or ("v" .. version)
    local cache_file = nil
    if RUNTIME.cacheDirPath and tag:match("^[%w%.%-_]+$") then
        local dir = file.join_path(RUNTIME.cacheDirPath, "releases")
        cache_file = file.join_path(dir, tag .. ".json")
        local ok_stat, stat = pcall(file.stat, cache_file)
        if ok_stat and stat and stat.modified and (os.time() - stat.modified) < CACHE_TTL then
            local ok_read, cached = pcall(function()
                return json.decode(file.read(cache_file))
            end)
            if ok_read and type(cached) == "table" and type(cached.assets) == "table" then
                return cached
            end
        end
    end

    local release = fetch_json(API .. "/releases/tags/" .. tag)
    if cache_file then
        pcall(function()
            local dir = file.join_path(RUNTIME.cacheDirPath, "releases")
            file.mkdir(dir)
            local partial = file.join_path(dir, ".tmp-" .. unique())
            local handle = io.open(partial, "wb")
            if handle then
                handle:write(json.encode(release))
                handle:close()
                if not os.rename(partial, cache_file) then
                    os.remove(cache_file)
                    if not os.rename(partial, cache_file) then
                        os.remove(partial)
                    end
                end
            end
        end)
    end
    return release
end

-- Lists released versions from desktop/dugite-native, newest first.
function M.available()
    local releases = fetch_json(API .. "/releases?per_page=100")
    local versions, seen = {}, {}
    for _, release in ipairs(releases) do
        local tag = type(release) == "table" and release.tag_name or nil
        if tag and not release.draft and not release.prerelease and tag:match("^v%d+%.%d+") then
            local version = tag:sub(2)
            if not seen[version] then
                seen[version] = true
                table.insert(versions, { version = version })
            end
        end
    end
    if #versions == 0 then
        error("desktop/dugite-native returned no releases", 0)
    end
    return versions
end

local function extract_sha256(release, asset)
    if type(asset.digest) == "string" then
        local hex = asset.digest:match("^sha256:([0-9a-fA-F]+)$")
        if hex and #hex == 64 then
            return hex:lower()
        end
    end
    local checksum_name = asset.name .. ".sha256"
    for _, item in ipairs(release.assets or {}) do
        if item.name == checksum_name and item.browser_download_url then
            local hex = fetch_text(item.browser_download_url):match("([0-9a-fA-F]+)")
            if hex and #hex == 64 then
                return hex:lower()
            end
        end
    end
    error("no SHA-256 digest published for " .. asset.name, 0)
end

-- Resolves the download URL and SHA-256 digest of a dugite-native release for
-- the target platform in RUNTIME.
function M.resolve(version)
    local key = tostring(RUNTIME.osType) .. "-" .. tostring(RUNTIME.archType)
    local suffix = suffixes[key]
    if not suffix then
        error("dugite-native has no build for " .. key, 0)
    end
    local release = fetch_release(version)
    for _, asset in ipairs(release.assets or {}) do
        local name = asset.name
        if type(name) == "string" and #name >= #suffix and name:sub(-#suffix) == suffix then
            return {
                version = version,
                url = asset.browser_download_url,
                sha256 = extract_sha256(release, asset),
            }
        end
    end
    error("dugite-native " .. version .. " has no asset ending in " .. suffix, 0)
end

-- The directory that goes on PATH: cmd/ on Windows (MinGit is built with
-- RUNTIME_PREFIX and needs no wrapper), and launcher/ on macOS and Linux.
function M.path_dir(root)
    return file.join_path(root, RUNTIME.osType == "windows" and "cmd" or "launcher")
end

-- The extracted git executable inside the install directory.
function M.git_binary(root)
    if RUNTIME.osType == "windows" then
        return file.join_path(root, "cmd", "git.exe")
    end
    return file.join_path(root, "bin", "git")
end

-- The launcher executables written on macOS and Linux for every tool in bin/.
function M.launcher_names(root)
    local names = {}
    for _, name in ipairs({ "git", "scalar" }) do
        if file.exists(file.join_path(root, "bin", name)) then
            table.insert(names, name)
        end
    end
    return names
end

-- The expected POSIX launcher script for a tool in bin/ on macOS and Linux.
-- Points GIT_EXEC_PATH and GIT_CONFIG_SYSTEM at this install unless the caller
-- already set them, keeping those variables out of the wider environment.
function M.launcher_content(name)
    return table.concat({
        "#!/bin/sh",
        'root=$(CDPATH= cd -- "$(dirname -- "$0")/.." && pwd)',
        'export GIT_EXEC_PATH="${GIT_EXEC_PATH-$root/libexec/git-core}"',
        'export GIT_CONFIG_SYSTEM="${GIT_CONFIG_SYSTEM-$root/launcher/gitconfig}"',
        'exec "$root/bin/' .. name .. '" "$@"',
        "",
    }, "\n")
end

-- The launchers' system config: this install's templates as a fallback
-- init.templateDir, then dugite's etc/gitconfig, which every later setting
-- outranks.
function M.gitconfig_content(root)
    local templates = file.join_path(root, "share", "git-core", "templates")
    return table.concat({
        "[init]",
        '\ttemplateDir = "' .. templates:gsub('[\\"]', "\\%0") .. '"',
        "[include]",
        "\tpath = ../etc/gitconfig",
        "",
    }, "\n")
end

-- Writes the POSIX launcher scripts and their gitconfig under launcher/ on
-- macOS and Linux.
function M.write_launchers(root)
    if RUNTIME.osType == "windows" then
        return
    end
    local launcher_dir = file.join_path(root, "launcher")
    file.mkdir(launcher_dir)
    local config, config_err = io.open(file.join_path(launcher_dir, "gitconfig"), "wb")
    if not config then
        error("cannot write the launchers' gitconfig: " .. tostring(config_err), 0)
    end
    config:write(M.gitconfig_content(root))
    config:close()
    for _, name in ipairs(M.launcher_names(root)) do
        local target = file.join_path(launcher_dir, name)
        local handle, err = io.open(target, "wb")
        if not handle then
            error("cannot write " .. name .. " launcher: " .. tostring(err), 0)
        end
        handle:write(M.launcher_content(name))
        handle:close()
        cmd.exec(target, { shell = { "chmod", "755" } })
    end
end

return M
