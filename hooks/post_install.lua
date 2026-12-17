-- mise-git, https://github.com/omergoktas/mise-git
-- SPDX-License-Identifier: MIT
-- Copyright (c) 2026 Ömer Göktaş

-- Verifies the extracted Git binary and, on macOS and Linux, writes the
-- relocatable launchers under launcher/ so Git finds its own libexec,
-- templates and system gitconfig without global GIT_* environment variables.
function PLUGIN:PostInstall(ctx)
    local file = require("file")
    local git = require("git")
    local root = ctx.rootPath
    local binary = git.git_binary(root)
    if not file.exists(binary) then
        error(
            "Git's program "
                .. binary
                .. " is missing; run `mise install --force git` to download the archive again and check it against mise.lock",
            0
        )
    end
    git.write_launchers(root)
end
