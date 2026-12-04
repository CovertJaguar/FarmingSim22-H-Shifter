# F22 H-Shifter

Make a real H-pattern shifter work in Farming Simulator 22.

FS22 was built around gears you *tap*: gear up, gear down, or a number key held for a
moment. A proper H-pattern shifter does not work that way. Its lever clicks into a gate and
stays there, so the "gear 1" button is held down for as long as you are in first. The game
has no idea what a lever that sits *in* a gear means, and that is where the trouble starts:
you back out of a shed, push the lever into first, and the tractor keeps reversing, because
FS22 selected "reverse gear 1". On machines whose reverse is a range rather than a gear, the
reverse range does not work at all.

This mod teaches the game about a lever that locks into a gate. Lever in a gate = that gear,
lever out = neutral, and the lever position is what drives the vehicle — the way it works on
a real tractor.

## What it does

**The lever position is the gear.** Move the lever into a gate and that gear engages; move
it to neutral and the gearbox is in neutral. No tapping, no gear-up/gear-down buttons, no
"why did it pick that gear" surprises.

**Shifts never come out backwards.** Going from reverse straight into first gives you first.
Without the mod the game applies the gear number to the reverse gear table, so "1st" becomes
reverse gear 1 and the machine keeps going the wrong way. The mod sets the driving direction
before the gear is applied.

**Reverse is handled per vehicle.** R works the way the machine does:

| vehicle | R gate | gear gates |
| --- | --- | --- |
| CVT / hydrostat | reverse | forward drive |
| car, truck or tractor with a separate reverse gear | engages reverse | always forward gears, also while reversing |
| tractor with ranges (e.g. Valmet 880-980) | enters the reverse range | select a gear inside the current range |

So on a pickup, R reverses and moving the lever into 1st drives you forwards. On a range
tractor, R is the reverse range and the gates pick reverse gear 1–4 inside it.

**Works with loaders and implements selected.** Gears keep working while you have a front
loader or another attached tool selected. An implement with its own engine (a self-powered
chipper, for example) can no longer steal the gear buttons, which is what used to make the
shifter go dead as soon as you switched to a tool.

**Nothing shifts by itself.** Entering a vehicle or switching tools never selects a gear,
changes direction or changes range. The transmission only moves when you move the lever.

**Covers the gearboxes FS22 actually has.** CVTs with drive/neutral/reverse, ordinary
gearboxes with forward gears plus a reverse gear, range tractors, and tractors whose reverse
is a range. See [Which vehicles](#which-vehicles) for the details.

## Which vehicles

FS22 has three gearbox families and the mod treats each one the way the real machine works:

| gearbox | example | how the mod shifts it |
| --- | --- | --- |
| CVT / hydrostat | most modern tractors, telehandlers | a gear gate selects forward drive, R selects reverse |
| forward gears + reverse gear | pickups, trucks, older tractors | R engages the reverse gear, gear gates are forward gears |
| ranges, one of which may be reverse | Valmet 880-980, older manuals | R enters the reverse range, gates select inside the active range |

A tractor can also have ranges *and* a separate reverse gear; that behaves like the second
row, because the reverse is a gear, not a range.

## Why the base game cannot do this

FS22's manual gearbox is a set of momentary inputs: `SHIFT_GEAR_SELECT_1..8`,
`SHIFT_GEAR_UP/DOWN`, plus a separate `CHANGE_DRIVING_DIRECTION` action. Gear selection is
applied to the gear table of the **current direction**, and the direction change is a
separate action that is evaluated afterwards.

That model works for keys and sequential shifters, where pressing a gear means "shift now".
It does not work for a locked H-gate, where the button is simply *held*:

- Pressing a gear while the vehicle is in reverse selects a gear from the reverse table, so
  "1st" becomes reverse gear 1 — and no direction change follows, because nothing was
  released or pressed again.
- Gear actions only exist on vehicles with a manual gearbox at all, so a CVT has no usable
  gear gates.
- FS22 removes the vanilla direction-change binding from wheel devices when it loads, so the
  shifter has no R at all.
- When a selectable object (a front loader, a chipper) is selected, the game registers that
  object's actions with priority over the tractor and the tractor's gear inputs stop firing.

## How it works

The mod adds its own actions (`F22HS_GEAR_1..7`, `F22HS_REVERSE`) and binds them per vehicle,
so they exist on every drivable machine regardless of gearbox.

Gear selection hooks `VehicleMotor:selectGear` and sets the driving direction before the
gear is applied. Only manual selection goes through that function, so the automatic gearbox
and AI driving are untouched. If the gearbox is busy and refuses the direction change, the
mod falls back to setting the direction and gear table directly.

Any gearbox that is currently in a reverse *range* — a negative gear group, or a direction
that only flips the gear ratios — is left alone instead: there the gates are meant to select
gears inside that range, and forcing forward would reject them and drop the box to neutral.

Releasing a gate puts the gearbox in neutral. On a CVT there is no neutral gear, so the mod
parks the driving direction at 0 and re-engages it when a gate is pressed.

## Requirements

- Farming Simulator 22, patch 1.14 (modDesc descVersion 63)
- Single player

## Install

Copy the `F22_HShifter` folder into your FS22 `mods` directory (or zip it) and enable it in
the savegame's mod list. The folder name must not contain a hyphen (FS22 rejects it), which
is why it differs from the display name.

## Binding

The mod adds its own actions because the vanilla gear actions only exist on manual-gearbox
vehicles:

| gate | action |
| --- | --- |
| 1st–7th | `F22HS_GEAR_1` … `F22HS_GEAR_7` |
| R | `F22HS_REVERSE` |

`F22HS_REVERSE` also replaces the vanilla direction change, which FS22 drops from wheel
devices on load.

## Notes

- The mod is intentionally minimal: it only touches gear selection, direction and the gear
  gates. It does not change engine, clutch or physics behaviour.
- Sequential shifters work out of the box in FS22 and do not need this mod.
- Gates released in any order are handled: a release only selects neutral when no gear gate
  is still held.

## License

MIT
