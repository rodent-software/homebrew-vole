#! /bin/sh
# Refresh Formula/vole.rb to a published Vole release.
#
# The formula's version and checksums must agree with the release's own
# SHA256SUMS. This script reads that list for a tag, verifies each darwin asset
# against it, and rewrites the version and the two checksums in the formula. It
# refuses to write a checksum that does not match the downloaded asset, so a bad
# release or a typo fails the bump rather than the install.
#
# Usage:
#   scripts/autobump.sh            # the newest tag reachable from the homepage
#   scripts/autobump.sh v0.2.0     # a specific tag
#
# It only edits Formula/vole.rb; commit and push are the caller's job.
set -eu

ROOT=$(CDPATH= cd -- "$(dirname -- "$0")/.." && pwd)
cd "$ROOT"

BASE_URL=${VOLE_BASE_URL:-https://rodent.software/vole}
FORMULA=Formula/vole.rb

fail() {
	printf 'autobump: %s\n' "$*" >&2
	exit 1
}

sha256() {
	if command -v sha256sum >/dev/null 2>&1; then
		sha256sum "$1" | awk '{print $1}'
	elif command -v shasum >/dev/null 2>&1; then
		shasum -a 256 "$1" | awk '{print $1}'
	else
		fail "sha256sum or shasum is required"
	fi
}

curl_with_retry() {
	curl -fsSL --retry 3 --retry-delay 1 "$@"
}

tag=${1:-}
if [ -z "$tag" ]; then
	# The homepage names the current stable release. This is a discovery step, so
	# a release page that moves does not brick a manual bump: say so and stop.
	tag=$(curl_with_retry "$BASE_URL" | sed -n 's|.*/releases/v\?\([0-9][^/" ]*\).*|\1|p' | head -n 1)
	[ -n "$tag" ] || fail "no release tag found on $BASE_URL; pass one explicitly"
	printf 'autobump: using latest release %s\n' "$tag"
fi

sums=$(mktemp)
trap 'rm -f "$sums" "${sums}.dl"' 0

curl_with_retry "$BASE_URL/releases/$tag/artifacts/SHA256SUMS" -o "$sums" ||
	fail "cannot read SHA256SUMS for $tag"

# Extract the two darwin checksums, then prove each by downloading the asset and
# hashing it. A release that serves a different binary than its SUMS advertises
# must stop the bump here.
arm_sha=$(awk '$2 == "vole-darwin-arm64" {print $1}' "$sums")
amd_sha=$(awk '$2 == "vole-darwin-amd64" {print $1}' "$sums")
[ -n "$arm_sha" ] || fail "SHA256SUMS for $tag has no vole-darwin-arm64 entry"
[ -n "$amd_sha" ] || fail "SHA256SUMS for $tag has no vole-darwin-amd64 entry"

verify() { # asset checksum
	curl_with_retry "$BASE_URL/releases/$tag/artifacts/$1" -o "${sums}.dl" ||
		fail "cannot download $1 for $tag"
	got=$(sha256 "${sums}.dl")
	[ "$got" = "$2" ] || fail "$1 does not match SHA256SUMS (got $got, want $2)"
}

verify vole-darwin-arm64 "$arm_sha"
verify vole-darwin-amd64 "$amd_sha"

version=${tag#v}

# Rewrite the version and the two checksums. The formula orders its sha256 lines
# arm64 first (inside on_arm), then amd64 (inside on_intel), so each can be
# addressed by position without depending on the Ruby quoting around it.
python3 - "$FORMULA" "$version" "$arm_sha" "$amd_sha" <<'PY'
import re, sys
path, version, arm, amd = sys.argv[1], sys.argv[2], sys.argv[3], sys.argv[4]
with open(path) as f:
    lines = f.readlines()

out = []
sha_index = 0
for line in lines:
    mv = re.match(r'^( *)version ".*"', line)
    ms = re.match(r'^( *)sha256 ".*"', line)
    if mv:
        out.append(f'{mv.group(1)}version "{version}"\n')
    elif ms:
        sha_index += 1
        sha = arm if sha_index == 1 else amd
        out.append(f'{ms.group(1)}sha256 "{sha}"\n')
    else:
        out.append(line)

with open(path, 'w') as f:
    f.writelines(out)
PY

printf 'autobump: wrote Formula/vole.rb for %s (version %s)\n' "$tag" "$version"
printf 'autobump: arm64 %s\n' "$arm_sha"
printf 'autobump: amd64 %s\n' "$amd_sha"
