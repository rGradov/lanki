cask "lanki" do
  version "2.1.0"
  # Regenerate on every release: `shasum -a 256 Lankiv<version>.dmg`.
  # The `update-cask.yml` workflow overwrites this automatically on release.
  sha256 "a09e8c8e2d7699208236e02244bc67e42f4d886d444b980b6851ba093d391642"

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
