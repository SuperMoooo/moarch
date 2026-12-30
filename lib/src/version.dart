/// Single source of truth for the CLI version string.
///
/// Keep this in sync with the `version:` field in `pubspec.yaml` — it can't
/// be read from the pubspec at runtime once the package is globally
/// activated, so it's duplicated here.
const packageVersion = '13.0.0';

/// The oldest moarch whose projects `create`, `update` and `doctor` still
/// know, the major this release belongs to.
///
/// Move it with every major version, and delete the code that only served the
/// projects it leaves behind.
const supportedSince = '13.0.0';
