# Changelog

All notable changes to BetterMagic are documented in this file.

## v0.2.1 - 2026-06-06

### Fixed

- 修复若干显示、打包与安装镜像体验问题。

## v0.2.0 - 2026-06-04

### Added

- Added support for two-finger and four-finger tap and directional swipe
  gestures while preserving existing three-finger gesture identifiers.

### Changed

- The settings UI now groups gestures by finger count when adding mappings.
- The version shown in the settings UI now comes from the app bundle metadata.
- The manual update entry now points to the canonical `llfzzz/BetterMagic`
  GitHub Releases page.

### Notes

- Automatic update packaging and notarized tag releases are deferred until the
  Apple Developer Program enrollment is approved.

## v0.1.0 - 2026-06-04

### Added

- Added the macOS menu bar app MVP for Magic Mouse gesture configuration.
- Added global gesture mappings and per-application overrides.
- Added support for three-finger tap and four directional three-finger swipes.
- Added action routing for middle click, keyboard shortcuts, Mission Control,
  Show Desktop, Launchpad, application activation, and disabled actions.
- Added custom keyboard shortcut recording in the settings UI.
- Added app icon source assets and generated macOS iconset resources.
- Added local build, install, smoke-test, stable-signing, and notarization helper
  scripts.
- Added release packaging for a drag-to-Applications macOS DMG.

### Changed

- Default profiles now start with no enabled gesture mappings.
- Dock-managed macOS system actions route through Dock notifications instead of
  simulated keyboard shortcuts.
- Local profile migration backs up and clears early default mappings.

### Notes

- This version depends on Apple's private `MultitouchSupport.framework`.
- The GitHub release assets are ad-hoc signed unless they are built with a
  Developer ID certificate and notarized locally before upload.
