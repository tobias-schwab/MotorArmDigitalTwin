# What went wrong

[← Back to the README](../README.md)

Four problems forced me to change the hardware, the model or the controller. The last section covers what the model still gets wrong.

## The driver that ignored short pulses

The first time I ran the motor at 20 kHz PWM, 1 V did nothing. The motor stayed still and the current sensor read almost zero.

Friction could hold it still, but a stalled motor should draw about 100 mA at 1 V. So either the voltage wasn't reaching the motor, or I had friction and a bad current reading at once.

I took the arm off and sent the same small voltages at 20, 10 and 4 kHz. Friction or a bad connection would stop the motor at the same voltage every time. The starting voltage dropped with the frequency instead:

| PWM frequency | Motor starts between | Pulse length there |
|---|---|---|
| 20 kHz | 1.0 and 1.2 V | 4.1 and 5.0 µs |
| 10 kHz | 0.5 and 0.6 V | 4.1 and 5.0 µs |
| 4 kHz | 0.15 and 0.25 V | 3.1 and 5.2 µs |

![Motor speed against voltage, and current against pulse length, at three PWM frequencies](figures/real/driver_test.png)

The voltages disagree and the pulse lengths don't, so the driver was dropping every pulse shorter than about 4 to 5 µs. At 20 kHz, 1 V is a 4 µs pulse.

**The fix** was one line: run the PWM at 4 kHz. The dead zone went from about 1.1 V to 0.2 V.

## The loose hub

With a weight bolted on, the arm would slow partway up, and then the current would jump. In one sweep with 32.5 g it fell to 82% of its target speed while the current rose by 44 mA. I suspected friction, and worked through the causes one at a time:

| Suspect | What I saw | Verdict |
|---|---|---|
| Loose wire or weak supply | Speed fell while current rose. An electrical fault would lower both | Ruled out |
| Something rubbing at one spot | The angle moved with the weight, and the bare arm never did it | Ruled out |
| A rough patch in the gears | At 30°/s the current through that angle rose by 5.5 mA, and gravity alone predicts 6.3 | Ruled out |
| Loose hub | It was loose by hand. Tightening it made the jolt smaller, but it stayed | Not the whole story |

The weight turned out to be the clue. With the hub tight, the jolt came at 51° with 21.6 g, 49° with 26.9 g, 41° with 32.5 g and 38° with 38.0 g. Gravity's torque on the arm at those points is similar each time, roughly 22 to 28 mN·m. Something was giving way at a certain torque.

Every test starts by pressing the arm against its lower stop. If the arm still had a little play on the shaft, the press would push it to one side, and gravity would snap it back partway through the next lift. Then it would stay there until the next press.

That predicts something I could check: lift four times in a row without pressing in between, and only the first lift should jolt.

![Jolt angle against weight, and motor current over four lifts before and after the repair](figures/real/hub.png)

Only the first one did. Its current leapt from 56 to 90 mA near 50°, and the next three lifts went straight through. Bad gears or friction would have shown up in all four.

**The fix** was a longer set screw. The slowest point of each of the four lifts, as a share of target speed:

| | Lift 1 | Lift 2 | Lift 3 | Lift 4 |
|---|---|---|---|---|
| Original screw, 26.9 g at 90°/s | 86% | 97% | 97% | 97% |
| Longer screw, 26.9 g at 90°/s | 95% | 95% | 97% | 95% |
| Longer screw, 38.0 g at 90°/s | 95% | 95% | 95% | 95% |

Readings in the mid-90s are as good as the encoder can show, since one count is worth about 2% of the speed here.

I threw out every sweep recorded with the old screw and measured them all again. They are still in `data/real`, marked in `manifest.csv`, but the fit doesn't use them.

## The voltage offset with the wrong sign

The first real pickup went well on the way up. On the way down, the controller lost track of the arm. When the arm reached the lower stop at 10°, the controller believed it was still near 20° and kept driving.

Then the correction made it worse. Pushing against the stop raised the current, which raised the voltage, which raised the current. It was at 4.8 V, with the current sensor at its limit, when the safety limit cut the power.

The motor driver adds about 0.09 V of its own, and I had assumed that it follows the direction of the current. It follows the voltage. Those only differ when gravity is turning the motor, which happens when the arm lowers a weight. In the stall, free-spin and ramp tests the two always agree, so nothing had shown the mistake.

**The fix** had three parts:

- The offset now follows the sign of the voltage, and the sweeps are used to fit it, because lowering a weight is where the two separate.
- The resistance comes from the same sweeps. It is 9.80 Ω turning, against 9.27 Ω from the stall test.
- While lowering, the correction can't push down with more than 0.3 V. A weight only ever pulls the arm down, so it never needs more.

The angle estimate had been up to 13° off. It is now off by about 4° with 43.6 g and 6° with 60.3 g at the bottom of the swing, and it resets on the stop every time.

## The motor that heated up faster than I guessed

Before the heating test, I needed a thermal model and had no data, so I guessed 15 °C/W and 40 J/°C. That gives a time constant of 10 minutes and a winding about 8 °C warmer after 15 minutes at 2.5 V.

![Winding temperature while pressing on the stop, guessed and measured](figures/real/heating.png)

The winding got about 12 °C warmer, with a time constant of 3.6 minutes. The thermal resistance wasn't far off, at 18.7 °C/W. The heat capacity was, at 11.4 J/°C. I had probably guessed for the whole motor, and the resistance changes as soon as the copper warms up.

**The fix** was to stop guessing. I had saved the predicted slowdown as a curve against temperature, so the prediction still held once I knew the temperature. The controller now [measures its own resistance](controller.md#when-the-motor-heats-up) on every press.

## What the model still gets wrong

**Pickups at 45°/s.** The pickup model predicts a 47% loss of speed, and the arm loses 37%. It was tuned at 30, 75 and 120°/s and fits all three, so the hook model is missing something in between.

**Slow lowering.** At 30 and 45°/s, the arm came down 34% and 25% slower than its target. The bench model predicted 16% and no slowdown. The controller is asking for less than 0.3 V there, which is at the edge of the driver's dead zone.

![Speed lost and lifting voltage from 30 to 120 deg/s, for both models and the real arm](figures/real/speed_test.png)

**The 45° stand.** The arm slows twice during this pickup, and the model only once. The stand had tape on it to stop the weight rubbing, and the weight came on about 4° late, so the stand may be part of the cause.

![Speed during the pickup at three stands, predicted and measured](figures/real/three_stands.png)

**The stall angle on another day.** The model predicted that the arm would stall at 91.3° with no correction, and the first five runs stalled between 90.3° and 90.5°. The next evening, three runs with the same weight stalled between 83.5° and 83.7°. The motor had been sitting for hours, so cold grease in the gearbox is one possibility, but I haven't tested it.

**The learning limit.** The model said six lifts would cut the speed lost to between 3 and 5%. The real arm stopped between 9 and 14%.

**Weights between about 43 and 50 g.** They read 1 to 2 g heavy.

**One odd run.** In the second heating test, one of six hot lifts carried the weight almost at full speed while the other five were slow. I still have no explanation.

I also had to correct my own scoring. On the 105° stand, the script counted the planned slowdown near the top of the swing as part of the pickup. Fixing it moved the saved prediction from 46% to 37% and the measurement from 41% to 39%. I rescored the simulated and real runs the same way and left the model alone.
