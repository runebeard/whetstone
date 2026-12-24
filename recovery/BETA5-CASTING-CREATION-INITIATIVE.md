# Beta 5 free casts, creation choices and class recovery

## Free casting

The preserved Beta 5 APK identifies the origin and lineage free casts, Divine
Smite, Natural Recovery, Spell Mastery, Mystic Arcanum, Divine Intervention
and invocation casting as distinct sources. The rebuilt spellbook keeps
separate counters for limited sources and leaves at-will sources independent
of spell slots. Natural Recovery shares one use across the eligible Circle
spells. Scroll casting uses the ordinary spell's target choices, and
Signature Spell has its own Short Rest recovery rule. Checks also cover
Dragon Companion, Gift of the Depths and the
Forest Gnome's proficiency-based Speak with Animals allowance.

An ordinary leveled spell can carry a manual one-use Long Rest counter. The
spent value survives portable transfer and Short Rest. Removing the spell or
changing it to a cantrip clears the associated counter and saved balance from
the live build and Vault editor. Divine Intervention retains its own casting
resource for eligible cantrips.

## Creation and transfer

Quick Create validates the required identity and class choices before it saves
a character. A detailed edit of a newly created character retains the selected
origin, adjusted scores, proficiencies and starting inventory through Vault
reload and portable export. Changing the class of an unsaved Quick Create
draft clears that class's generated spells and pins, including Lore Bard
Magical Discoveries. Manual creation remains available.

## Initiative and recovery

The APK's printable strings identify the first-initiative class feature
handler, Superior Inspiration, Perfect Focus, Uncanny Metabolism, Persistent
Rage and Archdruid. The recovery checks exercise the per-encounter trigger and
Short/Long Rest limits for the applicable sources. Replacing a recorded
initiative no longer reopens Persistent Rage recovery after it was declined.
Uncanny Metabolism skips the offer when both HP and Focus are full, matching
the original APK's full-pools message. It remains available when either pool
can benefit.

This pass used the captured APK strings and existing rule references for
comparison. The current workflows were verified with Flutter tests. Physical
device and original screen-by-screen comparison are tracked separately.
