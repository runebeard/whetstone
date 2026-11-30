# Original Beta 5 spell reference

The Add Spell editor now offers **Browse Beta 5 spells** in character creation,
advancement and the live Spellbook. Search the 339 original built-in SRD spells
by name or class and filter by level. Preview a spell, then choose **Use spell
details** to replace the current new-spell draft. Saving still uses the ordinary
editor; browsing or cancelling does not add a spell. Existing spell edits are
unchanged.

This is original reference text and casting metadata, not recovered Dart code
or complete spell automation. Templates preserve school/class lists, casting
time, range, material requirements, duration, concentration, ritual status,
description and higher-level/cantrip upgrade text. They start unprepared and
unpinned, with no assumed casting ability or damage/healing automation.
Additional effects, delayed damage, multiple projectiles, target requirements,
healing and other unsupported behavior must be resolved at the table. Players
can configure supported manual fields explicitly. Choosing a template clears
the previous draft's automation to avoid transferring another spell's rolls.

Source: `beta5-reference/original-installed-srd-packs.json`, exported from the
original Beta 5 APK's bundled library in our isolated emulator. See
[emulator verification](BETA5-EMULATOR-VERIFICATION.md). The generated Dart data
retains all 339 entries and can be regenerated from the repository root with
`dart scripts/generate_beta5_spell_reference.dart`. The existing origin/class
spell automation catalog is separate and is preserved.

This work includes material from the System Reference Document 5.2.1 by Wizards
of the Coast LLC, available at https://www.dndbeyond.com/srd. The System Reference
Document 5.2.1 is licensed under CC BY 4.0,
https://creativecommons.org/licenses/by/4.0/.

Changes: converted original bundled spell data into searchable reference
templates compatible with the recovery model. Unsupported structured automation
was intentionally not approximated; original rules descriptions and upgrade
text are retained. Attribution accompanies every copied template.

Focused checks compare every entry with the actual source fixture and cover
material costs/consumption, flags, character serialization, search, filtering,
preview cancellation, editor handoff, draft replacement and small-screen layout.
Original UI equivalence and full spell-effect parity remain open.

Android check: installed the verified 1,236-test milestone APK in the isolated Android 35 emulator, opened the sample Eldrin Spellbook, searched Wish, previewed the original description and saved it. Wish appeared unprepared under Other Spells with its reference text. The app cold-restarted successfully; the subsequent bounded UI sequence did not reach the saved spell, so restart persistence is not claimed as an emulator-verified result. No crash-buffer entries were reported. The emulator was shut down.

Follow-up, 30 November: the 1,246-test Recovery identity APK was installed over the earlier APK without clearing test data. After a cold start, the sample Eldrin Spellbook retained exactly one Wish entry with its original reference text under Other Spells. This completes the previously unconfirmed restart/update persistence check for this sample. Screenshot: parent workspace `outputs/recovery-emulator-saved-spell-after-update.png`. No crash-buffer entries were reported; the emulator was shut down.
