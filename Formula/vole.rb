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

  # Release links on the homepage look like <a href="/vole/releases/v0.2.0">
  # — no trailing slash, and pre-releases carry a -rcN suffix. The version group
  # has to admit both, or livecheck finds nothing (and, if it matched only the
  # numeric part, it would offer 0.2.0 over a pinned pre-release forever).
  livecheck do
    url :homepage
    regex(%r{href=["']?[^"' >]*?/releases/v?(\d+(?:\.\d+)+(?:-[0-9a-z][0-9a-z.]*)?)["' >/]}i)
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
      sha256 "be40ab6d1fe5fd8ec19aff0ecdeaa64474f272f0432fd46d2071eea42fa203ca"
    end
    on_intel do
      url "https://rodent.software/vole/releases/v#{version}/artifacts/vole-darwin-amd64"
      sha256 "3b25a192f71563aca11f68abe73332b4a713198045257c8effe47c965e4f994b"
    end
  end

  on_linux do
    on_arm do
      url "https://rodent.software/vole/releases/v#{version}/artifacts/vole-linux-arm64"
      sha256 "9b19a9b2d019df5173a4547fba3d642455157c5856cd230a9b2e5445cec7419d"
    end
    on_intel do
      url "https://rodent.software/vole/releases/v#{version}/artifacts/vole-linux-amd64"
      sha256 "66b71708d06410b99ff52c862fbc8df5b4c7928a34a05ac3e0d7b0c73c5041a9"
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
