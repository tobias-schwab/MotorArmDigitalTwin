# Building the rig

**Not yet printed or tested.** The motor and circuit board dimensions are typical values, not measurements, so check them against your own parts first.

| File | What it is |
|---|---|
| `MotorArm.f3d` | Fusion model with adjustable dimensions |
| `MotorArm.step` | The same assembly for any other CAD program |
| `stl/` | Parts to print |

![Assembly](../docs/figures/cad_assembly.png)

## The rig

![Back view](../docs/figures/cad_assembly_back.png)

Flat parts slot together and are glued. The base is 183 x 90 mm.

**Hardware**

| Item | Qty | Use |
|---|---|---|
| M3 x 6 button head screw | 2 | Motor to mast. Check the real thread depth first |
| M3 x 10 screw | 1 | Through the hub onto the shaft's flat. It cuts its own thread in the plastic |
| M5 x 50 bolt and nut | 1 | Holds the washers on the pickup weight |
| M5 washers, 25 mm outside diameter | 6 | Up to 3 on each side. #10 x 1 in fender washers also fit |
| M5 x 20 hex bolt and nut | 1 | Holds the baseline weight on the arm at 100 mm |
| M5 washers, 25 mm outside diameter | 3 | Baseline weight. Up to 6 for the friction tests |

**Pickup weight:** slide the bolt through the printed spool with the same number of washers on each side. By calculation, 1, 2 or 3 washers a side gives about 24, 35 or 46 g. Weigh each one and use the real value.

**Baseline weight:** it stays on the arm. Put the bolt in from the back, so its hex head sits in the pocket, then add the washers and nut at the front. The other way round, the bolt tip hits the mast near the start position. By calculation the bolt, nut and 3 washers are 22.6 g. Weigh them and set `cfg.weight.bolted` in `motorarm_config.m`. Stay under 40 g.

**Stands:** push one into the socket at the front right. Don't glue them. Each hands the weight over at 130 mm from the shaft.

| Stand | Gravity's pull compared with horizontal | What it tests |
|---|---|---|
| 45 deg | 71% | Weaker signal, longest time carrying the weight |
| 75 deg | 97% | Strong signal, still increasing |
| 105 deg | 97% | Strong signal, now decreasing, shortest time to react |

**Electronics:** shallow recesses hold each board. The 400-point breadboard sits at the right with the Arduino Nano plugged into it, USB facing right. The BTS7960 is in the middle and the current sensor is on the left, behind the mast. Readings go to the computer over USB. Keep wires on the breadboard under 35 mm tall so the weight clears them.

**Wiring notes (Arduino Nano V3)**
- Power the Nano over USB. Its 5V pin powers the INA240, the encoder and the logic side of the BTS7960. The 12 V adapter only goes to the BTS7960 motor supply. Join all the grounds.
- PWM to the BTS7960: D9 and D10 (Timer1, 20 kHz). Encoder: D2 and D3 (interrupt pins). Current sensor: A0.
- Between the INA240 output and A0, put a 1 kohm resistor, then a 0.1 uF capacitor from A0 to ground. Do not connect the capacitor straight to the sensor output, because the INA240 can only drive about 1 nF directly.
- The INA240 output should sit at about 2.5 V with no current. With 50 V/V and 0.1 ohm the range is about -0.46 to +0.46 A, enough for the full weights.
- First check: with the arm off, measure the motor's current at 2 to 3 V. The model assumes about 0.05 to 0.08 A.

**Assembly order**
1. Screw the motor to the mast.
2. Dry-fit the mast, brace and base, then glue them with the mast square to the base.
3. Bolt the baseline weight to the arm, then push the arm onto the shaft and tighten its screw against the flat.
4. Glue in the boards. Leave the stands loose.

## Printing

The files in `stl/` are already in print orientation and are designed to print without supports.

| File | Size (mm) | Solid weight | Suggested settings |
|---|---|---|---|
| `arm.stl` | 152 x 22 x 8 | 15 g | 4 walls, 100% infill, so its mass matches the model |
| `mast.stl` | 48 x 201 x 13.5 | 35 g | 4 walls, 40% infill |
| `brace.stl` | 62 x 135 x 5 | 18 g | 3 walls, 30% infill |
| `base.stl` | 183 x 90 x 13 | 84 g | 3 walls, 20% infill |
| `stand_45_deg.stl` | 63 x 21 x 66 | 14 g | 3 walls, brim |
| `stand_75_deg.stl` | 125 x 21 x 30 | 25 g | 3 walls |
| `stand_105_deg.stl` | 193 x 21 x 29 | 36 g | 3 walls |
| `weight_spool.stl` | 12 x 12 x 27 | 1 g | 100% infill, brim |

**Before printing:** measure the motor and every board, then update the parameters marked MEASURE in Fusion (Modify > Change Parameters). The STLs do not update on their own, so export the changed parts again.

If you change the stand angles or the 100 and 130 mm radii, change them in `matlab/motorarm_config.m` too.
