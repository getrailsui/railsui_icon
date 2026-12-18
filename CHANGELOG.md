# Changelog

## [Unreleased]

## [1.2.2] - 2026-12-18

### Security

- `icon` only accepts names made of lowercase letters, numbers and dashes. A name
  containing `../` could read an `.svg` file outside the gem. Reported by kta1kri.

## [1.2.1] - 2026-12-18

### Changed

- Each bundled icon is read and parsed once, so rendering it again is faster.

## [1.2.0] - 2026-12-18

See the [commits](https://github.com/getrailsui/railsui_icon/compare/v1.1.1...v1.2.0).

## [1.0.0] - 2024-07-06

- Added first version of railsui_icon
