# F22 H-Shifter

H-pattern shifter support for Farming Simulator 22.

## Why a real H-shifter doesn't work in FS22

On an H-shifter the lever sits in a gate, and the gate tells the box what gear it is in.
FS22 doesn't model it that way. Its manual gearbox is built from button presses:

- **Reverse is a toggle, not a gear.** The reverse button flips the box between forward and
  reverse each time it fires. It does not select anything. Once flipped, the game engages
  whichever reverse gear the vehicle defines. A lever resting in R fires that toggle once, so
  getting back to forward means leaving R and re-entering it. That's the R, neutral, R dance.
- **Gear buttons count within the current direction.** A gear press selects the nth gear of
  whatever table the box is using right now. Press 1st while reversed and you get reverse
  gear 1, with no direction change to fix it.
- **Gear buttons only exist on manual gearboxes.** On a CVT or hydrostat the gear actions are
  never registered, so gate presses do nothing.
- **Wheel devices lose the reverse binding.** FS22 drops the direction-change action from
  wheel devices when it rewrites the bindings, so a wheel shifter has no R at all.
- **Selected implements take the inputs.** While a loader or implement is selected, the game
  gives its actions priority over the tractor, and the tractor's gear inputs stop firing.

This mod changes the model from presses to position. A gate selects its gear, the
direction is set first so the gear lands in the right table, a release goes to neutral, and
the gears stay wired to the vehicle you're sitting in. It covers the base game's three
gearbox types, including tractors whose reverse is a range.

## What it does

- **Gates select.** Pressing a forward gate sets the direction forward, then selects that
  gear. 1st is always forward 1st.
- **R selects reverse.** It doesn't toggle. On a gearbox with a reverse gear, R engages it
  and keeps it after you let go. On a CVT, R is reverse. On a range tractor, R enters the
  reverse range.
- **Releases go to neutral.** Letting go of a gate returns the gearbox to neutral. A new gate
  pressed before the old one is released is not cancelled by the late release.
- **Reverse ranges work.** On a tractor whose reverse is a negative gear group (the Valmet
  880-980 "R" range), gates 1–7 select gears inside that range instead of forcing forward.
- **Tools don't break it.** Gates stay registered while you're in the vehicle, even with a
  loader or chipper selected. An implement with its own engine can't take the gate buttons.
- **Nothing shifts on its own.** Entering a vehicle or switching tools never selects a gear,
  changes direction or changes range.

| gearbox | R | gates |
| --- | --- | --- |
| CVT / hydrostat | reverse | forward drive |
| forward gears + reverse gear | engages reverse gear | forward gears, also while reversing |
| ranges with a reverse range | enters reverse range | gears inside the active range |

## How it works

The mod adds its own actions, `F22HS_GEAR_1` to `F22HS_GEAR_7` and `F22HS_REVERSE`, and
registers them on every drivable vehicle, whatever its gearbox.

Gear selection wraps `VehicleMotor:selectGear`. It sets the driving direction, then calls the
original function. Automatic gearboxes and AI driving don't go through this path, so they're
unaffected. If the gearbox is mid-change and refuses the direction change, the mod sets the
direction and gear table directly.

A box that is already in a reverse range is left alone, because there the gates must select
inside that range.

On a CVT there is no neutral gear, so a release parks the direction at 0 and the next gate
press re-engages it.

## Requirements

- Farming Simulator 22, patch 1.14 (modDesc descVersion 63)
- Single player

## Install

Download `F22_HShifter_<version>.zip`, drop it into your FS22 `mods` folder and enable it in
the savegame's mod list. Keep it zipped: an unpacked copy next to the zip makes FS22 list the
mod twice.

## Binding

| gate | action |
| --- | --- |
| 1st–7th | `F22HS_GEAR_1` … `F22HS_GEAR_7` |
| R | `F22HS_REVERSE` |

Bind these rather than the vanilla `SHIFT_GEAR_SELECT_*` and `CHANGE_DRIVING_DIRECTION`.
Those don't exist on every vehicle and get dropped for wheel devices.

## Notes

- The mod only touches gear selection and direction. Engine, clutch and physics are unchanged.
- Sequential shifters (`SHIFT_GEAR_UP` / `SHIFT_GEAR_DOWN`) work in FS22 without this mod.

## Building

The repository root is the mod: `modDesc.xml`, `icon.dds` and `scripts/` are exactly the
files the game loads. The checkout lives in `workbench\mods\F22_HShifter`; to try it in game
build the zip and enable it from that path (the sorter manages `mods`).

```
powershell -ExecutionPolicy Bypass -File .\tests\run-tests.ps1
powershell -ExecutionPolicy Bypass -File .\build\package.ps1
```

`package.ps1` reads the version from `modDesc.xml`, runs the tests, and writes
`dist\F22_HShifter_<version>.zip` containing only `modDesc.xml`, `icon.dds` and `scripts/`.
It verifies the archive before finishing and prints the SHA-256. `-SkipTests` skips the test
run, `-OutputDir` writes the zip elsewhere.

The icon is generated from `build\icon-source.jpg`:

```
magick build\icon-source.jpg -resize 256x256 -background "#4b4b4b" -gravity center ^
  -extent 256x256 -define dds:compression=dxt5 -define dds:mipmaps=0 icon.dds
```

Tests need Node.js; the first run installs `fengari` into `tests\node_modules`.

## License

MIT
