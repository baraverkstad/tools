# Changelog

## v1.4 - 2026-12-18

- Added `frontmatter --check` to test for complete front matter
- Added `frontmatter --strip` to print documents without their front matter
- Added `frontmatter --fields` to select and order fields in both output modes
- Added `frontmatter --get` to print the raw YAML value of a top-level field
- Added standard input support to `frontmatter` using `-`
- Added multiline text previews to `frontmatter --summary`
- Added support for CRLF line endings in `frontmatter`
- Changed how `frontmatter --summary` shows empty, missing and nested values
- Changed `frontmatter` to stop parsing once it has the requested metadata
- Changed `frontmatter` to silently skip files without front matter by default
- Changed `frontmatter --summary` to omit rows for files without front matter
- Changed `frontmatter` to exit 2 on bad paths, read errors or unclosed blocks
- Fixed `frontmatter` printing incomplete blocks
- Fixed `frontmatter` mistaking Markdown horizontal rules for front matter
- Fixed `frontmatter` skipping directories passed as symbolic links
- Fixed `frontmatter` misreading filenames such as `topic=example.md`
- Fixed `frontmatter --summary` splitting paths with spaces or fields with pipes
- Fixed `frontmatter --summary` printing a header when no files match
- [Changes](https://github.com/baraverkstad/tools/compare/v1.3...v1.4)

## v1.3 - 2026-06-11

- Fixed `git-uptodate` errors for branches with missing upstream refs
- [Changes](https://github.com/baraverkstad/tools/compare/v1.2...v1.3)

## v1.2 - 2026-05-31

- Added `--summary` output mode in `frontmatter`
- Added `--titles` extraction option in `frontmatter`
- [Changes](https://github.com/baraverkstad/tools/compare/v1.1...v1.2)

## v1.1 - 2026-05-25

- Added Homebrew formulas for `frontmatter` and `git-uptodate`
- Changed `git-uptodate` to display linked worktrees
- [Changes](https://github.com/baraverkstad/tools/compare/v1.0...v1.1)

## v1.0 - 2026-05-07

- Initial release
- [Commit list](https://github.com/baraverkstad/tools/commits/v1.0/)
