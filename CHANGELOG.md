# Changelog

This project follows [Semantic Versioning](https://semver.org/spec/v2.0.0.html) and
[Keep a Changelog](https://keepachangelog.com/en/1.1.0/).

## 1.0.0 - 2026-12-04

### Added

- Ruby DSL for creating SVG drawings, with reusable components, geometry, grids, and rulers.
- `sumi` to run drawing scripts and `imus` to produce Ruby source or normalized SVG from SVG.
- PNG and PDF export, with native Toji imprinting for editable PDF paint and page metadata.
- A RuboCop plugin and bundled guide for `.sumi` scripts.

### Changed

- Sumi requires Ruby 4.0 or later.

## 0.42.0 - 2026-07-04

### Fixed

- Removed parent-directory license paths from gem packages so published gems install cleanly.

## 0.73.1 - 2026-07-04

### Fixed

- Corrected the SVG standard `seashell` color value.
- Deferred `sevgi-sundries` export loading in graphics so optional native export dependencies are only loaded when
  `PDF` or `PNG` export is used.
- Removed a shadowed block parameter in graphics dispatch.
- Fixed component lint task execution from the repository root.

### Changed

- Updated the development Ruby version to 4.0.5 and refreshed the bundle.
- Adopted rubyfmt-driven formatting and updated RuboCop configuration.

## 0.73.0 - 2026-05-01

Initial release.
