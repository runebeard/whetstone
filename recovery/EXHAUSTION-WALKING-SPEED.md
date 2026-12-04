# Exhaustion and walking Speed — 4 December 2026

## Original APK evidence

Observed only synthetic Recovery-Ranger-Five in original com.runebeard.whetstone
on owned WhetstoneRecoveryTest/emulator-5556. Initial Explore Speed was 30 ft.
Profile displayed Type Humanoid / Size Medium / Speed 30 ft and no Exhaustion.
Long-pressing the summary Speed opened no editor in this sampled path; other
creation/editing routes were not certified.

Increasing Exhaustion to 1 displayed its existing -2 D20 / -5 ft Speed reminder.
Profile still showed base Speed 30, while Explore showed effective Speed 25.
Reduced Exhaustion back to zero and verified Explore Speed 30, HP 44/44, AC 16,
no active conditions and normal font. The source emulator was then closed.
No original store, vault backup or export was read. Raw source XML stays local.

## Recovery change

The existing CharacterState exhaustionSpeedReduction was stored but not used by
the new walking allowance. The reference now subtracts that penalty from the
selected-origin walking base (otherwise suggested 30), or from the active known
Beast's separate form-card/reference walking base, clamping at zero. Six
Exhaustion levels yield a zero reference and retain the existing inability to
act. The direct Dash button now visibly disables when the character cannot act;
its callback already rejected the action.

Explore and Combat summaries now show a read-only Walking Speed line. Combat
Dash multiplies the adjusted Speed. Profile origin/base descriptions remain
unchanged, matching the observed distinction between base and effective Speed.

An explicitly confirmed current-turn Speed already includes modifiers, so it
is not penalized a second time. Next Turn clears that correction and uses the
then-current adjusted reference. An Exhaustion change while the editor is open
invalidates its stale result. No new save schema or permanent owner stat was
introduced. Beast integration is reconstructed using the existing shared owner
Exhaustion; the original sampled case was an untransformed Ranger.

Fifteen new and nineteen existing walking checks pass, covering both modes,
levels 1/2/5/6, 35-foot origin and zero-speed form bounds, separate form/companion
data, Dash costs, literal corrections without double penalties, portable reload,
turn reset, stale editors and narrow large text. Full milestone and installed
verification are tracked separately. Other Speed modifiers, alternate movement
modes and complete Beta 5 parity remain open.


Milestone follow-up: all 1,948 tests, clean analysis and Android checks passed. Exact installed adjusted Speed/Dash, corrected Speed without double penalties, cold restart, Next Turn, live Exhaustion reduction and large text passed. Temporary character removed; source/tag and native results backed up. See `EXHAUSTION-WALKING-ANDROID-SMOKE.md`.
