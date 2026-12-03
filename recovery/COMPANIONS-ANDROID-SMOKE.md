# Steed and familiar reference Android checks — 3 December 2026

Tested only the owned WhetstoneRecoveryTest emulator (emulator-5556), package
com.runebeard.whetstone.recovery, and synthetic Recovery Tracked Toad Check.
Original-source comparisons used only synthetic Recovery-Druid-Eight. No
original vault/store or private import was copied; homebrew stayed out of scope.

## Exact builds

- Steed source: 1081108e4e93f48ddf7042e6584033f36beefa79; all 1,836 tests,
  clean analysis, Android package/label/signature checks and GitHub backup passed.
  APK: outputs/Whetstone-recovery-otherworldly-steed-2026-12-03-debug.apk.
  SHA-256: 7cee3a3b3f151e1f1b486ee4ffae815c81b6da5452372712434d99c407426826.
- Familiar reference source: ec52ae1b72a93e76f1f931df2f071cdddcc0fb66; all 1,844
  tests, clean analysis, Android checks and GitHub backup passed. APK:
  outputs/Whetstone-recovery-familiar-reference-details-2026-12-03-debug.apk.
  SHA-256: 44377bad2964ba68425d1b64e98bd6d0296a027f32ffd932d78f3bcb98ee33d7.
- Both APK hashes were checked before upgrade installation. Certificate SHA-256:
  d858e643337689a7aee6a141a5d49a8771ff85c4d49ee6a3c0125eb93543e713.
  Immutable APK JSON records retain their initial deviceVerification=Pending;
  installed results are recorded here rather than rewriting those artifacts.

The first reference full run ended with ten Hunter tests incomplete. All ten
passed in isolation; the complete rerun passed all 1,844 before building/pushing.

## Steed checks

On the Steed APK, level-2 Celestial preview showed HP 25/AC 12/walk 60. Draft
level-9 Fey showed HP 95/AC 19/walk and fly 60; Cancel created no card and reopening
reset to level-2 Celestial. Added Celestial, changed only its HP to 24/25 and
conditions to Blinded. Added a separate Bat at 1/1 and level-9 Fiend at 95/95,
then changed only Fiend HP to 94/95. Reference text showed Life Bond, Healing
Touch, Fell Glare DC 16, telepathy, senses and non-clickable Slam as expected.

At system font scale 1.6, Fiend's long card, conditions, Remove confirmation and
Keep remained accessible. Normal font was restored in a finally block. All three
records survived emulator reboot and upgrade to the exact reference APK:
Celestial 24/25 with Blinded, Fiend 94/95, Bat 1/1. Fresh post-upgrade captures
confirmed the values and Celestial condition; no casting cost was charged.

Confirmed removal of Celestial retained Fiend and Bat, removal of Fiend retained
Bat, and removal of Bat left no temporary familiar/companion headers. Zero-HP
retention and all 24 type/slot combinations are covered by automated checks;
native testing here sampled the specified choices rather than every combination.

## Familiar reference checks

On the reference APK, added Imp and expanded its exact source defenses, Magic
Resistance, Invisibility, Shape-Shift, skills and Sting description. The Sting
node was read-only; tapping it produced an identical complete UI XML hash before
and after. Damaged Imp to 20/21. At scale 1.6, long reference text, manual HP,
conditions, Charmed saving, Remove confirmation and Keep were accessible. Restored
normal font. Cold restart retained Imp 20/21, Charmed and reference descriptions;
confirmed removal then left no temporary companions.

All seven special profiles' reference rendering and state isolation have widget
coverage; installed reference testing sampled Imp. No monster attacks, automatic
defenses/traits, daily use resources or casting eligibility were granted.

## Preserved state and local evidence

Final fresh captures retained owner HP 12/20, temp HP 8, summary AC 11, no owner
conditions, Round 4, spent Bonus Action with Action/Reaction available and Wild
Shape 1/3. Active Giant Toad remained HP 39/39, no form conditions, Bite +4 and
1d6 + 2 + 2d4. Descriptive Recovery Toad / Medium Test Beast / Darkvision 90 ft /
Common / Recovery note. and manual AC 12 / walking 0 / flying 0 / swimming None
were unchanged. Font is 1.0; temporary Steeds/familiars were removed.

Android's UI capture service intermittently returned null roots, including on
Home. The local helper now uses unique /data/local/tmp paths so failed captures
cannot silently reuse old XML. Failed restart attempts were discarded. Rebooting
the owned emulator restored reliable capture; restart/upgrade/cleanup evidence
above uses newly created captures after that recovery.

Raw XML stays outside Git in outputs/local-steed-recovery-evidence and
outputs/local-familiar-reference-evidence. These checks do not establish generic
companion editing, original controlled-creature import, spell linkage, automatic
traits, complete original lifecycle or full Beta 5 parity.
