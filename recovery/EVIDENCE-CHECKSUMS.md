# Captured evidence survives Git checkout byte for byte

The seven retained `original-*.json` fixtures now have a manifest of their
captured byte lengths and SHA-256 values:
`beta5-reference/captured-fixture-checksums.json`.
`scripts/Verify-RecoveryEvidence.ps1` checks every listed file and rejects
unlisted original JSON fixtures. The milestone publisher runs this check
before Flutter analysis/tests and before any remote branch/tag push.

A checkout experiment found that `core.autocrlf=true` changed three original
character exports: only four of seven fixtures matched their captured bytes.
Those line-ending conversions would invalidate the recorded original
checksums even though the JSON still parsed.

The repository attributes now disable text normalization for captured original
JSON and recognize original CRLF terminators during whitespace checks. Three
earlier JSON captures had already been normalized in the Git index; re-adding
their unchanged working files preserves the exact bytes matching the hashes
already recorded in their recovery notes. Their JSON values did not change.
App source and ordinary source-file line-ending policy are unaffected.

Verification completed in isolated workspace copies:

- Actual index checkouts with `core.autocrlf=true` and `false` both retained
  all seven source lengths/checksums.
- The checker accepted all seven unmodified captured fixtures.
- Appending a newline to a temporary fixture was rejected.
- A same-length byte substitution in a temporary fixture was rejected.
- Adding an unlisted temporary original JSON fixture was rejected.
- The three index repairs had no differences when ignoring end-of-line
  whitespace; recorded source checksums still matched.

Run `./scripts/Verify-RecoveryEvidence.ps1` for a read-only check. New original
captures require a reviewed manifest entry. Do not regenerate hashes simply
to accept an unexplained change to surviving evidence. Binary screenshots,
APKs and WAVs are outside this seven-JSON manifest; the existing APK milestone
source/test/package/signature/checksum verification remains separate.
