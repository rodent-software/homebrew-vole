#! /bin/sh
# Refresh one project's formula to a published release.
#
# This is the Rodent Software Homebrew tap. The formula's version and checksums
# must agree with the release's own checksum list, so this script reads the
# release's SHA256SUMS and SHA256SUMS.darwin lists for a tag, verifies each asset
# the formula names against them, and rewrites the version and checksums. It
# refuses to write a checksum that does not match the downloaded asset, so a bad
# release or a typo fails the bump rather than the install.
#
# Usage:
#   scripts/autobump.sh vole              # the newest tag reachable from the homepage
#   scripts/autobump.sh vole v0.2.0       # a specific tag
#   scripts/autobump.sh paca              # a macOS-only formula using SHA256SUMS.darwin
#
# It only edits Formula/<project>.rb; commit and push are the caller's job. The
# asset set is read from the formula's own `url` lines, so a macOS-only project
# works the same as one that also ships Linux binaries.
set -eu

ROOT=$(CDPATH= cd -- "$(dirname -- "$0")/.." && pwd)
cd "$ROOT"

project=${1:?usage: scripts/autobump.sh <project> [<tag>]}
tag=${2:-}

# A project's homepage is https://rodent.software/<project>, and its formula is
# Formula/<project>.rb. Projects whose URL differs can override BASE_URL with the
# full project root (no trailing slash).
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

# The formula carries one `url` line per asset and one `sha256` line per asset,
# in the same order. Read the asset names from the URL basenames so a project
# that ships only macOS, or one that adds another platform, needs no change here.
assets=$(sed -n 's|.*artifacts/\([^"/][^"]*\)\".*|\1|p' "$FORMULA")
[ -n "$assets" ] || fail "$FORMULA has no artifact url lines"

if [ -z "$tag" ]; then
	# The project homepage names its current stable release. This is a discovery
	# step, so a page that moves does not brick a manual bump: say so and stop.
	# `v\?` is a GNU extension: BSD sed (macOS's /bin/sed) has no `\?`, matches
	# nothing, and the script stopped with "no release tag found" on a Mac. The
	# BRE interval `\{0,1\}` means the same thing portably.
	#
	# The `v` stays inside the capture on purpose: the tag is used verbatim to
	# build the artifact URL (/releases/<tag>/artifacts/...), and only `version`
	# drops the prefix. Capturing the bare number sent that URL to a 404.
	tag=$(curl_with_retry "$BASE_URL" | sed -n 's|.*/releases/\(v\{0,1\}[0-9][^/" ]*\).*|\1|p' | head -n 1)
	[ -n "$tag" ] || fail "no release tag found on $BASE_URL; pass one explicitly"
	printf 'autobump: %s: using latest release %s\n' "$project" "$tag"
fi

sums=$(mktemp)
sums_darwin=$(mktemp)
trap 'rm -f "$sums" "$sums_darwin" "${sums}.dl"' 0

fetched_sums=false
if curl_with_retry "$BASE_URL/releases/$tag/artifacts/SHA256SUMS" -o "$sums" 2>/dev/null; then
	fetched_sums=true
else
	: > "$sums"
fi
if curl_with_retry "$BASE_URL/releases/$tag/artifacts/SHA256SUMS.darwin" -o "$sums_darwin" 2>/dev/null; then
	fetched_sums=true
else
	: > "$sums_darwin"
fi
[ "$fetched_sums" = true ] || fail "cannot read SHA256SUMS or SHA256SUMS.darwin for $tag"

verify() { # asset
	name=$1
	checksum=$(awk -v a="$name" '$2 == a {print $1}' "$sums" "$sums_darwin" | sort -u)
	[ -n "$checksum" ] || fail "release checksums for $tag have no $name entry"
	[ "$(printf '%s\n' "$checksum" | grep -c .)" -eq 1 ] ||
		fail "release checksums for $tag have conflicting entries for $name"
	curl_with_retry "$BASE_URL/releases/$tag/artifacts/$name" -o "${sums}.dl" ||
		fail "cannot download $name for $tag"
	got=$(sha256 "${sums}.dl")
	[ "$got" = "$checksum" ] || fail "$name does not match release checksums (got $got, want $checksum)"
	printf '%s\n' "$checksum"
}

# Verify every asset and collect its checksum in formula order.
checksums=""
for asset in $assets; do
	sha_line=$(verify "$asset")
	checksums="$checksums $sha_line"
done

version=${tag#v}

# Rewrite the version and the checksums in the formula, preserving the order the
# `sha256` lines already appear in (which matches the `url` order).
python3 - "$FORMULA" "$version" $checksums <<'PY'
import re, sys
path = sys.argv[1]
version = sys.argv[2]
checksums = sys.argv[3:]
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
        sha = checksums[sha_index]
        sha_index += 1
        out.append(f'{ms.group(1)}sha256 "{sha}"\n')
    else:
        out.append(line)

if sha_index != len(checksums):
    sys.exit(f'formula has {sha_index} sha256 lines but {len(checksums)} assets were verified')

with open(path, 'w') as f:
    f.writelines(out)
PY

printf 'autobump: wrote %s for %s (version %s)\n' "$FORMULA" "$tag" "$version"
