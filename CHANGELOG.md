# Changelog
All notable changes to this project will be documented in this file.

The format is based on [Keep a Changelog](http://keepachangelog.com/en/1.0.0/)
and this project adheres to [Semantic Versioning](http://semver.org/spec/v2.0.0.html).

## [Unreleased]
### Removed
- **Breaking:** LCOV support. The `lcov` option in `.pronto.yml` now prints a warning and reports nothing, as does a missing coverage report. Use `simplecov` with the JSON report of `SimpleCov::Formatter::Undercover`, `coverage/coverage.json` by default

## [0.4.1] - 2026-10-17
### Changed
- Require `undercover` `>= 0.8`, `< 0.9`, because undercover 0.9.0 changes the changeset API

## [0.4.0] - 2025-11-15
### Added
- Update `undercover` to `0.8.2`

## [0.3.0] - 2025-07-13
### Added
- Update `undercover` to `0.7.3`, support new options and JSON formatter

## [0.2.0] - 2021-10-19
### Added
- Update `undercover` to `0.4.3`, now with branch coverage support (@korrs)

## [0.1.6] - 2020-02-06
### Changed
- Update pronto dependency

## [0.1.5] - 2019-03-19
### Added
- Use flagged_results accessor by @yassinecc

## [0.1.4] - 2019-03-19
### Added
- This `CHANGELOG.md`

### Changed
- support `pronto >= 0.9`

[Unreleased]: https://github.com/grodowski/pronto-undercover/compare/v0.4.1...HEAD
[0.4.1]: https://github.com/grodowski/pronto-undercover/compare/v0.4.0...v0.4.1
[0.4.0]: https://github.com/grodowski/pronto-undercover/compare/v0.3.0...v0.4.0
[0.3.0]: https://github.com/grodowski/pronto-undercover/compare/v0.2.0...v0.3.0
[0.2.0]: https://github.com/grodowski/pronto-undercover/compare/v0.1.6...v0.2.0
[0.1.6]: https://github.com/grodowski/pronto-undercover/compare/v0.1.5...v0.1.6
[0.1.5]: https://github.com/grodowski/pronto-undercover/compare/v0.1.4...v0.1.5
[0.1.4]: https://github.com/grodowski/pronto-undercover/compare/v0.1.3...v0.1.4
