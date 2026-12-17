-- mise-git, https://github.com/omergoktas/mise-git
-- SPDX-License-Identifier: MIT
-- Copyright (c) 2026 Ömer Göktaş

-- Reports whether the install holds Git's binary and, on macOS and Linux,
-- up-to-date launchers and their gitconfig, with no network.
function PLUGIN:MiseInstallSatisfied(ctx)
    local file = require("file")
    local git = require("git")
    local root = ctx.path
    if not file.exists(git.git_binary(root)) then
        return { satisfied = false, reason = "git binary is missing" }
    end
    if RUNTIME.osType ~= "windows" then
        local ok_config, config = pcall(file.read, file.join_path(root, "launcher", "gitconfig"))
        if not ok_config or config ~= git.gitconfig_content(root) then
            return { satisfied = false, reason = "the launchers' gitconfig is missing or outdated" }
        end
        for _, name in ipairs(git.launcher_names(root)) do
            local target = file.join_path(root, "launcher", name)
            if not file.exists(target) then
                return { satisfied = false, reason = "the " .. name .. " launcher is missing" }
            end
            local ok, content = pcall(file.read, target)
            if not ok or content ~= git.launcher_content(name) then
                return { satisfied = false, reason = "the " .. name .. " launcher is outdated" }
            end
        end
    end
    return { satisfied = true }
end
