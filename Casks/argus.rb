cask "argus" do
  version "0.2.1"
  sha256 "4f14ddcfa9760352ace629fa9ca418bfea7884b1b20771c5ec9eb7db4a46e919"

  url "https://github.com/ssdev-labs/homebrew-tap/releases/download/argus-v#{version}/argus-mac-arm64.zip"
  name "Argus"
  desc "Personal bot app built on Pi Roam"
  homepage "https://github.com/ssdev-labs/homebrew-tap"

  livecheck do
    skip "Auto-generated on release."
  end

  depends_on arch: :arm64
  depends_on macos: :ventura

  app "Argus.app"

  caveats <<~EOS
    This build is not notarized by Apple. If macOS blocks its first launch,
    remove the quarantine attribute from this app only, then open it:

      /usr/bin/xattr -dr com.apple.quarantine "/Applications/Argus.app"
      open "/Applications/Argus.app"
  EOS
end
