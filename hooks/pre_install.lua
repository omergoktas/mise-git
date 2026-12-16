-- mise-git, https://github.com/omergoktas/mise-git
-- SPDX-License-Identifier: MIT
-- Copyright (c) 2026 Ömer Göktaş

-- Resolves the dugite-native archive URL and SHA-256 digest for the target
-- platform so mise downloads, verifies, locks and unpacks it.
function PLUGIN:PreInstall(ctx)
    return require("git").resolve(ctx.version)
end
