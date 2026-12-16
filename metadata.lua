-- mise-git, https://github.com/omergoktas/mise-git
-- SPDX-License-Identifier: MIT
-- Copyright (c) 2026 Ömer Göktaş

-- A mise tool plugin that installs prebuilt Git releases from GitHub
-- Desktop's dugite-native builds, with relocatable launchers on macOS and
-- Linux so Git finds its own helpers, templates and system config without
-- environment variables.
PLUGIN = {
    name = "git",
    version = "1.0.1",
    description = "Install prebuilt Git releases from desktop/dugite-native",
    homepage = "https://github.com/omergoktas/mise-git",
    license = "MIT",
}
