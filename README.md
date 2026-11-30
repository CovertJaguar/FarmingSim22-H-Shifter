# F22 H-Shifter

A small Farming Simulator 22 script mod for H-pattern shifters (Thrustmaster TH8A/TH8S,
Logitech, etc.). It fixes the case where engaging a **forward gear while the gearbox is in
reverse** selects *reverse* gear N, leaving the vehicle driving backwards.

## What it does

FS22 applies `SHIFT_GEAR_SELECT_n` to the gear table of the **current direction**. If the
vehicle is in reverse, selecting "1st" picks reverse gear 1, and a direction change sent by
the same button arrives too late (or is rejected while the gear is changing).

The mod hooks `VehicleMotor.selectGear` and, before any forward gear is engaged, sets the
driving direction forward. Only manual gear selection goes through that function, so the
automatic gearbox and courseplay-style AI shifting are unaffected.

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

Releasing the R gate does the same through this mod (press = reverse, release = neutral).

`F22HS_REVERSE` exists because FS22 removes the vanilla `CHANGE_DRIVING_DIRECTION`
binding from wheel devices on load; the mod registers its own action instead and calls
`changeDirection(-1)` when it is pressed.

## Notes

- The mod is intentionally minimal: it only touches gear-selection direction.
- It is not needed for sequential shifters (`SHIFT_GEAR_UP` / `SHIFT_GEAR_DOWN`).

## License

MIT
