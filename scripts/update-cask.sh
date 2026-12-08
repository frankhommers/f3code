#!/usr/bin/env bash
# Prints the Homebrew cask for an F3 Code release (casks/f3-code.rb in frankhommers/homebrew-tap).
# Usage: scripts/update-cask.sh <version> <release tag> <sha256 arm64 zip> <sha256 x64 zip>
set -euo pipefail
VERSION="${1:?usage: update-cask.sh <version> <tag> <sha arm64> <sha x64>}"
TAG="${2:?usage: update-cask.sh <version> <tag> <sha arm64> <sha x64>}"
SHA_ARM="${3:?usage: update-cask.sh <version> <tag> <sha arm64> <sha x64>}"
SHA_INTEL="${4:?usage: update-cask.sh <version> <tag> <sha arm64> <sha x64>}"

cat <<EOF
# frozen_string_literal: true

# Written by scripts/update-cask.sh in frankhommers/f3code; changes here are overwritten.
cask "f3-code" do
  arch arm: "arm64", intel: "x64"

  version "${VERSION},${TAG}"
  sha256 arm:   "${SHA_ARM}",
         intel: "${SHA_INTEL}"

  url "https://github.com/frankhommers/f3code/releases/download/#{version.csv.second}/F3-Code-mac-#{arch}.zip"
  name "F3 Code"
  desc "T3 Code with a few patches on top"
  homepage "https://github.com/frankhommers/f3code"

  livecheck do
    url :url
    strategy :github_latest
  end

  # F3 Code updates itself from its GitHub releases.
  auto_updates true
  depends_on macos: :monterey

  app "F3 Code.app"

  # The app is not notarized; without this macOS calls the download damaged. Runs on the
  # unpacked app before it moves to the Applications folder.
  preflight_steps do
    run "/usr/bin/xattr",
        args:           ["-dr", "com.apple.quarantine", "F3 Code.app"],
        chdir:          ".",
        writable_paths: ["F3 Code.app"]
  end

  # Chats and settings belong to T3 Code (~/.t3 and its app folder), so zap removes nothing.
end
EOF
