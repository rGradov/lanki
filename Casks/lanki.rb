cask "lanki" do
  version "2.1.4"
  # Regenerate on every release: `shasum -a 256 Lankiv<version>.dmg`.
  # The `update-cask.yml` workflow overwrites this automatically on release.
  sha256 "92be13a8b5b2aaae3f1b6533c4101857b5c91275bdc35312730c5a803d373351"

  url "https://github.com/rGradov/lanki/releases/download/v#{version}/Lankiv#{version}.dmg"
  name "Lanki"
  desc "Native macOS menu-bar language-learning assistant"
  homepage "https://github.com/rGradov/lanki"

  depends_on macos: :sonoma

  app "Lanki.app"

  zap trash: [
    "~/Library/Application Support/Lanki",
    "~/Library/Preferences/com.lanki.app.plist",
  ]
end
