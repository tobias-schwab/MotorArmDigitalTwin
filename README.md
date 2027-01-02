# Predicting a Motor Before It Moves

I created a digital twin of a small gearmotor, used it to predict how a 3D-printed arm would behave, then ran the arm to check. On weights left out of the fit, the model's RMS error was 3.0% of peak voltage and 7.3% of peak current. With its friction refitted on real lifts, the arm can weigh what it picks up from the motor's voltage and current alone: across three mystery weights between 27 and 50 g, the mean error was 0.7 g.

**Built with** MATLAB, C++ on an Arduino Nano, Fusion and 3D printing. **[Play with a simulated arm in your browser.](https://tobias-schwab.github.io/MotorArmDigitalTwin/)**

**More detail:** [The model](docs/model.md) · [The controller](docs/controller.md) · [What went wrong](docs/what-went-wrong.md) · [Run it yourself](docs/run-it.md)

<p align="center">
  <img src="docs/figures/fast_pickup.gif" width="42%" alt="The real arm picking up a weight at 210 degrees per second and setting it back down">
  <img src="docs/figures/cad_assembly.png" width="56%" alt="CAD model of the arm, with a weight on the stand in front of it and two spare stands">
</p>

*Left: picking up 43.6 g at 210°/s and setting it back down, at real speed and with no encoder in the loop. Right: the CAD model, with the two spare stands.*

I saved these predictions to a file before running the arm. All three are for a 43.6 g weight:

| | Predicted | Measured |
|---|---|---|
| Arm angle where the motor stalls with no correction for the weight | 91.3° | 90.4° (5 runs) |
| Speed lost at the pickup, at 210°/s | 27% | 28% (3 runs) |
| Extra slowdown with the winding 11 °C warmer | 6.5% (from the saved curve) | 6.2 ± 0.8% (5 hot, 5 cold) |

The stall angle moves between sessions: three later runs stalled near 84°. These are three of the best predictions. The worst are under [What the model still gets wrong](docs/what-went-wrong.md#what-the-model-still-gets-wrong).

## Why model a motor

Testing a robot with physical hardware is slow, expensive, and occasionally destructive. The most informative tests, such as a sudden change in load or an overheating motor, are also the ones most likely to cause damage. A good enough model lets me run those tests in software first, and I like to look for ways to turn difficult hardware problems into easier software ones.

That depends on how closely the simulated motor matches the real one, which is the question behind this project:

**How well can a model fitted to steady motion predict a motor whose load suddenly changes?**

After tuning on a few real pickups, it predicts the speed lost to within about 5 percentage points at 60°/s and faster, and misses by about 10 at 45°/s.

## The model

One equation follows the voltage and the other follows the torque:

```math
V + V_b\,\mathrm{sgn}(V) = R\,i + K\omega
```

```math
K i = J\dot\omega + G(\theta) + \mathrm{sgn}(\omega)\left(T_c + b|\omega| + \mu\,|G(\theta)|\right)
```

The motor constant $K$ ties them together: a heavier load needs more torque, more torque needs more current, and more current loses more voltage in the winding. Gravity pulls hardest when the arm is horizontal, and gearbox friction grows with it:

```math
G(\theta) = g\left(m_a r_a + m_f L_f + m_h L_h\right)\sin\theta
```

I fitted the parameters to bench tests with 0, 21.6 and 38.0 g bolted to the arm, moving at 60 and 120°/s. Then I predicted three other weights at 90°/s:

![Current and voltage against arm angle for three weights left out of the fit](docs/figures/real/1_prediction.png)

The 7.3% includes a small ripple from the motor's brushes. Without it the current error is 9.1%. Of six extra terms I tried, the ripple was the only one that helped.

[The model](docs/model.md) has every parameter, how each was measured, and the five terms that didn't help.

## Does it predict the real arm?

Three stands put the pickup at 45°, 75° or 105°. I tuned the model on real pickups from the 75° stand, then predicted the other two before running them. Each got ten runs at 90°/s:

![Speed during the pickup at three stands, predicted and measured](docs/figures/real/three_stands.png)

| Stand | Speed lost: predicted | Measured | Voltage while lifting: predicted | Measured |
|---|---|---|---|---|
| 75° (used for tuning) | 37% | 37% | 3.03 V | 3.03 V |
| 105° | 37% (46% as saved) | 39% | 2.88 V | 2.96 V |
| 45° | 33% | 28% | 3.04 V | 3.02 V |

The saved 105° prediction was 46% because my scoring script counted the arm's planned slowdown near the top as part of the pickup. Fixing the script moved the prediction to 37% and the measurement from 41% to 39%. The model did not change. The same pickup at 75° measured 39 to 42% when I repeated it later, so the exact match there is partly luck.

## Weighing an object with a motor

While the arm lifts, any torque the model can't assign to the arm, friction or acceleration is attributed to the weight on the hook:

```math
m_h = \frac{1}{L_h}\left[\frac{K i - J\dot\omega - T_c - b\,\omega}{g\,(1+\mu)\sin\theta} - m_a r_a - m_f L_f\right]
```

<p align="center">
  <img src="docs/figures/hook_closeup.jpg" width="55%" alt="Close-up of the hook lifting the weight off the stand, with the bolted weight behind it">
</p>

To test it blind, I froze the model, built three weights, and kept their scale readings out of the analysis until the arm had answered. Each answer is the mean of three lifts:

| Mystery weight | The arm said | Scale | Error |
|---|---|---|---|
| 1 | 51.2 g | 49.5 g | +1.7 g (3.5%) |
| 2 | 27.3 g | 26.9 g | +0.4 g (1.4%) |
| 3 | 32.8 g | 32.8 g | 0.0 g |

![What the arm said each weight was, against a scale, with one dot per lift](docs/figures/real/weighing.png)

The method needs room to work. From the 105° stand there is too little travel left after the pickup, and 43.6 g reads as about 50 g.

## Holding speed without the encoder

When the hook catches a weight, the arm slows and the controller has to raise the voltage. Normally an encoder would report the drop in speed. Here the motor reports it:

```math
\omega = \frac{V + V_b\,\mathrm{sgn}(V) - R\,i}{K}
```

To hold the same speed, $K\omega$ must be the same before and after the pickup, so subtracting the voltage equation across it leaves

```math
\Delta V = R\,\Delta i
```

The weight has dropped out. Its whole effect is already in the current, so the controller compares the measured current with what the model expects for an empty hook and converts the difference straight into voltage.

![The same 43.6 g pickup side by side: the arm stalls without the correction and reaches the top with it](docs/figures/with_and_without_correction.webp)

*The same 43.6 g pickup at 90°/s, at real speed.*

![Real pickups of 43.6 g and 60.3 g against predictions](docs/figures/real/real_pickups.png)

Without the correction, the arm stalls near horizontal with 43.6 g. With it, the arm loses 37% of its speed and is back within 10% of target in 58 ms (10 runs). Most of that loss is momentum: catching a still weight instantly would cost 30% before any controller could react.

This is a form of IR compensation, which commercial drives have used for decades, and the standard version [did just as well](docs/controller.md#why-plain-ir-compensation-did-just-as-well). What the model adds is knowing these numbers before the arm moves.

The controller also handles two things a fixed one can't:

- **A hot motor.** It measures the winding's resistance every time the arm presses on its lower stop. That cut the speed error on a hot motor [from 5.8% to 1.1%](docs/controller.md#when-the-motor-heats-up).
- **Repeated pickups.** It remembers where it fell short and pushes early on the next lift. Over six lifts at 180°/s, the speed lost at the pickup [fell from 30% to 11%](docs/controller.md#learning-from-the-last-pickup).

![Speed lost at the pickup over six lifts, predicted and measured](docs/figures/real/learning.png)

The encoder collects data, scores runs and triggers the safety stops. The controller never uses it to steer.

## What went wrong

The best debugging problem was a jolt that looked like friction. With a weight bolted on, the arm would slow partway up and then the current would jump. In one sweep the speed fell to 82% of target while the current rose by 44 mA. A loose wire would have lowered the current too, so something mechanical was resisting the arm.

Friction at one spot should catch the arm at the same angle every time. This jolt came at 51° with 21.6 g and at 38° with 38.0 g, and never with the bare arm. The load was setting it off, which pointed to something slipping. Every test began by pressing the arm against its lower stop. If the arm had some play on the shaft, that press would push it one way and gravity would snap it back during the next lift.

So I ran four lifts in a row without pressing in between. Only the first one jolted:

![Jolt angle against weight, and motor current over four lifts before and after the repair](docs/figures/real/hub.png)

The arm was slipping on the motor shaft, and securing it properly fixed the jolt. [What went wrong](docs/what-went-wrong.md) has the full story, along with a driver that [ignored short pulses](docs/what-went-wrong.md#the-driver-that-ignored-short-pulses), a [0.09 V offset with the wrong sign](docs/what-went-wrong.md#the-voltage-offset-with-the-wrong-sign) that drove the arm into its stop, and a motor that [heated up nearly three times faster than I guessed](docs/what-went-wrong.md#the-motor-that-heated-up-faster-than-i-guessed).

## The electronics

![The finished machine: the motor and arm, the weight on its stand, and the electronics](docs/figures/machine.jpg)

A BTS7960 drives the 12 V, 130 RPM gearmotor. An INA240A2 reads its current across a 0.1 Ω shunt, and an Arduino Nano runs the controller every 5 ms.

![Wiring diagram: 12 V adapter, motor driver, current sensor, motor with encoder, and Arduino Nano](docs/figures/wiring.svg)

To try the analysis on my recordings, set `DATA` to `"real"` in `matlab/main_motorarm.m` and run it. No toolboxes are needed. [Run it yourself](docs/run-it.md) covers the electronics, safety limits and bench tests.

## Why it matters

Encoders are cheap, and robots will keep using them. A model is cheaper still: it suits motors that would never justify an encoder but would benefit from steadier motion, like a conveyor roller as boxes land on it or a small pump working against changing pressure. It can also run alongside an encoder as a second opinion. If the measurements stop matching the model, something is wrong, whether a failed sensor, a jammed gear or an unexpected collision, and the robot can stop before the damage spreads.

Still, the greatest value of a model like this is where the project began: testing digitally, where thousands of failures cost nothing but compute and time.

## More graphs

Graphs I made along the way that didn't fit the story.

<details>
<summary><b>Show them</b></summary>

### From the real arm

**The jolt, up close.** 26.9 g at 90°/s. The first lift after pressing on the stop jolts near 50°, and the next three don't.

![Motor current against angle for four lifts in a row, with a jolt on the first](docs/figures/real/first_lift_catch.png)

### From the simulated arm

I made all of these before running the real arm.

![Animation of the arm picking up a weight and setting it down](docs/figures/pickup_and_dropoff.gif)

**Predicting weights it had never seen**

![Simulated current and voltage for three weights left out of the fit](docs/figures/1_prediction.png)

**Picking up 46 g from each stand**

![Simulated arm speed during a pickup from each of the three stands](docs/figures/6_pickup_from_each_stand.png)

**Sensing a weight, heavier weights, one full swing, and warming up**

![Four simulated graphs](docs/figures/extra/four_simulated_graphs.png)

**Small versions I drew for my portfolio**

| Pickup | Drop-off | Prediction |
|---|---|---|
| ![Simulated pickup](docs/figures/extra/sim_pickup.png) | ![Simulated drop-off](docs/figures/extra/sim_drop.png) | ![Simulated current prediction](docs/figures/extra/sim_prediction.png) |

| Three stands | Tracking the angle with no encoder |
|---|---|
| ![Simulated pickups from three stands](docs/figures/extra/sim_stands.png) | ![Simulated angle tracking](docs/figures/extra/sim_tracking.png) |

</details>
