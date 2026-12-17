# mise-git

A [mise](https://mise.jdx.dev) tool plugin that installs prebuilt Git releases from GitHub Desktop's [dugite-native](https://github.com/desktop/dugite-native) builds on macOS, Linux and Windows (AMD64 and ARM64), with relocatable launchers on macOS and Linux so Git finds its helpers, templates and system config without global `GIT_*` environment variables.

## Use

```toml
[plugins]
git = "https://github.com/omergoktas/mise-git/archive/<full commit SHA>.zip"

[tools]
git = "2.56.1"
```

Pin the plugin by a full commit SHA, as above, so every machine runs the same plugin code, and run `mise lock` to lock every platform's archive URL and SHA-256 digest in `mise.lock`. The archive URL needs no git on the machine, which a `#<commit>` git URL does. mise keeps an installed plugin when its URL changes, so after moving the pin, run `mise plugins install --force git <new URL>` on each machine.

## How It Installs

- **Archives and lockfile:** `PreInstall` resolves the platform's `.tar.gz` asset and SHA-256 digest from `desktop/dugite-native`'s GitHub release (caching the release metadata briefly so cross-platform `mise lock` queries GitHub once per version). mise downloads, verifies, locks and extracts the archive itself.
- **Relocatable launchers (macOS and Linux):** dugite's macOS and Linux builds are compiled with `prefix=/` and without `RUNTIME_PREFIX`, so calling `bin/git` directly fails on HTTPS (`remote-https` not found) and warns about missing templates. The plugin writes thin POSIX launchers under `launcher/` (`git` and `scalar`) that export `GIT_EXEC_PATH` and `GIT_CONFIG_SYSTEM` relative to the install folder unless the caller already set them, and puts `launcher/` on `PATH`. Those variables stay scoped to Git and never leak into the wider environment. `GIT_CONFIG_SYSTEM` names `launcher/gitconfig`, which sets `init.templateDir` to the install's templates and then includes dugite's own `etc/gitconfig` (which includes `/etc/gitconfig`), so the machine's, the user's and the repository's settings, an `init.templateDir` of the user's included, all override the templates fallback.
- **Windows:** dugite's Windows builds are MinGit compiled with `RUNTIME_PREFIX`, so the plugin puts `cmd/` directly on `PATH` with no wrapper (`git.exe`, `git-receive-pack.exe`, `git-upload-pack.exe`, `scalar.exe`).
- **Repair:** whenever mise checks the install, the plugin verifies Git's binary and (on macOS and Linux) the contents of each launcher and of `launcher/gitconfig` offline, rewriting a missing or outdated one on the next `mise install`, such as after the install folder moved. A missing Git binary stops the install with a message to run `mise install --force git`, which downloads the archive again and checks it against `mise.lock`.

## Listing Versions

`mise ls-remote git` and `mise outdated` list releases published by `desktop/dugite-native` (such as `2.56.1` and `2.56.1-1`). mise's HTTP client authenticates requests to GitHub automatically when `github.credential_command` or `GITHUB_TOKEN` is configured (`mise token github`).

## Requirements

mise 2026.12.2 or newer, whose `cmd.exec` accepts the `shell` option, on Linux, macOS, or Windows (AMD64 and ARM64). On Linux, dugite's `git-remote-https` links the system's `libcurl.so.4`.

## Testing

Link the working copy in an isolated mise environment so it does not touch your live setup:

```sh
export MISE_DATA_DIR=$(mktemp -d) MISE_CACHE_DIR=$(mktemp -d) MISE_CONFIG_DIR=$(mktemp -d) MISE_SHIMS_DIR=$(mktemp -d)
mise plugins link git .
mise ls-remote git
printf '[tools]\ngit = "2.56.1"\n' > mise.toml
mise install && mise exec -- git --version && mise exec -- git --exec-path
```

## License

MIT
