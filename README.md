# F22 H-Shifter

A small Farming Simulator 22 script mod for H-pattern shifters (Thrustmaster TH8A/TH8S,
Logitech, etc.). It fixes the case where engaging a **forward gear while the gearbox is in
reverse** selects *reverse* gear N, leaving the vehicle driving backwards, and it supports
gearboxes whose reverse is a **gear range** rather than a single reverse gear.

## What it does

FS22 applies `SHIFT_GEAR_SELECT_n` to the gear table of the **current direction**. If the
vehicle is in reverse, selecting "1st" picks reverse gear 1, and a direction change sent by
the same button arrives too late (or is rejected while the gear is changing).

The mod hooks `VehicleMotor.selectGear` and, before a forward gear is engaged from neutral
or forward, sets the driving direction forward. Only manual gear selection goes through that
function, so the automatic gearbox and courseplay-style AI shifting are unaffected.

When the transmission is in a **reverse range** — `backwardGears`, or a gear group with a
negative ratio (the "R" group on tractors like the Valmet 880-980) — the hook is skipped and
the gates select gears 1–7 *inside that range*. Forcing forward there rejects the selection
and drops the box to neutral, which is why reverse ranges did not work before.

If a vehicle refuses the direction change because the gearbox is busy, the mod falls back to
setting the direction and gear table directly.

## Requirements

- Farming Simulator 22, patch 1.14 (modDesc descVersion 63)
- Single player

## Install

Copy the `F22_HShifter` folder into your FS22 `mods` directory (or zip it) and enable it in
the savegame's mod list. The folder name must not contain a hyphen (FS22 rejects it), which
is why it differs from the display name.

## Binding

The mod adds no input actions of its own. Bind your shifter gates to the base-game actions:

| gate | action |
| --- | --- |
| 1st–7th | `F22HS_GEAR_1` … `F22HS_GEAR_7` (added by this mod) |
| R | `F22HS_REVERSE` (added by this mod) |

The mod provides its own gear actions because FS22 only registers the vanilla
`SHIFT_GEAR_SELECT_*` actions on vehicles that have a manual gearbox. On hydrostat/CVT
machines those actions do not exist, so the forward gates would do nothing; the mod's
actions force the direction forward and select the gear when the vehicle has one.

Neutral is handled by FS22 itself on geared vehicles: releasing a gear select puts the
gearbox in neutral. Machine without a gearbox (hydrostat/CVT) have no neutral gear, so
this mod parks their driving direction at `0` on release. Pressing a forward gate then
re-engages direction `1` before doing anything else — without that step the vehicle would
stay at direction `0` and no gear press could move it.

The R gate **toggles direction**: pressed while going forward (or from neutral) it selects
reverse; pressed again while reversing it returns to forward. Releasing it puts the gearbox
in neutral. The second press is the way out of a reverse range, because in reverse the gear
gates select reverse gears instead of returning forward.

When you take control of a **stopped** vehicle it is reset to forward if it was left parked
in reverse. Otherwise the R gate's first press would toggle forward, and reverse would seem
to require selecting a forward gear first.

Gates still held are tracked. A release only selects neutral when **no** gear gate is held,
so a quick 1→2 shift is not cancelled when the outgoing gate's release arrives after the
incoming gate's press.

The gate actions are also registered while the tractor is the **controlled vehicle**, even
if a front loader or another selectable object is selected (where the game stops treating
the tractor as "active for input ignoring selection"). That keeps the H-shifter working
while you are operating the loader arm.

In **manual-with-clutch** mode the mod re-registers the clutch axis in that same state.
The base game skips it when a tool is selected, which left the clutch at 0 and made every
gear change fail (`getIsGearChangeAllowed` requires the clutch value above 0.5). The clutch
is **not** automated: you still have to press it to shift.

`F22HS_REVERSE` exists because FS22 removes the vanilla `CHANGE_DRIVING_DIRECTION`
binding from wheel devices on load; the mod registers its own action instead.

## Notes

- The mod is intentionally minimal: it only touches gear-selection direction.
- It is not needed for sequential shifters (`SHIFT_GEAR_UP` / `SHIFT_GEAR_DOWN`).

## License

MIT
