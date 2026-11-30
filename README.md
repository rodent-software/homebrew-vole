# Rodent Software Homebrew tap

A [Homebrew](https://brew.sh) tap for Rodent Software projects. Each project
ships one formula here, so a single tap installs and upgrades every Rodent
Software tool.

| Project | Formula | Description |
|---|---|---|
| [Vole](https://rodent.software/vole) | `vole` | A forge that lives in your Git repository |

## Install

The tap is hosted on the Rodent Software forge, not GitHub, so Homebrew has to
be told the clone URL rather than guessing GitHub. The `rodent-software/homebrew-tap`
name is just the label the tap installs under (the org plus "homebrew-tap", the
same convention other multi-project taps use); the URL is where it is actually
cloned from:

```sh
brew tap rodent-software/homebrew-tap https://rodent.software/homebrew-tap.git
brew install vole
brew services start vole
```

After tapping once, install any other project with `brew install <project>`
(`rack` when it ships a formula, for example). Each formula installs the
standalone macOS binary its project's release already builds, pinned against
that release's `SHA256SUMS`.

Serving the tap from your own instance? Replace the URL with that instance's
public clone URL (`https://<host>/homebrew-tap.git`).

`brew upgrade <project>` replaces the binary when the tap is bumped.

## Project notes

### Vole

The `vole` binary is the server, the CLI, and the CI runner in one, so
`brew services start vole` runs `vole serve` as a LaunchAgent. A LaunchAgent
cannot bind a privileged port, so the forge listens on the default unprivileged
SSH (`127.0.0.1:2222`) and HTTP (`127.0.0.1:8080`) addresses. Put the
[system sshd in front of Vole](https://rodent.software/vole/deploy/#put-sshd-in-front-of-vole)
for a portless clone URL, or use
[socket activation](https://rodent.software/vole/deploy/macos/#serve-https-with-socket-activation)
for HTTPS on 443. A LaunchAgent stops when the user logs out; a machine-wide
LaunchDaemon is a separate install described in the
[macOS deployment guide](https://rodent.software/vole/deploy/macos/#run-as-a-launchdaemon). The
socket-activation plist ships at `share/launchd/software.rodent.vole.plist`.

## Bumping a release

Each `Formula/<project>.rb` pins one release at a time: its `version` and the two
`sha256` values must agree with that release's `SHA256SUMS`. To move a project to
a new release:

```sh
scripts/autobump.sh vole              # the newest release
scripts/autobump.sh vole v0.2.0       # a specific tag
git diff                              # review the version and checksums
git commit -am "Bump vole to v0.2.0" && git push
```

`autobump.sh` takes the project name, reads that release's `SHA256SUMS`,
downloads each darwin asset, and refuses to write a checksum that does not match
what it downloaded. A release whose `SHA256SUMS` disagrees with its artifacts
fails the bump, so it can never fail an install. The script only edits the
formula; committing and pushing are yours, so a bot never writes to the tap on
its own.

## Adding a project

- Drop its formula at `Formula/<project>.rb`.
- Make sure its release publishes `<project>-darwin-arm64` and
  `<project>-darwin-amd64` artifacts plus a `SHA256SUMS` under
  `releases/<tag>/artifacts/`, and that its homepage is
  `https://rodent.software/<project>`.
- Add a row to the table above. `scripts/autobump.sh <project>` then keeps it
  current.

## Repository layout

```text
Formula/<project>.rb   one formula per project
scripts/autobump.sh    refresh version and checksums from SHA256SUMS
```
