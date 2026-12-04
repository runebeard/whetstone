# Large Form walking reference — 4 December 2026

The existing managed Goliath Large Form control, duration/use tracking and
Profile description already applied its 10-foot origin Speed bonus. The new
walking reference omitted that bonus, so Profile could show 45 while the
walking summary/allowance still used 35. A regression first reproduced the
missing 45-foot walking display after actual activation, then passed with the
connection restored.

OriginTimedTrait now declares an optional walkingSpeedBonus, default zero;
Large Form supplies 10. The untransformed owner's walking reference adds only
available, active managed origin effects before applying Exhaustion and clamping.
Non-Goliaths, characters below level 5 and unmanaged origins receive no bonus.
Ending/expiry removes the bonus without refunding actions or a spent use.

An explicit current-turn correction already includes modifiers, so it is not
boosted twice. Next Turn returns to the then-current computed reference.
The origin's stored base remains 35. A separate known Beast keeps its own
card/reference and manual current-turn control; no unverified cross-form
species benefit is automatically granted by this change.

Ten new and seventeen related checks pass: real activation and free
cancellation in both modes, Profile agreement, Dash costs, Exhaustion/order,
portable reload, ending/expiry, ownership/level guards, independent form
reference, confirmed corrections and narrow large text. No save schema changed.
Native sampling and full milestone verification are tracked separately.

This connects already recovered trait metadata to the walking display; it is
not a new original-APK Large Form comparison. Other Speed modifiers, alternate
movement and full Beta 5 parity remain open.


Milestone follow-up: all 1,958 tests, clean analysis and Android checks passed. Exact installed managed-owner activation/cancel, combined Exhaustion/Dash, correction/restart/reset, ending and cooldown checks passed. Synthetic character removed; source/tag and installed results backed up. See `LARGE-FORM-WALKING-ANDROID-SMOKE.md`.
