# Changelog

All notable changes to this project will be documented in this file.

The format is based on [Keep a Changelog](https://keepachangelog.com/en/1.0.0/),
and this project adheres to [Semantic Versioning](https://semver.org/spec/v2.0.0.html).

## [2.0.0] - 2026-12-25

### Changed

- Command duration timer now shows hours and days for long-running commands (e.g. `4h 36m 51.3s` instead of `276m 51.3s`).
- Up to 12 times faster prompt: the path, branch, and status now come from a single `git status`, and no command runs outside a Git repository.
- After entering a repository or switching branches, the branch is right from the start, instead of a moment later.
- The `ZSH_THEME_GIT_*` variables no longer change the prompt. Use the `SPACESHIT_*` ones.

### Fixed

- Files with more than one change, such as renamed and then modified, no longer show as a clean repository.
- Every kind of merge conflict now shows, not only files changed on both sides.

## [1.0.0] - 2026-04-28

### Added

- Initial release of Spaceshit ZSH Theme.
- Compact path display rooted at the current Git repository.
- Git branch and status integration via Oh My Zsh helpers.
- Command duration timer with customizable threshold and precision.
- Visual feedback for command success/error (green/red arrow).
- Customizable colors for all prompt segments.
- Customizable Git status symbols via environment variables.
