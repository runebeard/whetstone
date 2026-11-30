# Whetstone recovery

## Current checkpoint — 30 November 2026

The latest verified app source is `fa09e9554b6e4ef1d63dc89aa5abf03d9b380fcd`, backed up on `recovery/beta5` and tagged `milestone/druid-form-expiry-2026-11-30`. All 1,484 Flutter tests passed with clean analysis and Android build/package/label/signature checks. Preserved `outputs/Whetstone-recovery-druid-form-expiry-2026-11-30-debug.apk` and source/test/checksum JSON; SHA-256 `aec8e57057322642460bfe4c5e3c3a643c499ce82e15342141cfe51dd3089dc4`. The publisher verified the seven captured original JSON fixtures before testing and backing up the unchanged source.

This run completed four verified app milestones and added 50 regression checks (1,434 → 1,484): Black Bear with a saved two-Rend Multiattack; Brown Bear with separate Bite/Claw quotas and reaction-turn handling; Lion with one optional Roar replacement per Multiattack and standalone/readied non-damaging saves; and normalization of expired restored/live forms before applying Beast benefits. Cancellation, exact attack limits, independent critical dice, Action Surge/Extra Attack, portable reload and actual Vault editing are covered. See [Multiattack and expiry](recovery/BEAST-MULTIATTACK.md), [Brown Bear](recovery/BROWN-BEAR.md) and [Lion/Roar](recovery/LION-ROAR.md).

An isolated-emulator comparison recovered the original Brown Bear's physical scores, senses, attacks and Multiattack from the explicitly selected synthetic Druid's individual export. A smoke run installed the verified Brown Bear APK from `3f1a11b7bb4e9bbf8a9ca4f3b2c45356ba95ee92`, imported a synthetic paid mixed queue, checked exhausted weapons, force-stop/reopen persistence, remaining Bite damage and cancelled/confirmed fresh Multiattack after Next Turn. The emulator is shut down. Raw export/screenshots/UI captures remain local in `outputs/local-bear-evidence` after automatic publication review; only public creature statistics are committed. See [original/native comparison](recovery/BEAR-ANDROID-SMOKE.md). This native check predates Lion and the expiry fix; later changes have Flutter/build verification and still need installed-device comparison.

There are 55 suggested Beast blocks, including recovery-only Crab. Nine captured original selector entries lack blocks: Ape, Frog, Giant Frog, Giant Hyena, Giant Octopus, Giant Spider, Giant Toad, Octopus and Seahorse. Other Beast abilities, original known-form management, separate form cards/import conversion, higher-level creation and full Beta 5 parity remain open. Fifteen broad plan items remain; these are not a count of individual missing features. Existing origins, Ranger, spell/action and earlier Druid recovery history follows below and in [PLANS.md](PLANS.md).

Origins recovery covers nine Basic Rules species, four backgrounds, ten Origin feat choices, class/background gear or gold for all twelve classes, validated training/score choices, managed origin spells/free casts, selected trait benefits and safe editing. Earlier work includes High Elf cantrip replacement, Savage Attacker, Tavern Brawler, Healer/kit charges, Magic Initiate advancement, Lucky, Musician, Orc traits, Stonecunning and Draconic Flight. This continued run added three preserved milestones and increased the full suite from 1,049 to 1,110 tests: Dragonborn Breath Weapon and all six Goliath ancestry workflows/Large Form; Escape Grapple with Powerful Build; and conditional Dwarf/Elf/Halfling saving-throw benefits. Each milestone passed full tests, analysis and Android build/package/signature checks and was backed up to GitHub. See [PLANS.md](PLANS.md) for checked work and remaining tasks, and [origin sources](recovery/ORIGINS-SOURCES.md) for evidence and reconstructed rules.

This continued run added three more verified and backed-up milestones with 49 new checks (1,110 → 1,159): level-1 Quick Create for all twelve classes with origin/equipment/spell choices and safe detailed-creator handoff; Ranger Favored Enemy/Hunter’s Mark free casts, target movement, damage and concentration/duration rules; and Ranger Tireless with temporary HP, rest exhaustion recovery and fixes for phone/large-text layouts. Each milestone passed full tests, analysis, Android build/package/signature checks and GitHub backup.

The next continuation added four verified milestones and 41 checks (1,159 → 1,200): Deft Explorer/Ranger Expertise and saved additional languages, Roving/Feral Senses guidance and Profile layout; Nature’s Veil costs and duration; Hunter’s Prey/rest choices plus Colossus Slayer confirmed-hit damage; and Horde Breaker extra attacks with ammunition, full weapon modifiers, critical-status preservation and a separate once-per-own-turn limit. All passed full tests, analysis, Android build/package/signature checks and GitHub backup. Other Hunter features and additional mastery/target interactions remain pending.

Fifteen broad plan items remain open; these are not a count of individual missing features. Higher-level Quick Create and remaining class-feature choices, complete feat/species/spell effect automation, original Beta 5 backup import, hands-on Android testing and exact parity still need work. No physical Android device was connected. Subsequent isolated-emulator checks launched both APKs and captured original data; complete workflow parity remains unverified. Custom packs and the Homebrew Builder remain outside the active recovery scope. The notes below retain the history of earlier recovery stages.

Next substantial targets include remaining Beast abilities and known-form/card management, original import conversion, higher-level Quick Create and remaining feat/spell effects. Precise Hunter and marked-target search Advantage require table confirmation; the mark’s damage control confirms an actual attack-roll hit and leaves target HP/resistance at the table. Sleeping Long Rest ends Hunter’s Mark, while an awake Elf Trance advances four hours of its duration. Goliath carrying capacity, ancestry target effects/expiry and any Fire/Frost critical-hit adjustments remain table-managed. Escape Grapple clears the shared condition only for a confirmed final grapple; later post-roll bonuses and condition corrections remain at the table. Tracked rules are reconstructed from official references and surviving APK symbols, not recovered Dart source. Ally Inspiration pools/transfers, target movement/saves, stone contact, Tremorsense limits and flying/falling remain table-managed where the app says so. Timed traits use explicit elapsed minutes outside combat rather than wall-clock timers. The latest APK remains a Recovery build. Initial emulator comparison is documented separately; complete original-device parity remains unverified.

This working copy starts from Alpha 1, commit e5c688dcaff33ee3d63ed89d95225d4ece92402b. The Flutter implementation starts at that baseline and now preserves opaque saved class rules. The four WAV files in assets/sounds came from the Beta 5 APK and are staged for future audio integration. The release notes and the surviving offline builder HTML and CSS are in recovery/. The builder still needs builder-core.js and builder-ui.js.

## Beta 5 reconstruction

1. Compare Beta 5 exported JSON against the Alpha schema in pack-authoring-kit/ and the decoder in lib/persistence/portable_content_pack_document.dart. Preserve schema-v1 imports and old saves. Use the APK and release notes to confirm behavior where the newer JSON format is unavailable.
2. Add authored class rules to pack import and detailed level-1 character creation. Keep a snapshot with the Character definition so portable character and vault backups can carry the rules independently of the installed pack.
3. Add rules-driven advancement alongside the Alpha manual advancement path. Use the Lantern Warden example from the release notes to check Ward and three Sparks at level 1, then Mend/Gift, a required vocation, and a four-Spark maximum at level 2. Check advancement with a spent Spark, and reopen the character after removing the source pack. Compare exact resource arithmetic and choice behavior against the APK.
4. Compare the newer spell, weapon and action fields and the in-app authoring flow against the APK. Keep later class progression preview-only where the release notes describe that limit.

## Evidence from the Beta 5 binary

Printable strings in the ARM64 Flutter library include savedClassRules, PackClassSnapshot.capture, PackClassSnapshot.decode, PackClassDefinition.fromJson, PackClassRulesAdapter and OwnedClassFirstAdvancementScreen. They also include classes, featureIdsByLevel, hitDie, savingThrows, skillChoiceCount and skillOptions. These strings identify likely fields and subsystems. They do not establish the document nesting, versions, or the format of a saved snapshot.

The character model now carries savedClassRules through edits, copies and serialization as opaque JSON data. The portable character test uses synthetic snapshot data. Compatibility with an actual Beta 5 export remains unverified.

A Beta 5 exported pack and a portable character export for an authored class would resolve the remaining format questions. If a Beta 5 instance is available, exports from the same character before and after level 2 with a spent Spark would also establish the resource arithmetic.

## Milestone backups

Use this Git checkout of the upstream repository on recovery/beta5. The publishing script expects Git, Flutter, and an authenticated origin with write access.

After committing a milestone on recovery/beta5, run:

    ./scripts/Publish-Milestone.ps1 -Milestone recovery-baseline

The script runs Flutter analysis and tests, then atomically pushes the checked commit to the recovery branch and to the remote tag milestone/recovery-baseline. Use a fresh name for each milestone. This workflow has passed repeated full test/build/backup runs.

For an Android milestone, include `-BuildAndroid` and a dated milestone name, for example `./scripts/Publish-Milestone.ps1 -Milestone casting-recovery-2026-11-26 -BuildAndroid`. This also verifies the Recovery package, launcher label and signing certificate, preserves a uniquely named APK in the parent workspace's `outputs` folder, and writes its source commit, test count and SHA-256 record beside it. `Save-MilestoneApk.ps1` performs this preservation step after the build and clean-source check. A conflicting artifact or source record is rejected; choose a fresh milestone name. APKs remain local, while source and milestone tags are pushed to GitHub.

## Recovered Lantern authoring draft

recovery/pack-builder/lantern-homebrew.draft.json is a byte-for-byte copy of the supplied version-3 authoring draft. It provides a fixture for restoring standalone builder draft loading. Its entries cover a short-rest resource, a resource-funded timed state, two healing actions with a shared per-activation limit, a state-ending action, a finesse weapon, and a cantrip. Keep draft loading separate from app content-pack import. The draft has no class entry or level table, and it does not establish the exported pack layout.

## Recovered Lantern pack export

recovery/pack-builder/lantern-homebrew.pack.json is the matching standalone builder export. Its envelope uses format whetstone-content-pack and schemaVersion 22. Alpha's portable pack decoder currently accepts version 1 only.

The draft action entries become pack features with actionMenu.options. The menu references the generated resource ID. Ward activates a namespaced state for three turns, Mend and Gift require that state and share one stateUseId, and Lower Ward ends it. The resource exports an explicit initialValue of 3 and a shortRest rechargePeriod. The weapon exports attack ability, proficiency and damage modifier flags, an equipment bonus, category and finesse. The spell exports class IDs, components, casting details and roll settings. Preserve these fields when implementing version 22 rather than relaxing the version check and losing behavior.

This export has no classes collection, level progression or character-owned snapshot. A class-bearing pack or an exported authored character would provide the remaining format evidence.

## Recovered Deathstalker class export

recovery/pack-builder/deathstalker.pack.json supplies the class format. Its pack envelope uses schemaVersion 3, whereas the Lantern action pack uses 22. Keep the document version distinct from the pack metadata version and do not assume these two exports establish a single version-selection rule.

The class appears under pack.classes. The fixture covers hitDie, savingThrows, skillChoiceCount, skillOptions, subclassLevels, featureIdsByLevel, resources.grantLevels, resources.scaling and entryRules (including initialTraining and equipmentOptions). Verified that its class references resolve to exported features, the Deathmarks resource and the Deathblade item.

Use the fixture to check that Silent hunter appears at level 1 and Shadow step at level 2. Mark prey and Deathmarks are level-3 data, with the resource maximum changing again at level 5. The choices array is empty. The skill bonus in Silent hunter and the teleport and recharge text in Shadow step are prose in this export. Preserve that prose without inventing automation. The fixture does not show a populated choice or a character-owned savedClassRules snapshot.

Schema-3 packs with class definitions can now be installed as library previews. Their full payload survives catalog reload and portable re-encoding. The preview does not expose partial combat entries to the character editor. Schema 22 and playable class creation and advancement remain open.

The character editor now offers a first playable slice for noncasting schema-3 classes with descriptive level-1 and level-2 grants, no early resource grants or progression choices, and at most one starting equipment option. It uses the existing proficiency controls for class skill picks, stores a recovery-format snapshot, and uses a fixed-average hit point increase at level 2. Starting gold is a zero-weight inventory entry and linked equipment is represented as inventory. Training enforcement, early resource progression, choices, action automation and schema 22 remain open. These changes have not been built or run.

Authored class creation and first advancement now handle grantLevels and baseByLevel. A maximum change preserves the number of spent uses. The advancement dialog previews later feature grants and resource changes, including Deathstalker's Mark Prey and Deathmarks. Levels 3–20 have no save path. Advanced choices, training and action rules still need implementation.

