# Rodent Software Homebrew Tap

This repository provides [Homebrew](https://brew.sh) formulae for Rodent
Software projects. Formulae install the same prebuilt binaries published with
each project release and verify them against pinned SHA-256 checksums.

## Available formulae

| Formula | Project | Description |
| --- | --- | --- |
| `vole` | [Vole](https://rodent.software/vole) | A forge that lives in your Git repository |

Vole supports macOS and Linux on ARM64 and Intel (x86_64) systems.

## Installation

Install [Homebrew](https://brew.sh), then add the tap. The explicit Git URL is
required because this repository is hosted on the Rodent Software forge rather
than GitHub:

```sh
brew tap rodent-software/homebrew-tap https://rodent.software/homebrew-tap.git
```

You only need to add the tap once. Install Vole with its fully qualified
formula name:

```sh
brew install rodent-software/homebrew-tap/vole
```

For other formulae, replace `vole` with a name from the table above. To use a
mirror or a self-hosted copy of the tap, replace the clone URL in the `brew
tap` command with its public Git URL.

## Upgrading

Update the tap and upgrade an installed formula with:

```sh
brew update
brew upgrade vole
```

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

## Uninstalling

Stop any running services before uninstalling their formulae:

```sh
brew services stop vole
brew uninstall vole
```

After removing all formulae installed from this repository, you can remove the
tap itself:

```sh
brew untap rodent-software/homebrew-tap
```

## Maintaining the tap

Each `Formula/<project>.rb` file pins a release version and the checksums of
its release artifacts. To update a formula, run the bump script from the
repository root.

To use the latest release listed on the project's homepage:

```sh
scripts/autobump.sh vole
```

To select a release explicitly, pass its tag as the second argument:

```sh
scripts/autobump.sh vole v0.2.0
```

The script downloads every artifact referenced by the formula, verifies each
one against the release's `SHA256SUMS`, and updates the formula only when all
checksums match. Review the result, then commit and push the change:

```sh
git diff Formula/vole.rb
git commit -am "Update vole formula"
git push
```

To add another project:

1. Add its formula as `Formula/<project>.rb`.
2. Publish every artifact referenced by the formula and a `SHA256SUMS` file
   under `https://rodent.software/<project>/releases/<tag>/artifacts/`.
3. Add the formula to the [Available formulae](#available-formulae) table.

The bump script updates the formula only; committing and publishing changes
remain explicit maintainer actions.
