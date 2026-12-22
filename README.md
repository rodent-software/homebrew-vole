# Rodent Software Homebrew Tap

This repository provides [Homebrew](https://brew.sh) formulae for Rodent
Software projects. Each formula installs the prebuilt binary published with
the project's release and verifies it against the pinned SHA-256 checksum.

## Available formulae

| Formula | Project | Description |
| --- | --- | --- |
| `vole` | [Vole](https://rodent.software/vole) | A forge that lives in your Git repository |
| `paca` | [Paca](https://rodent.software/paca) | Fast, ephemeral VMs for sandboxed workflows |

Vole supports macOS and Linux on ARM64 and Intel (x86_64) systems. The Paca
formula currently installs the Apple silicon macOS binary; use Paca's installer
or packages for Linux and Intel Macs.

## Installation

Install [Homebrew](https://brew.sh), then add the tap:

```sh
brew tap rodent-software/vole
brew install vole
```

Replace `vole` with `paca` to install Paca. The tap is named
`rodent-software/vole` and copies `homebrew-vole` from
`https://github.com/rodent-software/homebrew-vole`. Each formula downloads its
release binaries from `https://rodent.software/<project>/releases/...`.

## Upgrading

Update the tap and upgrade an installed formula with:

```sh
brew update
brew upgrade vole
```

Use `brew upgrade paca` for Paca.

## Running Vole

The `vole` executable provides the server, command-line client, and CI runner.
To run the forge as a background service:

```sh
brew services start vole
```

The service runs `vole serve` and writes its output to Homebrew's Vole log.
Stop it with:

```sh
brew services stop vole
```

On macOS, `brew services` runs Vole as a per-user LaunchAgent. It listens on
`127.0.0.1:2222` for SSH and `127.0.0.1:8080` for HTTP, and stops when the user
logs out. For public SSH clone URLs, HTTPS with socket activation, and a
machine-wide LaunchDaemon, see the
[Vole macOS deployment guide](https://rodent.software/vole/deploy/macos/).
The socket-activation property list is included in this repository at
[`share/launchd/software.rodent.vole.plist`](share/launchd/software.rodent.vole.plist).

## Running Paca

The `paca` executable is Paca's host runtime. Linux guest assets are installed
separately; see [Paca](https://rodent.software/paca) and its install docs for
the remaining host setup.

## Uninstalling

Stop any running services before uninstalling their formulae:

```sh
brew services stop vole
brew uninstall vole
brew uninstall paca
```

After removing all formulae installed from this repository, you can remove the
tap itself:

```sh
brew untap rodent-software/vole
```

## Maintaining the tap

Each `Formula/<project>.rb` file pins a release version and the checksums of
its release artifacts. To update a formula, run the bump script from the
repository root.

To use the latest release listed on the project's homepage:

```sh
scripts/autobump.sh vole
scripts/autobump.sh paca
```

To select a release explicitly, pass its tag as the second argument:

```sh
scripts/autobump.sh vole v0.2.0
scripts/autobump.sh paca v0.1.0
```

The script downloads every artifact referenced by the formula, verifies each
one against the release's `SHA256SUMS` (or `SHA256SUMS.darwin` for macOS-only
artifacts), and updates the formula only when all checksums match. Review the
result, then commit and push the change:

```sh
git diff Formula/<project>.rb
git commit -am "Update <project> formula"
git push
```

The bump script updates the formula only; committing and publishing changes
remain explicit maintainer actions.
