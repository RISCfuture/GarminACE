# Change Log

## [3.0.0] - 2026-12-13

### Added

- `ChecklistFile.defaultGroupIndex` and `ChecklistFile.defaultChecklistIndex`
  hold the checklist the avionics open at startup, stored in header bytes 6–7.
  `ChecklistFile.defaultChecklist` returns that checklist. Both indexes are
  part of the JSON representation; JSON without them decodes as the first
  checklist of the first group.
- `ACEFileDecoder` verifies the trailing checksum and throws
  `DecoderError.checksumMismatch` when it doesn't match.

### Fixed

- `ACEFileDecoder` reads header bytes 6–7 as the default group and checklist
  indexes instead of as part of a format revision. Files whose default
  checklist wasn't the first checklist of the first or second group were
  rejected with `DecoderError.invalidMagicNumberOrRevision`.
- `ACEFileEncoder` writes the file's default checklist. It previously always
  wrote group 1, checklist 0, so the avionics opened the first checklist of the
  second group at startup.
- Empty header fields, group and checklist names, and item text decode as `""`.
  They previously threw `DecoderError.invalidHeader`, including in files
  `ACEFileEncoder` had written.
- A challenge/response item with an empty challenge or response decodes instead
  of crashing, and a response containing `~` keeps its text after the `~`. An
  item without a `~` throws `DecoderError.invalidItem`.
- Files whose checksum contains a byte with no CP1252 character (0x81, 0x8D,
  0x8F, 0x90 or 0x9D) decode. About 1 in 13 files was rejected with
  `DecoderError.invalidEncoding`.
- An invalid group name, checklist name or item throws `invalidGroup`,
  `invalidChecklist` or `invalidItem` instead of `invalidHeader`.

### Breaking

- `DecoderError` has a new case, `checksumMismatch`, and `EncoderError` has a
  new case, `invalidDefaultChecklist(groupIndex:checklistIndex:)`. Exhaustive
  `switch` statements over either must handle them.
- `ACEFileEncoder` throws `EncoderError.invalidDefaultChecklist` when the
  default indexes don't refer to a checklist in the file, including a file with
  no checklists.
- `ACEFileDecoder` rejects files whose checksum doesn't match their contents.

## [2.1.0] - 2026-10-28

### Changed

- Building the package now needs Swift 6.2 or newer. The manifest moves to
  tools version 6.2 to enable strict memory safety (SE-0458).

### Removed

- Dropped the CryptoSwift dependency. The `.ace` trailer checksum is computed
  by a local reflected CRC-32 implementation, so the package now depends only
  on SwiftScanner.

## [2.0.0] - 2026-09-14

### Changed

- Lowered the minimum platform versions to macOS 13, iOS 16, watchOS 9, and
  tvOS 16 (from macOS 14, iOS 17, watchOS 10, and tvOS 17). Nothing in the
  package required the higher versions.

### Fixed

- `ACEFileDecoder` now has a public initializer. It was previously impossible to
  instantiate the decoder from outside the module.
- Item type `a` (caution) is now decoded. Files containing a caution previously
  failed with `DecoderError.invalidItem`.
- Item type `c` is now decoded as `Checklist.Item.challenge`, a checkable item
  with no response, rather than as a caution.
- Centered text is encoded as a lowercase `c`, matching the files the Garmin
  Aviation Checklist Editor produces.
- `ACEFileDecoder` accepts revision `0100` in addition to `0110`.
- Corrected the usage examples in the README and DocC documentation.

### Breaking

- `Checklist.Item` has a new case, `challenge(text:indent:)`. Exhaustive
  `switch` statements over `Checklist.Item` must handle it.
- Items that previously decoded as `caution` now decode as `challenge`, and
  `caution` is written as `a` rather than `c`.

## [1.0.1] - 2026-06-26

### Changed

- Adopted the Approachable Concurrency upcoming features
  (`NonisolatedNonsendingByDefault`, `InferIsolatedConformances`). The library
  is fully synchronous, so there is no change to the public API or behavior.

## [1.0.0] - 2024-04-03

Initial release.
