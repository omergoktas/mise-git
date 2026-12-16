-- mise-git, https://github.com/omergoktas/mise-git
-- SPDX-License-Identifier: MIT
-- Copyright (c) 2026 Ömer Göktaş

-- Lists the Git versions published by desktop/dugite-native, newest first.
function PLUGIN:Available(ctx)
    return require("git").available()
end
