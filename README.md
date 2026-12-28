# Modeling Motor Behavior: Steady motion without an encoder
Testing a robot with physical hardware is slow, expensive, and occasionally destructive. Traditionally, controller testing waits for the hardware to be built, and the most informative tests, such as a sudden change in load or an overheating motor, are the ones most likely to cause damage. Accurately modelling a motor and its interactions with its environment removes much of this constraint. Thousands of loads, temperatures, and failure conditions can be simulated before anything is built... And in a fraction of the time. I like to look for ways to turn difficult hardware problems into easier software ones, particularly in testing.

The model remains useful once the robot is running. Something has changed if the measured current deviates from the prediction: the load, friction, or the motor itself. In theory we'd be sensing sensorlessly! The value of all of this hinges on how closely the simulated version matches the real motor, which leads to my question and the reason behind this project:

How accurately can a fitted model predict a motor's behavior under any loading condition?

To put the digital twin to the test, and to show another application beyond virtual testing: can we use the model to maintain a 1-DOF arm's constant speed (ditching the encoder) when its load changes abruptly? 
I'm also curious whether an encoderless motor controlled like this could be accurate enough for less demanding robotics applications.

The system: a small gearmotor driving an arm that picks up a weight during the lift and sets it down during the return. The model, written in MATLAB, predicts the current and voltage required at each angle. The microcontroller then uses deviations in the measured current to correct the voltage in real time. The encoder serves only to identify the model parameters and to verify the results; it is not part of the control loop... Though I have an idea for how I could gather the data differently, only using endpoints, time, and current values, which would eliminate the encoder in the training phase as well.

**Status:** all results below are simulated. The simulated motor uses different parameters from the fitted model and includes effects the model omits at the moment (inductance, gear ripple, extra friction near zero speed, supply sag and sensor error), so the fit is not trivially exact (as it will be with real data).

## Run it

Run `matlab/main_motorarm.m`. No toolboxes are required, and figures are saved to `docs/figures`.

In MATLAB, run `matlab/explore_motorarm.m` which opens an interactive view of a simulated swing. The sliders set the arm angle, the pickup weight and the pickup angle, and each graph marks the corresponding operating point.

**[Play around with the simulated arm and see how the controller reacts here.](https://tobias-schwab.github.io/MotorArmDigitalTwin/)**

[![Explorer](docs/figures/explorer.png)](https://tobias-schwab.github.io/MotorArmDigitalTwin/)

## The model

The angle $\theta$ is measured from straight down, and all torques are referred to the gearbox output. The electrical and mechanical sides are coupled through the motor constant $K$:

$$V = R(T)\,i + K\omega + V_d\,\mathrm{sgn}(i), \qquad R(T) = R_0\left[1+\alpha\,(T-T_0)\right]$$

$$K i = (J_r + J_{arm})\,\dot\omega + G(\theta) + \mathrm{sgn}(\omega)\left(T_c + b|\omega| + \mu\,|G(\theta)|\right)$$

$$G(\theta) = g\left(m_a r_a + m_f L_f + m_h L_h\right)\sin\theta$$

Gearbox friction increases with the load it transmits, so $\mu$ takes separate values for lifting ($\mu_{up}$) and lowering ($\mu_{dn}$). Because gravity torque varies with $\sin\theta$, the required current and voltage both peak when the arm is horizontal.

Each parameter is identified from a test in which few other unknowns contribute (see [Bench tests](#bench-tests)). The fitted model was then evaluated on three weights excluded from the fit. The mean RMS error was 4.5% of peak current and 2.4% of peak voltage.

Without the encoder, speed is recovered from the back-EMF:

```math
\omega_{emf} = \frac{V - R\,i - V_d\,\mathrm{sgn}(i)}{K}
```

This measurement is noisy, so a Kalman filter combines it with the torque balance to estimate the arm's angle $\hat\theta$, its speed $\hat\omega$ and the weight on the hook $\hat m_h$. Every 5 ms it performs two steps.

**1. Predict** the next state from the measured current, assuming the hook weight has not changed:

```math
\hat\theta^- = \hat\theta + \hat\omega\,\Delta t, \qquad
\hat\omega^- = \hat\omega + \frac{\Delta t}{J}\left(K i - G(\hat\theta, \hat m_h) - T_f\right), \qquad
\hat m_h^- = \hat m_h
```

where $J$ is the total inertia and $T_f$ is the total friction torque from the equation above.

**2. Correct** all three estimates using the difference between the measured and predicted speed:

```math
\begin{bmatrix}\hat\theta \\ \hat\omega \\ \hat m_h\end{bmatrix} =
\begin{bmatrix}\hat\theta^- \\ \hat\omega^- \\ \hat m_h^-\end{bmatrix} +
\mathbf{k}\left(\omega_{emf} - \hat\omega^-\right)
```

The gain $\mathbf{k}$ is recalculated at every step from the uncertainty of each estimate and the noise in $\omega_{emf}$.

The hook weight is never measured directly. If the arm repeatedly moves slower than predicted while lifting, the filter attributes the missing torque to additional weight and raises $\hat m_h$. When these differences accumulate rapidly in one direction, as they do at pickup, the filter discards its previous weight estimate and finds a new one within a few readings.

Small errors in speed accumulate into an error in angle, so $\hat\theta$ is reset each time the arm returns to the lower stop.

## Setting the voltage without knowing the weight

Is it necessary to estimate the weight at all? At constant speed the back-EMF $K\omega$ is unchanged, so subtracting the voltage equation before and after a change in load leaves

$$\Delta V = R\,\Delta i$$

The load does not appear explicitly, since its effect is already contained in $\Delta i$. The controller in `reflex/` therefore compares the measured current with the value predicted for the unloaded arm and converts the difference directly into voltage. We've built IR compensation - hell yeah. A second term accounts for the brush drop $V_d$, which reverses when the current changes sign.

Applying the full correction at once causes the speed to oscillate, because the correction itself raises the current. Consequently, 70% is applied immediately and the remainder over a 50 ms time constant.

![Current only](docs/figures/7_current_only.png)

Response to picking up and setting down 46 g (mean of 10 runs with different sensor noise). Recovery is the time until the speed remains within 5% of the target:

| | Weight worked out first | Current only |
|---|---|---|
| Speed dip at pickup | 43%, recovery in 88 ms | 32%, recovery in 54 ms |
| Speed dip at drop-off | 40%, recovery in 123 ms | 18%, recovery in 70 ms |

Current-only control responds sooner because it does not wait for a weight estimate to converge. The trade-off is slightly more speed variation in steady motion, since it also reacts to ripple and sensor noise.

**Limitations**
- Approximately 27% of the pickup dip is unavoidable due to conservation of angular momentum, as the arm must accelerate a stationary weight. No controller can remove it, though one could minimize it by preempting the voltage needed if we know the pickup angle.
- The result is most sensitive to $K$. A 3% error in $K$ leaves a steady speed error of 3 to 4%, whereas a 25% error in friction has little effect.

**Results... For Now**  

In simulation, the model predicts current to within 4.5% and voltage to within 2.4% of their peaks for weights it has not seen. That is accurate enough to bring the arm back to speed within 54 ms of picking up 46 g — no encoder and without knowing the weight. 

Encoders are cheap; the bottom line is that sensored applications in robotics will keep using them. A model is cheaper still: it suits motors that would never justify an encoder but would benefit from steadier motion, like a conveyor roller as boxes land on it or a small pump working against changing pressure. Commercial motor drives have used the idea for decades. Here it is driven by a fitted model rather than tuned by hand, which allows it to be tested against loads and faults before any hardware exists. 

It can also run alongside an encoder as a second opinion. If the measurements stop matching the model, something is wrong, whether a failed sensor, a jammed gear or an unexpected collision, and the robot can stop before the damage spreads.

Still, the greatest value of a model like this is where the project began: testing digitally, where thousands of failures cost nothing but compute and time.

## Files

`main_motorarm.m` runs each analysis in order, and `motorarm_config.m` contains every design parameter. The remaining files are grouped by function:

| Folder | What is in it |
|---|---|
| `model/` | The equations above, one function per term. `predict_drive.m` puts them together |
| `bench/` | `load_tests.m` reads the test data and `fit_motor.m` identifies the motor in five steps |
| `twin/` | The Kalman filter and weight-based controller, intended to run on a Nano. `twin_step.m` is one 5 ms update |
| `reflex/` | The current-only controller, which does not estimate the weight |
| `simulation/` | The simulated rig and its synthetic bench tests. The fitted model never reads `hidden_motor.m` |
| `results/` | One file per result: runs the test, prints the values and draws the figure |
| `plotting/` | Shared figure style |

The CAD is in `cad/`: the Fusion model, a STEP file, print-ready STLs and [build notes](cad/README.md). That folder also holds two exports the MATLAB code needs, the arm's mass properties and the part outlines drawn in the explorer.

## Loading real data

1. Save each test in `data/real` as a CSV with the columns `t_s, V_cmd, i_A, enc_count`. Counts start at zero on the lower stop. Positive means lifting. Log every 5 ms over USB, except the heating test (once a second).
2. Copy `manifest_template.csv` to `manifest.csv` and list your files and the weights you used.
3. In `main_motorarm.m`, set `DATA = "real"`. It fits the motor and reports the prediction error on the tests marked `check`.

`V_cmd` should be the voltage that reaches the motor: duty cycle times the measured supply voltage.

## Bench tests

| Test | Setup | What to do | Gives |
|---|---|---|---|
| `stall` | Arm on the lower stop | -0.6, -1.0, -1.5, -2.0, -2.5 V, 0.8 s each | $R_0$, $V_d$ |
| `noload` | Arm removed | 2 to 12 V in 2 V steps, both directions, 1 s each | $K$, $T_c$, $b$ |
| `step` | Arm removed | Ramp 0 to 6 V over 0.3 s, hold 0.15 s, off 0.3 s, 10 times | $J_r$ |
| `warm` (optional) | Arm on the lower stop | -2.5 V for 15 min | Heating |
| `sweep` | Arm on, 0, 20 and 40 g bolted at 100 mm | Steady 60 and 120 deg/s up and down, using the encoder | $\mu_{up}$, $\mu_{dn}$ |

- Zero the current sensor with the motor off before every test.
- Never stall the motor above 2.5 V. At 12 V a stall draws over 1 A and can damage the gearbox.
- Keep at least two weight combinations out of the fit and mark them `check`. Those give the headline accuracy.
