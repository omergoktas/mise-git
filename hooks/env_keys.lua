-- mise-git, https://github.com/omergoktas/mise-git
-- SPDX-License-Identifier: MIT
-- Copyright (c) 2026 Ömer Göktaş

-- Puts cmd/ on PATH on Windows (MinGit is built with RUNTIME_PREFIX and needs
-- no wrapper) and launcher/ on macOS and Linux.
function PLUGIN:EnvKeys(ctx)
    return {
        { key = "PATH", value = require("git").path_dir(ctx.path) },
    }
end
