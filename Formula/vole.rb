# typed: false
# frozen_string_literal: true

# Vole — a forge that lives in your Git repository.
#
# One binary, one config file, no extra services. The same binary is the server
# (vole serve), the CLI, and the CI runner (vole runner), so this formula installs
# a single static executable and nothing else.
class Vole < Formula
  desc "Forge that lives in your Git repository"
  homepage "https://rodent.software/vole"
  version "0.2.0"
  license "Apache-2.0"

  livecheck do
    url :homepage
    regex(%r{href=["']?[^"' >]*?/releases/v?(\d+(?:\.\d+)+)/}i)
  end

  depends_on "git"

  # The binaries are cross-compiled and attached to each release under
  # releases/<tag>/artifacts/, covered by that release's SHA256SUMS. The checksums
  # below are pinned against that list; the autobump script refreshes them (and
  # the version) when a new release is published, and fails rather than ship a
  # checksum that does not match the downloaded asset.
  on_macos do
    on_arm do
      url "https://rodent.software/vole/releases/v#{version}/artifacts/vole-darwin-arm64"
      sha256 "4d0a6211885bece9249a0dbe47b0c61121758cf70f447044a504cfb975d255df"
    end
    on_intel do
      url "https://rodent.software/vole/releases/v#{version}/artifacts/vole-darwin-amd64"
      sha256 "7bf370f0ac4c97c17c47a8198a22a7048a67ba8b4f6ed5fabaafad1edb66621d"
    end
  end

  on_linux do
    on_arm do
      url "https://rodent.software/vole/releases/v#{version}/artifacts/vole-linux-arm64"
      sha256 "980e8dfd779bddf002322ceeed2a449352ddb67f6050649503fb1f631e4df828"
    end
    on_intel do
      url "https://rodent.software/vole/releases/v#{version}/artifacts/vole-linux-amd64"
      sha256 "58a0ec3f043c5ddb77704b29f54f8cbb995392d64c696b92accfc31c68e7a8a5"
    end
  end

  def install
    os = OS.mac? ? "darwin" : "linux"
    arch = Hardware::CPU.arm? ? "arm64" : "amd64"
    bin.install "vole-#{os}-#{arch}" => "vole"
  end

  # brew services start vole runs the forge in the background. A LaunchAgent
  # cannot bind a privileged port, so this serves on the default unprivileged SSH
  # and HTTP listeners; see the deployment docs for a socket-activated daemon.
  service do
    run [opt_bin/"vole", "serve"]
    log_path var/"log/vole.log"
    error_log_path var/"log/vole.log"
    keep_alive true
    run_type :immediate
  end

  test do
    assert_match version.to_s, shell_output("#{bin}/vole version")
  end
end
