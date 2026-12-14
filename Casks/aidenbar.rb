cask "aidenbar" do
  version "0.1.0"
  sha256 "a4e6615951322fdaa15665251093d5c5c5135a40c2bac49b1635725c6163a973"

  url "https://github.com/PPACI/aiden-bar/releases/download/v#{version}/AidenBar-#{version}-universal.zip"
  name "AidenBar"
  desc "Native macOS menu bar app for the Fellow Aiden coffee maker"
  homepage "https://github.com/PPACI/aiden-bar"

  livecheck do
    url :url
    strategy :github_latest
  end

  depends_on macos: ">= :sonoma"

  app "AidenBar.app"

  zap trash: [
    "~/Library/Preferences/com.ppaci.aiden-bar.plist",
  ]

  caveats <<~EOS
    AidenBar is ad-hoc signed (not Apple-notarized).
    If macOS Gatekeeper blocks the first launch, run:
      xattr -dr com.apple.quarantine /Applications/AidenBar.app
  EOS
end
