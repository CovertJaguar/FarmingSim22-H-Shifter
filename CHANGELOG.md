# Changelog

## 1.0.6.7

- Entering a vehicle or switching tools no longer selects a gear, changes direction or changes
  the range. Gears only move when a shifter gate is pressed.
- On a gearbox with a dedicated reverse gear, R re-engages the reverse gear when the vehicle
  was left pointing backwards in neutral.

## 1.0.6.6

- Transmissions are handled by type: CVT/hydrostat, forward gears with a separate reverse
  gear, and range gearboxes with a reverse range.
- On a gearbox with a separate reverse gear, R selects reverse and a gear gate returns to
  forward; R is no longer a toggle there.

## 1.0.6.5

- Gear actions are registered only on the vehicle the player is sitting in. Attached
  implements with their own engine can no longer take the gate buttons over, which used to
  stop the tractor shifting when a chipper or loader was selected.

## 1.0.6.4

- Kept the clutch action registered while a tool is selected.

## 1.0.6.3

- Gate actions stay registered while a front loader or other selectable object is selected.

## 1.0.6.2

- Reverse ranges: gates select inside a reverse range instead of forcing forward, and R
  toggles in and out of it.
- Held gates are tracked so a late release cannot cancel a gear that was just selected.

## 1.0.6.1 and earlier

- Forward gates set the driving direction forward before selecting a gear, so 1st is not
  applied to the reverse gear table.
- Custom `F22HS_GEAR_1..7` and `F22HS_REVERSE` actions, because the vanilla gear actions do
  not exist on every vehicle and the vanilla direction change is dropped for wheel devices.
