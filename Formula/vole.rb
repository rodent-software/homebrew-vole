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
  version "0.1.0-rc4"
  license "Apache-2.0"

  # Release links on the homepage look like <a href="/vole/releases/v0.1.0-rc4">
  # — no trailing slash, and pre-releases carry a -rcN suffix. The version group
  # has to admit both, or livecheck finds nothing (and, if it matched only the
  # numeric part, it would offer 0.1.0 over the pinned 0.1.0-rc4 forever).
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
      sha256 "b4645b1e177f5cb0957c11aa3dc0b4de6f92cad6ff00390fc81d360ee8da3f5b"
    end
    on_intel do
      url "https://rodent.software/vole/releases/v#{version}/artifacts/vole-darwin-amd64"
      sha256 "4014b6b58dc01e6b85802b2551ab10ad61d73a85af52a7598930692c82d44f84"
    end
  end

  on_linux do
    on_arm do
      url "https://rodent.software/vole/releases/v#{version}/artifacts/vole-linux-arm64"
      sha256 "5c11bd2504d8170eff2de245991693f6cc2b6eddd51abd4dfa276f17b457c794"
    end
    on_intel do
      url "https://rodent.software/vole/releases/v#{version}/artifacts/vole-linux-amd64"
      sha256 "baa12605e69ddf5a279b83f6a067c11fcd0bc6d262215af931329f61ef6cbb20"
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
