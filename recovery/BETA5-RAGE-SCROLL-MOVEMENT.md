# Beta 5 milestone closure

## Original app comparison

Used the existing isolated WhetstoneRecoveryTest Android emulator and installed
original Beta 5 package. Created the synthetic level-11 Berserker
RecoveryBarbarianParity through original Quick Create. Only synthetic test data
was changed. Local raw UI captures use the `three-parity-` prefix in the work
directory.

- Original review and character showed 115 HP, AC 14, Strength 20, Constitution
  16, Orc/Soldier, and Fast Movement Speed 40 ft.
- Begin Combat rolled initiative with Feral Instinct Advantage. Entering Rage
  spent one use and the Bonus Action, gave +3 Strength damage, physical
  Resistance, Strength check/save Advantage and Berserker Charmed/Frightened
  immunity. Extend Rage was unavailable after that Bonus Action was spent.
- A Dash increased 40 ft. to 80 ft. and spent the Action. End Turn reset the
  movement total to 40 ft. and restored the three action types. A subsequent
  Spear attack left one Extra Attack and maintained Rage into turn 3; the
  following turn without another extension ended Rage.
- Untyped damage to 0 HP used the original Orc's Relentless Endurance first;
  the next hit at 1 HP displayed the optional Relentless Rage prompt. Its DC
  10 Constitution save rolled 8 + 7 and restored 22 HP. The rebuild offers the
  optional Rage save before Endurance, allowing the player to decline it.
- The original inventory picker listed three scroll references, including the
  untiered Spell Scroll. Adding that scroll to the noncasting Barbarian and
  tapping it produced the original unintelligible/no-spell-list message and
  preserved its quantity of one. Its captured SRD description specifies the
  class list, normal casting time, higher-tier check, scroll DC/attack table,
  interruption and transcription rules.

## Recovered workflow

The Rage state maintains its elapsed cap and saved timers, including legacy
records, ends when its rules require, and suppresses Mindless Rage conditions
and concentration correctly. Relentless Rage offers its choice before rolling
a Constitution save and supports the existing applicable save modifiers and
Indomitable. Own-turn reactions can extend Rage on a confirmed enemy attack.
Persistent recovery and other built-in Barbarian progression are covered in
earlier completed recovery checks.

The generic catalog scroll now uses the eligible spell picker. Named and
tiered scrolls share the same eligibility checks; qualifying class grants and
individual multiclass casting tiers are recognized. Checks use current ability
modifiers. Casting and transcription continue to use the existing scroll
tracking and fixed scroll DC/attack values without spending ordinary slots.
Unknown authored spells retain table confirmation.

The turn tracker retains the original walking Speed, Dash and turn-reset
behavior and extends it to the supported movement modes, terrain costs,
equipment, timed spells and actor-specific movement references. Ice/snow
terrain can be waived with the appropriate boots, cloak flight requires
confirmed lighting/grip, and Freedom of Movement/Ring of Free Action and Cloak
of Arachnida distinguish protected condition sources. External positioning,
surfaces, creature targets, and table rulings remain player-confirmed.

Verification: clean analysis; 181 Barbarian/rest/widget checks, 182 final
reaction/movement checks, 17 focused scroll checks, 124 movement/terrain checks,
and a final combined targeted run. The milestone publisher performs the full
suite, Android build and signature checks.

Remaining broad app features and Android physical-device testing are tracked
in the other open items in PLANS.md.
