# Original Druid 8 evidence and Tiger recovery

On 30 November 2026 the original Beta 5 APK completed Quick Create in the owned
Android 35 emulator for synthetic `Recovery-Druid-Eight`: level 8 Druid, Circle
of the Land, Dwarf/Acolyte, HP 59, AC 15, proficiency +3, STR 8, DEX 15, CON 13,
INT 13, WIS 20, CHA 10. The review showed Leather Armor, Shield, Sickle, a
Quarterstaff focus and 18 selected spells. The export records Primal Order
Warden and Nature/Perception class skills. These are observed original defaults,
not a declaration that every original calculation is independently verified.

The original Wild Shape control first required **eight known forms**. Scrolling
the level-8 selector to its bottom captured 63 unique visible entries with CR,
AC and movement. These observations are retained in
`beta5-reference/original-druid8-visible-forms.json`; SHA-256
`445aed7cf599af4811d00f64a633b21aa43438dcd44176e768a3a7af283ff60e`.
This is observed selector metadata, not 63 recovered attack/stat blocks. The
Tiger checkpoint had 12 suggested stat blocks; subsequent extensions raise
this to 45; see [the latest form and picker notes](UTILITY-BEAST-FORMS.md).
Nineteen of the captured original
entries still lack a corresponding block. The rebuild also has Crab,
which was not captured in this original selector. Known-form selection and its
count/replacement rules still need recovery.

After selecting eight forms, Tiger was activated and combat ended. The original
kept character HP 59 and granted 8 temporary HP; it displayed Tiger as a separate
Form card with HP 30/30, AC 13, speed 40 ft, Large Beast, Darkvision 60 ft and
Passive Perception 13. Character summary AC remained 15. The card offered
Nimble Escape (Disengage or Hide), Rend +5, 2d6 +3 Slashing, range 5 ft and
conditional knock-Prone guidance for Large or smaller targets.

The individual **Export Character** UI produced the exact retained document
`beta5-reference/original-quick-druid8-tiger.character.json`; SHA-256
`aff08e08229d189a63adc63410c38614b9f59dadc2b0cf08fe1477967ff6fb2c`.
It contains the eight known IDs, active Wild Shape ID and a complete exported
Tiger controlled-creature record including STR 17, DEX 16, CON 14 and the Rend
action. Only this synthetic character's export was copied. No whole character
store/save file was copied. The emulator was shut down after collection.

## Restored behavior

Tiger is now an available suggested form from Druid class level 8, including a
guard against bypassing the requirement by typing its name. Ineligible loaded
known forms are cleared and grant no attack/stat/trait automation. Existing
forms retain their minimum level and Fly Speed gates.

Tiger uses the existing recovery Wild Shape model: retain character HP and
higher temporary HP, spend one use/Bonus Action when applicable, apply physical
scores and form AC, and replace weapon controls with Rend. This preserves the
rebuild's current physical-stat automation; it does not reproduce the original
separate form-card HP/AC interface or convert that interface's saved state.
Rend uses the exported attack/damage values and ordinary critical dice.

Nimble Escape offers only Disengage and Hide as Bonus Actions, shares ordinary
action availability, costs no additional Wild Shape use, and uses Tiger
Dexterity for Hide. Cancelling spends nothing. A qualifying Rogue retains its
broader Cunning Action including Dash. The form/details dialog is scrollable
for narrow screens and larger text. Prone eligibility/effects, actual hiding
and movement remain table-managed. Tiger Perception/Stealth were subsequently
filled from SRD 5.2.1, preserving higher character bonuses. Other forms,
known-form management and full UI/device parity remain open.

Ten focused tests cover original-data equality, the original import guard,
class-level gates/typed-name bypass/loaded-state cleanup, HP/use/action costs,
physical scores, serialization, Rend/critical dice, Nimble Escape cancellation,
Disengage/Hide, Rogue compatibility and phone layout. Five existing Wild Shape
compatibility tests passed with clean analysis. Original Druid exports still
fail clearly pending complete conversion, preserving their original files.

The original built-in reference identifies SRD 5.2.1 by Wizards of the Coast
LLC, licensed under [CC BY 4.0](https://creativecommons.org/licenses/by/4.0/),
available from [the official SRD page](https://www.dndbeyond.com/srd). Recovery
changes are the mapping into the existing form model, level checks, integrated
Nimble Escape action handling and layout fixes.
