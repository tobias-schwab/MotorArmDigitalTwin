# Repeat tests, December 31, 2026

These look for a catch during lifting. They are not used in the fit.

| Folder | Weight | Hub |
|---|---|---|
| `hub_tightened` | 21.6 g | Original screw, tightened |
| `hub_tightened_speeds` | 21.6 g | Original screw, tightened |
| `hub_tightened_32g` | 32.5 g | Original screw, tightened |
| `hub_tightened_27g` | 26.9 g | Original screw, tightened |
| `multi_lift_27g` | 26.9 g | Original screw, 4 lifts in a row |
| `new_hub_screw_27g` | 26.9 g | New screw, 4 lifts in a row |
| `after_adjustment_27g` | 26.9 g | Longer screw, 4 lifts in a row |
| `longer_hub_screw_38g` | 38.0 g | Longer screw, 4 lifts in a row |

In `../manifest.csv`, three labels mark sweeps that were replaced and are left
out of the fit:

- `tilted`: a wire was under the base
- `loose_hub`: the hub still slipped under load
- `old_screw`: recorded before the longer hub screw went in

Sweeps 24 to 33 all use the new hub screws, with one lift before the recorded one.
