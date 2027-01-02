# The model

[← Back to the README](../README.md)

The model takes the arm's angle, speed and load and returns the motor's current and voltage. Fitted only to steady bench tests, its RMS error on weights and a speed it never saw was 7.3% of peak current and 3.0% of peak voltage. Sudden pickups needed a second round of fitting.

## The equations

```math
V + V_b\,\mathrm{sgn}(V) = R(T)\,i + K\omega, \qquad R(T) = R_0\left[1 + \alpha\,(T - T_0)\right]
```

```math
K i = J\dot\omega + G(\theta) + \mathrm{sgn}(\omega)\left(T_c + b|\omega| + \mu\,|G(\theta)|\right)
```

```math
G(\theta) = g\left(m_a r_a + m_f L_f + m_h L_h\right)\sin\theta
```

```math
J = J_r + J_a + m_f L_f^2 + m_h L_h^2
```

The arm adds $m_a$ = 14.5 g at $r_a$ = 54.1 mm and $J_a$ = 7.29 × 10⁻⁵ kg·m², all from Fusion. Weights bolt on at $L_f$ = 100 mm and hang from the hook at $L_h$ = 130 mm. Every torque is at the gearbox output.

The motor driver switches off slightly later than it switches on, so every pulse comes out long. At 4 kHz and 12 V, the 0.092 V in $V_b$ works out to about 1.9 µs per pulse. The [first real pickup](what-went-wrong.md#the-voltage-offset-with-the-wrong-sign) showed that it follows the sign of the voltage.

The brushes add one more term. They make the current ripple six times per motor turn, or 270 times per turn of the arm:

```math
i_{ripple} = (a_1 + a_3 d)\cos 270\,\theta + (a_2 + a_4 d)\sin 270\,\theta, \qquad d = \mathrm{sgn}(\omega)
```

The fitted ripple is 4.2 mA lifting and 6.9 mA lowering, whatever the load.

## What each bench test measures

Each test isolates a few unknowns and hands its answers to the next one:

| Test | What the motor does | Gives |
|---|---|---|
| Stall | Arm held on the lower stop, −0.6 to −2.5 V | First estimate of $R_0$ |
| Free spin | Arm removed, ±2 to ±12 V | $b$, 0.0033 N·m·s/rad |
| Ramps | Arm removed, ten ramps from 0 to 6 V | $J_r$, 1.43 × 10⁻³ kg·m² |
| Sweeps | Constant speed up and down, 0 to 38 g bolted on | $R_0$ 9.80 Ω, $K$ 0.833 N·m/A, $V_b$ 0.092 V, $T_c$ 0.0138 N·m, $\mu$ 0.517 lifting and 0.505 lowering |
| Warming | 2.5 V against the lower stop for 15 minutes | 18.7 °C/W and 11.4 J/°C |

The stall test looked like enough to fix the resistance, and it wasn't. It reads 9.27 Ω with the motor held still, against 9.80 Ω turning. It also can't separate $V_b$ from a voltage drop at the brushes, because voltage and current always point the same way in a stall. They only disagree when the arm lowers a weight, so the sweeps settle both.

## Error on weights and speeds it never saw

The fit used 0, 21.6 and 38.0 g at 60 and 120°/s. These sweeps were all at 90°/s, with three weights the fit had not seen:

| Bolted weight | Current, lifting | Current, lowering | Voltage, lifting | Voltage, lowering |
|---|---|---|---|---|
| 32.5 g | 7.3% (8.6 mA) | 5.5% (6.5 mA) | 3.3% (73 mV) | 2.6% (59 mV) |
| 26.9 g | 7.1% (7.4 mA) | 5.8% (6.1 mA) | 3.0% (63 mV) | 2.6% (55 mV) |
| 10.3 g | 9.9% (6.6 mA) | 8.3% (5.5 mA) | 3.3% (59 mV) | 3.0% (54 mV) |
| **Mean** | **8.1%** | **6.5%** | **3.2%** | **2.7%** |

The error stays between 5 and 9 mA at every weight. The percentage is worse at 10.3 g because the peak current is smaller.

![Current and voltage against arm angle for three weights left out of the fit](figures/real/1_prediction.png)

*Dots are measured. The lines leave out the brush ripple, which is most of the scatter in the current.*

The same error against angle shows where it comes from:

![Measured minus predicted current against arm angle, lifting and lowering](figures/real/residual_by_angle.png)

*All ten sweeps, fitted and unseen. Bold lines are averages.*

Through the middle of the swing the average is within a few mA of zero. It grows to about 10 mA at both ends, probably because the arm is still speeding up or slowing down there and the prediction assumes constant speed.

### Pickups

Catching a weight mid-swing was harder. The bench model made its predictions for 43.6 g before any of these runs except the ones at 90°/s:

| Speed | Speed lost: bench model | Pickup model | Measured | Voltage while lifting: bench model | Pickup model | Measured |
|---|---|---|---|---|---|---|
| 30°/s | 87% | 52%* | 52% | 1.94 V | 2.11 V | 2.13 V |
| 45°/s | 58% | 47% | 37% | 2.17 V | 2.34 V | 2.32 V |
| 60°/s | 44% | 44% | 42% | 2.40 V | 2.57 V | 2.53 V |
| 75°/s | 37% | 40%* | 38% | 2.63 V | 2.80 V | 2.75 V |
| 90°/s | 31% | 37% | 37% | 2.87 V | 3.03 V | 3.03 V |
| 105°/s | 27% | 35% | 35% | 3.10 V | 3.26 V | 3.17 V |
| 120°/s | 25% | 33%* | 33% | 3.31 V | 3.46 V | 3.35 V |

*\* Used to tune the pickup model's hook.*

![Speed lost and lifting voltage from 30 to 120 deg/s, for both models and the real arm](figures/real/speed_test.png)

The bench model missed in two ways, and the pickup model fixes each one:

- **The weight doesn't land all at once.** The load builds up over about 5° of travel, so the pickup model's hook acts like a damped spring that stiffens as it stretches. That fixed the slowest pickups.
- **Friction was too low.** Carrying 43.6 g puts 85 mN·m of gravity torque on the gearbox, and the heaviest bolted weight only reached 45. Fitting the steady part of real pickups raised the lifting $\mu$ from 0.517 to 0.694, which fixed the voltage.

On two stands it had never been tuned on, the pickup model's voltage was within 3% and its speed loss within about 5 percentage points.

![Speed during the pickup at three stands, predicted and measured](figures/real/three_stands.png)

[Weighing](controller.md#weighing-what-it-picks-up) uses a third friction fit that includes 60.3 g, with $\mu$ = 0.773. The value keeps climbing as heavier lifts go into the fit, so friction proportional to load is an approximation, and I wouldn't trust it far beyond 60 g.

## What I tried adding that didn't help

I added six terms to the bench model one at a time, fitted each on the same sweeps, and scored it on the three weights left out:

![Current error on unseen weights after adding each term](figures/real/additions.png)

The brush ripple cut the current error from 9.1% to 7.3%, so it stayed. The other five moved it by less than 0.1 points:

- **Gear ripple, once per motor turn.** I first blamed the gears for the ripple in the current. Almost all of it comes at the brush frequency instead.
- **Load friction that grows with speed.** No sign of it between 60 and 120°/s.
- **Load friction that grows faster than the load.** It doesn't show up in the sweeps, although the pickups suggest something like it. The bolted weights are too light to reveal it.
- **Different constant friction up and down.** It lowered the error on the sweeps used for fitting, from 11.1% to 10.7%, and did nothing on the unseen ones.
- **Viscous friction refitted with the arm on.** The value from free spin was already good enough.

Adding all six at once fitted the original sweeps best (8.9%) and did slightly worse on unseen weights than the ripple alone (7.4%).

I also left out the winding's inductance. With a typical 4 mH for this size of motor, which I did not measure, the current settles in about 0.4 ms, and the controller only runs every 5 ms.

## Where to find it

| File | What it does |
|---|---|
| `matlab/model/` | The equations, one function per term |
| `matlab/bench/fit_motor.m` | Fits the parameters, one bench test at a time |
| `matlab/bench/fit_commutation.m` | Fits the brush ripple |
| `matlab/simulation/fitted_rig.m` | The bench and pickup models as a simulated arm |
| `matlab/results/show_additions.m` | The test of extra terms |
| `matlab/results/show_residual.m` | The error against angle |
