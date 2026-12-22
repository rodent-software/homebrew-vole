# typed: false
# frozen_string_literal: true

# Paca — fast, ephemeral VMs for sandboxed workflows.
#
# The host CLI is a single binary that embeds the guest agents. On macOS it
# links Virtualization.framework; releases publish Apple silicon and Intel
# Darwin builds.
class Paca < Formula
  desc "Fast, ephemeral VMs for sandboxed workflows"
  homepage "https://rodent.software/paca"
  version "0.2.0"
  license "Apache-2.0"

  # Release links on the homepage look like <a href="/paca/releases/v0.2.0">
  # — no trailing slash, and pre-releases carry a -rcN suffix. The version group
  # has to admit both, or livecheck finds nothing (and, if it matched only the
  # numeric part, it would offer 0.2.0 over a pinned pre-release forever).
  livecheck do
    url :homepage
    regex(%r{href=["']?[^"' >]*?/releases/v?(\d+(?:\.\d+)+(?:-[0-9a-z][0-9a-z.]*)?)["' >/]}i)
  end

  depends_on :macos

  # The Darwin binary is attached under releases/<tag>/artifacts/ and covered by
  # that release's SHA256SUMS.darwin. The checksum below is pinned against that
  # list; the autobump script refreshes it (and the version) when a new release
  # is published, and fails rather than ship a checksum that does not match the
  # downloaded asset.
  on_macos do
    on_arm do
      url "https://rodent.software/paca/releases/v#{version}/artifacts/paca-darwin-arm64"
      sha256 "3a7d7f7ac668d9d0b43b89c66990f5a121d312ed9140a1b146def9cb6afef0b6"
    end
    on_intel do
      url "https://rodent.software/paca/releases/v#{version}/artifacts/paca-darwin-amd64"
      sha256 "54d0d30db71b2a12a34b9af17927453f10b16c225f5a338a0a8563004b607f63"
    end
  end

  def install
    arch = Hardware::CPU.arm? ? "arm64" : "amd64"
    bin.install "paca-darwin-#{arch}" => "paca"
  end

  test do
    assert_match version.to_s, shell_output("#{bin}/paca version")
  end
end
