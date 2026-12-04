# Changelog

## 1.1.0.0 — 2026-12-04

First release.

- H-pattern shifter support: a gate press selects that gear, a gate release returns the
  gearbox to neutral, and the lever position — not repeated presses — decides forward,
  reverse and gear.
- Forward gates set the driving direction forward before selecting, so 1st is not applied to
  the reverse gear table.
- Reverse is handled per gearbox: CVT/hydrostat, forward gears with a separate reverse gear,
  and range gearboxes including a reverse range (e.g. the Valmet 880-980 "R" range).
- Gate actions stay registered on the vehicle you are sitting in, so shifting keeps working
  while a front loader or implement is selected; attached implements can no longer take the
  gear buttons over.
- Entering a vehicle or switching tools never selects a gear, changes direction or changes
  range.
- Custom `F22HS_GEAR_1..7` and `F22HS_REVERSE` actions, because the vanilla gear actions do
  not exist on every vehicle and FS22 drops the vanilla direction change for wheel devices.
