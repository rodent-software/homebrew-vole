# typed: false
# frozen_string_literal: true

# Paca — fast, ephemeral VMs for sandboxed workflows.
#
# The host CLI is a single binary that embeds the guest agents. On macOS it
# links Virtualization.framework; the v0.1.0-rc1 release currently publishes
# only the Apple silicon Darwin build.
class Paca < Formula
  desc "Fast, ephemeral VMs for sandboxed workflows"
  homepage "https://rodent.software/paca"
  version "0.1.0-rc1"
  license "Apache-2.0"

  # Release links on the homepage look like <a href="/paca/releases/v0.1.0-rc1">
  # — no trailing slash, and pre-releases carry a -rcN suffix. The version group
  # has to admit both, or livecheck finds nothing (and, if it matched only the
  # numeric part, it would offer 0.1.0 over the pinned 0.1.0-rc1 forever).
  livecheck do
    url :homepage
    regex(%r{href=["']?[^"' >]*?/releases/v?(\d+(?:\.\d+)+(?:-[0-9a-z][0-9a-z.]*)?)["' >/]}i)
  end

  depends_on :macos
  depends_on arch: :arm64

  # The Darwin binary is attached under releases/<tag>/artifacts/ and covered by
  # that release's SHA256SUMS.darwin. The checksum below is pinned against that
  # list; the autobump script refreshes it (and the version) when a new release
  # is published, and fails rather than ship a checksum that does not match the
  # downloaded asset.
  on_macos do
    on_arm do
      url "https://rodent.software/paca/releases/v#{version}/artifacts/paca-darwin-arm64"
      sha256 "a9bf1e60e51c2ddabf2315a7be23344e9076dfff2ff097c02bb0345b622620bc"
    end
  end

  def install
    bin.install "paca-darwin-arm64" => "paca"
  end

  test do
    assert_match version.to_s, shell_output("#{bin}/paca version")
  end
end
