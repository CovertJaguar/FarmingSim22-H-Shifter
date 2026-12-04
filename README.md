# F22 H-Shifter

H-pattern shifter support for Farming Simulator 22.

FS22 has no reverse gear to put a lever into. It has a reverse *button*: an action that
flips the transmission between forward and reverse every time it fires, after which the game
engages whichever reverse gear the vehicle defines. Gear selection is a separate set of
actions, and a gear button means "the nth gear of the table the box is currently using" —
press it while the box is in reverse and you get reverse gear n.

That model works for keys and sequential shifters, where every gear and every direction is a
discrete press. It does not survive a shifter whose lever locks into a gate, because a locked
lever can only express a steady position:

- The reverse button is edge-triggered, so a lever resting in R fires it once. Producing a
  second toggle — the one that puts the box back into forward — requires the lever to leave
  R and enter it again. That is the "R, neutral, R" cycle a locked shifter has to perform
  before it will drive forwards again.
- A gear gate pressed while the box is in reverse selects from the reverse gear table, so
  "1st" becomes reverse gear 1 and no direction change follows, because no new press was
  generated.
- FS22 only registers gear-select actions on vehicles that have a manual gearbox, so on a
  CVT or hydrostat the gates do nothing at all.
- FS22 strips the direction-change binding from wheel devices when it rewrites the bindings,
  so the shifter does not even get a reverse button.
- With an implement selected, the game hands the selected object's actions priority over the
  tractor, and the tractor's gear inputs stop firing.

This mod replaces the edge-triggered toggle with position-based selection: each gate selects
what it says, each release returns the box to neutral, and the lever's position — not the
number of times it has been pressed — is what decides forward, reverse and gear. It covers
every gearbox in the base game, including tractors whose reverse is a range instead of a
gear, and keeps working while a loader or tool is the selected object.

## What it does

**A gate press is an explicit selection.** Pressing a forward gate sets the direction forward
and then selects that gear, so 1st is always 1st. Pressing R selects reverse directly rather
than toggling, and on a gearbox with a dedicated reverse gear it re-engages that gear if the
vehicle was left pointing backwards in neutral.

**A gate release returns to neutral.** The lever's middle position is neutral, the same as
the real thing. Nothing has to be pressed twice to undo a previous state.

**Reverse ranges are respected.** On a tractor whose reverse is a negative gear range (the
"R" group on a Valmet 880-980) the gates select gears 1–7 inside that range instead of
forcing the tractor forward, which is what the base game does and why reverse ranges used to
be unusable.

**Every gearbox family is handled**, each the way the real machine works:

| gearbox | R gate | gear gates |
| --- | --- | --- |
| CVT / hydrostat | reverse | forward drive |
| forward gears + separate reverse gear (`directionChange useGear`) | engages the reverse gear | always forward gears, also while reversing |
| ranges, with a reverse range (negative group ratio) | enters the reverse range | select a gear inside the active range |

**It keeps working with a tool selected.** The gates are registered on the vehicle you are
sitting in, so selecting a front loader or a chipper no longer disables them, and an
implement with its own engine cannot take the gate buttons over.

**Nothing shifts by itself.** Entering a vehicle or switching tools does not select a gear,
change direction or change range. The transmission only moves when the lever moves.

## Why the base game cannot do this

FS22 models a manual gearbox as momentary actions: `SHIFT_GEAR_SELECT_1..8` for the gates,
`SHIFT_GEAR_UP/DOWN` for sequential shifting, `DIRECTION_CHANGE` for forward/reverse. They are
wired to press and release edges, and `VehicleMotor:selectGear` applies the number to
`currentGears` — the table belonging to the direction the box is in. `changeDirection()`
without an argument inverts `currentDirection` and, on a `useGear` transmission, targets the
configured reverse gear index.

None of that describes a lever. A locked gate produces one press when it is entered and one
release when it is left, so the reverse button can fire at most once per visit to R, gear
buttons address the wrong table while the box is in reverse, and machines without a gear
table never register gear actions at all. The direction-change binding is also dropped for
wheel devices on load (`inputBinding.xml` keeps it for keyboard and gamepad; the wheel entry
is removed on the next rewrite), so the R position has nothing bound to it in the first
place.

## How it works

The mod defines its own actions (`F22HS_GEAR_1..7`, `F22HS_REVERSE`) and registers them per
vehicle, so they exist on every drivable machine regardless of gearbox. `F22HS_REVERSE`
replaces the direction button; the gear gates replace the vanilla gear selects.

Gear selection hooks `VehicleMotor:selectGear`, sets the driving direction first, and then
lets the original function apply the gear. Only manual selection goes through it, so the
automatic gearbox and AI driving are untouched. If the gearbox is mid-change and refuses the
direction change, the direction and gear table are set directly as a fallback.

Boxes that are currently in a reverse range — a negative gear group, or a direction that only
flips the gear ratios — are left alone, because there the gates are supposed to select inside
that range.

On a CVT there is no neutral gear, so releasing a gate parks the driving direction at 0 and a
new gate press re-engages it; on a geared vehicle the release selects neutral.

## Requirements

- Farming Simulator 22, patch 1.14 (modDesc descVersion 63)
- Single player

## Install

Copy the `F22_HShifter` folder into your FS22 `mods` directory (or zip it) and enable it in
the savegame's mod list. The folder name must not contain a hyphen (FS22 rejects it), which
is why it differs from the display name.

## Binding

| gate | action |
| --- | --- |
| 1st–7th | `F22HS_GEAR_1` … `F22HS_GEAR_7` |
| R | `F22HS_REVERSE` |

Bind these instead of `SHIFT_GEAR_SELECT_*` and `CHANGE_DRIVING_DIRECTION`; the vanilla
actions do not exist on every vehicle and are dropped for wheel devices.

## Notes

- The mod is intentionally minimal: it only touches gear selection, direction and the gear
  gates. Engine, clutch and physics behaviour are unchanged.
- Sequential shifters work out of the box in FS22 and do not need this mod.
- Released gates are tracked: neutral is only selected when no gear gate is still held.

## License

MIT
