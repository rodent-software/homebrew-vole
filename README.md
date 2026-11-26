# Vole Homebrew tap

A [Homebrew](https://brew.sh) tap for
[Vole](https://rodent.software/vole), the forge that lives in your Git
repository. It installs the standalone macOS binary the release already builds;
there are no other files to install, so the formula is a single static
executable plus a `service` block.

## Install

Vole hosts this tap on its own forge, not GitHub, so Homebrew has to be told the
clone URL rather than guessing GitHub. The `rodent-software/vole` name is just the
label the tap installs under; the URL is where it is actually cloned from:

```sh
brew tap rodent-software/vole https://rodent.software/homebrew-tap.git
brew install vole
brew services start vole
```

Serving the tap from your own instance? Replace the URL with that instance's
public clone URL (`https://<host>/homebrew-tap.git`). The formula installs `vole`
from the release's own `vole-darwin-arm64` (Apple Silicon) or `vole-darwin-amd64`
(Intel) artifact, pinned against that release's `SHA256SUMS`.

`brew upgrade vole` replaces the binary when the tap is bumped.

## What the service does

`brew services start vole` runs `vole serve` as a LaunchAgent. A LaunchAgent
cannot bind a privileged port, so the forge listens on the default unprivileged
SSH (`127.0.0.1:2222`) and HTTP (`127.0.0.1:8080`) addresses. Put the
[system sshd in front of Vole](https://rodent.software/vole/deploy/#put-sshd-in-front-of-vole)
for a portless clone URL, or use
[socket activation](https://rodent.software/vole/deploy/) for HTTPS on 443.
A LaunchAgent also stops when the user logs out; a machine-wide LaunchDaemon is a
separate install described in the deployment docs.

## Bumping a release

`Formula/vole.rb` pins one release at a time: its `version` and the two `sha256`
values must agree with that release's `SHA256SUMS`. To move the tap to a new
release:

```sh
scripts/autobump.sh            # the newest release
scripts/autobump.sh v0.2.0    # a specific tag
git diff                       # review the version and checksums
git commit -am "Bump vole to v0.2.0" && git push
```

`autobump.sh` reads the release's `SHA256SUMS`, downloads each darwin asset, and
refuses to write a checksum that does not match what it downloaded. A release
whose `SHA256SUMS` disagrees with its artifacts fails the bump, so it can never
fail an install. The script only edits the formula; committing and pushing are
yours, so a bot never writes to the tap on its own.

## Repository layout

```text
Formula/vole.rb       the formula
scripts/autobump.sh   refresh version and checksums from SHA256SUMS
```
