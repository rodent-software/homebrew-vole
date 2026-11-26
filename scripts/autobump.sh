#! /bin/sh
# Refresh one project's formula to a published release.
#
# This is a shared tap: every Rodent Software project ships its formula here.
# The formula's version and checksums must agree with the release's own
# SHA256SUMS, so this script reads that list for a tag, verifies each darwin
# asset against it, and rewrites the version and the two checksums in the
# formula. It refuses to write a checksum that does not match the downloaded
# asset, so a bad release or a typo fails the bump rather than the install.
#
# Usage:
#   scripts/autobump.sh vole              # the newest tag reachable from the homepage
#   scripts/autobump.sh vole v0.2.0       # a specific tag
#
# It only edits Formula/<project>.rb; commit and push are the caller's job.
set -eu

ROOT=$(CDPATH= cd -- "$(dirname -- "$0")/.." && pwd)
cd "$ROOT"

project=${1:?usage: scripts/autobump.sh <project> [<tag>]}
tag=${2:-}

# A project's homepage is https://rodent.software/<project>, its release assets
# are <project>-darwin-arm64 and <project>-darwin-amd64, and its formula is
# Formula/<project>.rb. Projects whose asset names or URL differ can override
# BASE_URL with the full project root (no trailing slash).
BASE_URL=${BASE_URL:-https://rodent.software/$project}
FORMULA=Formula/$project.rb

fail() {
	printf 'autobump: %s\n' "$*" >&2
	exit 1
}

[ -f "$FORMULA" ] || fail "no formula for $project at $FORMULA"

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

if [ -z "$tag" ]; then
	# The project homepage names its current stable release. This is a discovery
	# step, so a page that moves does not brick a manual bump: say so and stop.
	tag=$(curl_with_retry "$BASE_URL" | sed -n 's|.*/releases/v\?\([0-9][^/" ]*\).*|\1|p' | head -n 1)
	[ -n "$tag" ] || fail "no release tag found on $BASE_URL; pass one explicitly"
	printf 'autobump: %s: using latest release %s\n' "$project" "$tag"
fi

sums=$(mktemp)
trap 'rm -f "$sums" "${sums}.dl"' 0

curl_with_retry "$BASE_URL/releases/$tag/artifacts/SHA256SUMS" -o "$sums" ||
	fail "cannot read SHA256SUMS for $tag"

# Extract the two darwin checksums, then prove each by downloading the asset and
# hashing it. A release that serves a different binary than its SUMS advertises
# must stop the bump here.
arm_sha=$(awk -v a="$project-darwin-arm64" '$2 == a {print $1}' "$sums")
amd_sha=$(awk -v a="$project-darwin-amd64" '$2 == a {print $1}' "$sums")
[ -n "$arm_sha" ] || fail "SHA256SUMS for $tag has no $project-darwin-arm64 entry"
[ -n "$amd_sha" ] || fail "SHA256SUMS for $tag has no $project-darwin-amd64 entry"

verify() { # asset checksum
	curl_with_retry "$BASE_URL/releases/$tag/artifacts/$1" -o "${sums}.dl" ||
		fail "cannot download $1 for $tag"
	got=$(sha256 "${sums}.dl")
	[ "$got" = "$2" ] || fail "$1 does not match SHA256SUMS (got $got, want $2)"
}

verify "$project-darwin-arm64" "$arm_sha"
verify "$project-darwin-amd64" "$amd_sha"

version=${tag#v}

# Rewrite the version and the two checksums. Each formula orders its sha256 lines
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

printf 'autobump: wrote %s for %s (version %s)\n' "$FORMULA" "$tag" "$version"
printf 'autobump: arm64 %s\n' "$arm_sha"
printf 'autobump: amd64 %s\n' "$amd_sha"
