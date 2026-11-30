# Original Beta 5 emulator evidence — 29 November 2026

The user-provided `Whetstone-0.1.0-beta.5-android.apk` was installed in an isolated AOSP Android 35 x86_64 emulator named `WhetstoneRecoveryTest`. Android Emulator 37.3.10 reported usable WHPX acceleration. Both the original package (`com.runebeard.whetstone`, version code 9) and the Recovery package installed and launched successfully. This is emulator startup evidence, not full original-APK parity or physical-device verification. The emulator was shut down after collecting the fixtures.

The original onboarding, Content Library and Quick Create level/class/review screens were inspected. Installing its bundled D&D 2024 SRD pack enabled Quick Create. Its level-1 Ranger suggestion was Orc/Criminal with 12 HP, AC 15 and scores STR 12 / DEX 17 / CON 14 / INT 10 / WIS 14 / CHA 8. The recovered Quick Create currently uses different suggested species defaults. The original Start Playing button did not advance in these attempts; Customise opened the full creator. That behavior has not yet been diagnosed and is not being treated as a proven source-app defect.

The Recovery APK from source `3d0f387b1d988a2c30adaf1902227a0b6f90cf14` launched to onboarding. Its screen still uses the inherited Alpha heading/footer; the installed package and launcher label correctly identify it as Recovery. That visible identity discrepancy remains open. Screenshots are preserved in the parent workspace's `outputs` folder as `beta5-emulator-first-launch.png`, `beta5-emulator-quick-review.png`, and `recovery-emulator-first-launch.png`.

Follow-up, 30 November: the Flutter heading, application title and first-launch
footer now identify this as Whetstone Recovery / Recovery 0.1.0. The heading
truncates safely on narrow app bars, with its full build label in the tooltip.
Focused startup, vault and larger-text checks pass. The archived base Android
release metadata is retained; the milestone publisher verifies the isolated
debug package and Recovery launcher label. This corrects the observed Flutter
identity discrepancy without claiming Beta 5 parity.

## Reference data

- `beta5-reference/original-installed-srd-packs.json` was copied from the original app's content-library storage after installing its bundled SRD pack. It contains storage schema version 1, pack version `5.2.1+automation.44`, 844 entries, 339 spells, 39 weapons and 448 items, plus a ruleset with 12 class labels and four backgrounds. The class records contain ID/name/description, not the lost procedural class-automation implementation. This is reference evidence; adding custom-pack support or the Homebrew Builder remains out of scope.
- `beta5-reference/rowan-original-beta5.character.json` was captured from the original app's Export Character screen after restoring its sample characters and choosing Rowan, the level-5 Ranger. This is original app-generated sample data, not a user's private character or a reconstructed export.

The Rowan envelope uses the same `whetstone-character` format and schema version 1 as the recovery format, but its contents differ. In particular, `classLevels` is a list, resource recharge periods are lists, and live state uses fields such as `usedActionEconomy`, `activeEffects`, `turnUses` and remaining Hit Dice. The previous recovery decoder failed with a list-to-string type error. It also lacks mappings for several of those fields. A clear format rejection now prevents this original shape from reaching incompatible nested parsing; complete conversion remains open. Do not claim original Beta 5 backup compatibility from recovery-format round-trip tests.

The SRD pack includes its original license and attribution metadata. SRD 5.2.1 is published by Wizards of the Coast under CC BY 4.0. Preserve that attribution when deriving recovered catalogs from these references.

Follow-up Android verification, 30 November: source `6fda63adbe29b6a23457db39f79170ea3d5a8668` (1,246 tests) installed successfully over the existing Recovery package. Cold launch displayed Whetstone Recovery. The earlier saved Wish entry was observed in the sample Eldrin Spellbook after both emulator/app restart and APK update, with its original reference text. This closes the earlier sample restart-persistence uncertainty. No crash-buffer entries were reported; the emulator was shut down. Full physical-device and original-workflow parity remain open.

Follow-up, 30 November: the original Quick Create Start Playing uncertainty is
resolved. A required name field was below the initial review viewport. After
scrolling and naming the test Ranger, Start Playing succeeded. The original
level-5 Ranger/Hunter was exported through the UI and preserved; see
[BETA5-QUICK-RANGER5.md](BETA5-QUICK-RANGER5.md). The emulator was shut down.
