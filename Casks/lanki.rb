cask "lanki" do
  version "2.1.1"
  # Regenerate on every release: `shasum -a 256 Lankiv<version>.dmg`.
  # The `update-cask.yml` workflow overwrites this automatically on release.
  sha256 "9fb134eaf432009cef31acce4327ada26510861e33c42197e8280faa3ac0cf24"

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
