-- mise-git, https://github.com/omergoktas/mise-git
-- SPDX-License-Identifier: MIT
-- Copyright (c) 2026 Ömer Göktaş

-- Reports whether the install holds Git's binary and, on macOS and Linux,
-- its launchers, with no network.
function PLUGIN:MiseInstallSatisfied(ctx)
    local file = require("file")
    local git = require("git")
    local root = ctx.path
    if not file.exists(git.git_binary(root)) then
        return { satisfied = false, reason = "git binary is missing" }
    end
    if RUNTIME.osType ~= "windows" then
        for _, name in ipairs(git.launcher_names(root)) do
            if not file.exists(file.join_path(root, "launcher", name)) then
                return { satisfied = false, reason = "the " .. name .. " launcher is missing" }
            end
        end
    end
    return { satisfied = true }
end
