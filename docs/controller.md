# The controller

[← Back to the README](../README.md)

The controller keeps the arm at a constant speed while its load changes, using only the motor's voltage and current. Picking up 43.6 g costs the arm 37% of its speed, and it is back within 10% of target in 58 ms. Without the correction, the same weight stalls it.

## Knowing the speed without an encoder

Turning a motor generates a voltage, so the motor reports its own speed:

```math
\omega = \frac{V + V_b\,\mathrm{sgn}(V) - R\,i}{K}
```

Integrating that every 5 ms gives the angle. Small errors in speed add up, so the angle resets each time the arm returns to the lower stop. By the bottom of a swing it is off by about 4° with 43.6 g and 6° with 60.3 g.

## Setting the voltage without knowing the weight

Is it necessary to estimate the weight at all? At constant speed the back-EMF $K\omega$ is unchanged, so subtracting the voltage equation before and after a change in load leaves

```math
\Delta V = R\,\Delta i
```

The load does not appear explicitly, since its effect is already contained in $\Delta i$. The controller therefore compares the measured current with the value predicted for the unloaded arm and converts the difference directly into voltage. We've built IR compensation - hell yeah.

Applying the full correction at once causes the speed to oscillate, because the correction itself raises the current. Consequently, 70% is applied immediately and the remainder over a 50 ms time constant.

## With and without correction

All of these are at 90°/s from the 75° stand:

| Weight | Controller | Runs | Speed lost | Back within 10% | Highest angle |
|---|---|---|---|---|---|
| 43.6 g | No correction | 5 | 84% | Never | 90.4° |
| 43.6 g | Plain IR compensation | 10 | 37% | 56 ms | 136.4° |
| 43.6 g | Mine | 10 | 37% | 58 ms | 136.7° |
| 60.3 g | Plain IR compensation | 5 | 49% | 72 ms | 135.9° |
| 60.3 g | Mine | 5 | 49% | 72 ms | 136.2° |

![Real pickups of 43.6 g and 60.3 g against predictions](figures/real/real_pickups.png)

*"Current only" is my controller. Red lines were predicted from bench tests alone.*

The same pickup on video, without the correction and with it:

![The same 43.6 g pickup side by side: the arm stalls without the correction and reaches the top with it](figures/with_and_without_correction.webp)

Much of that loss can't be avoided by reacting. If the hook caught a still weight instantly, momentum alone would take

```math
\frac{m_h L_h^2}{J + m_h L_h^2} = 30\%
```

of the speed at 43.6 g, where $J$ is the inertia before the pickup. Only acting before the weight arrives can beat that, which is what [learning](#learning-from-the-last-pickup) does.

### Why plain IR compensation did just as well

Plain IR compensation knows nothing about the arm. It multiplies the whole current by $R$, while mine multiplies only the part the model didn't expect. I thought that would help, and it made no measurable difference.

The algebra says why. Write $C(i)$ for the correction applied to a current: 70% of $Ri$ now and the rest over 50 ms. With $i_e$ as the current expected for the unloaded arm and $\omega^*$ as the target speed, my controller sets

```math
V = K\omega^* + R\,i_e + C(i) - C(i_e)
```

The expected current changes slowly compared with 50 ms, so $C(i_e) \approx R\,i_e$. The two terms cancel and leave

```math
V \approx K\omega^* + C(i)
```

which is plain IR compensation. The model's advantage is elsewhere: it predicted these results before the arm moved, and it is what makes the weighing possible.

## When the motor heats up

Copper gains 0.39% in resistance per °C. A controller that assumes a cold motor then under-corrects, and the arm carries its weight too slowly.

I saved a prediction of that slowdown, heated the winding by pressing the arm against the lower stop at 2.5 V for 15 minutes, and ran five hot pickups against five cold ones. The winding was about 11 °C warmer. The saved curve gives 6.5% of target speed at that temperature, and the arm slowed by 6.2 ± 0.8%.

![Winding temperature while pressing on the stop, and the slowdown it caused](figures/real/heating.png)

The arm already presses on its lower stop between swings. It isn't turning, so voltage over current is the winding's resistance, and the temperature follows:

```math
T = T_0 + \frac{1}{\alpha}\left(\frac{R}{R_0} - 1\right), \qquad \alpha = 0.00393\ /^\circ\mathrm{C}
```

Then I heated the motor again and alternated between the two versions of the controller:

| Controller | Cold motor | After 10 minutes of heating |
|---|---|---|
| Assumes a cold motor | 1.6% slow (5 runs) | 5.8% slow (6 runs) |
| Measures its resistance | 1.5% slow (5 runs) | 1.1% slow (6 runs) |

![Speed error on a cold and a hot motor, with and without self-correction](figures/real/self_correction.png)

One of the six hot runs without the measurement was only 1.2% slow. I don't know why, and it is in the average.

## Learning from the last pickup

During each lift, the controller records how far its speed fell short at every degree. On the next lift it adds voltage at the same place, 20 ms early, so the push arrives with the weight. Each lift aims to correct 60% of what the last one missed. The speed comes from voltage and current, so the encoder plays no part.

| Target speed | Speed lost, no learning | After six lifts | Predicted after six |
|---|---|---|---|
| 90°/s | 37% | 13% | 5% |
| 120°/s | 36% | 9% | 5% |
| 150°/s | 32% | 14% | 4% |
| 180°/s | 29% | 11% | 3% |

![Speed lost at the pickup over six lifts, predicted and measured](figures/real/learning.png)

It beats the 30% that momentum would take, because the arm is already being pushed when the weight arrives. It also levels off well short of the prediction. The speed calculation ignores the winding's inductance, so it is probably wrong for a moment while the current climbs, and the controller learns from that error too. At 180°/s the learned push also reached its 2 V limit.

Learning assumes the weight is in the same place every time. Move the stand, and the push arrives at the wrong angle until it learns again.

## Weighing what it picks up

With the arm, friction and acceleration accounted for, the torque left over is attributed to the weight:

```math
m_h = \frac{1}{L_h}\left[\frac{K i - J\dot\omega - T_c - b\,\omega}{g\,(1+\mu)\sin\theta} - m_a r_a - m_f L_f\right]
```

The reading starts 15° after the pickup and stops before the arm slows for the top. $J$ leaves out the hook weight, which makes little difference at nearly constant speed.

I froze the model, built three weights, and kept their scale readings out of the analysis until the arm had answered:

| Mystery weight | Three lifts | The arm said | Scale | Error |
|---|---|---|---|---|
| 1 | 50.5, 51.7, 51.4 g | 51.2 g | 49.5 g | +1.7 g (3.5%) |
| 2 | 27.6, 27.4, 26.9 g | 27.3 g | 26.9 g | +0.4 g (1.4%) |
| 3 | 33.2, 32.2, 33.0 g | 32.8 g | 32.8 g | 0.0 g |

![What the arm said each weight was, against a scale, with one dot per lift](figures/real/weighing.png)

Lifts of the same weight agree to within about 1 g, so the error on weight 1 is mostly the model's. Six more lifts of it, no longer blind, averaged 50.5 g, and 43.6 g averaged 45.3 g over 20 lifts. The model reads 1 to 2 g high in that range.

From the 105° stand, 43.6 g reads 49.9 g. Starting 15° after the pickup leaves almost no lift to measure before the arm slows down, so I wouldn't use it there.

## The Kalman filter (simulation only)

My first design worked the weight out before reacting to it. It has only run on the simulated arm, never on the Nano.

The filter tracks the arm's angle $\hat\theta$, its speed $\hat\omega$ and the weight on the hook $\hat m_h$. Every 5 ms it predicts the next state from the current, assuming the weight hasn't changed:

```math
\hat\theta^- = \hat\theta + \hat\omega\,\Delta t, \qquad
\hat\omega^- = \hat\omega + \frac{\Delta t}{J}\left(K i - G(\hat\theta, \hat m_h) - T_f\right), \qquad
\hat m_h^- = \hat m_h
```

where $T_f$ is the friction torque. Then it corrects all three using the speed from the back-EMF:

```math
\begin{bmatrix}\hat\theta \\ \hat\omega \\ \hat m_h\end{bmatrix} =
\begin{bmatrix}\hat\theta^- \\ \hat\omega^- \\ \hat m_h^-\end{bmatrix} +
\mathbf{k}\left(\omega_{emf} - \hat\omega^-\right)
```

The gain $\mathbf{k}$ is recalculated at every step from the uncertainty of each estimate and the noise in $\omega_{emf}$.

If the arm keeps moving slower than predicted while lifting, the filter attributes the missing torque to extra weight and raises $\hat m_h$. When those differences pile up quickly in one direction, as they do at a pickup, it throws out the old weight and finds a new one within a few readings.

![Simulated pickup of 46 g: arm speed, the weight sensed from the current, and the voltage](figures/2_sense_and_respond.png)

*Simulated. The estimate overshoots to about 51 g, then settles on 46 g.*

How well it can do this depends on the angle. Near vertical, gravity has almost no leverage on the arm, so a weight barely changes the current. The signal is also half as strong while lowering, because friction helps hold the weight up:

![Simulated extra current per 10 g of weight, against arm angle](figures/5_sensing_sensitivity.png)

The filter also tracks the arm's angle with the encoder unplugged. Without a reset, the error in the simulated arm grows past 15° in six swings. Resetting on the lower stop keeps it within about 3°:

![Simulated arm angle with the encoder unplugged, and the error with and without a reset](figures/3_encoder_unplugged.png)

Simulated pickup and drop-off of 46 g, mean of 10 runs. Recovery here means staying within 5% of target:

| | Weight worked out first | Current only |
|---|---|---|
| Speed dip at pickup | 43%, recovery in 88 ms | 32%, recovery in 54 ms |
| Speed dip at drop-off | 40%, recovery in 123 ms | 18%, recovery in 70 ms |

Current-only control responds sooner because it does not wait for a weight estimate to converge, so that is the one I built.

## Where to find it

| File | What it does |
|---|---|
| `arduino/motorarm_bench/swing_control.cpp` | The controller on the Nano |
| `arduino/motorarm_bench/learning.cpp` | Learning from one lift to the next |
| `matlab/reflex/` | The same controller for simulated swings |
| `matlab/bench/weigh_pickup.m` | Weighing a recorded swing |
| `matlab/twin/` | The Kalman filter |
