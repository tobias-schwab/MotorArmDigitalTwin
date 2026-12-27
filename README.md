# MotorArmDigitalTwin: steady motion from a motor model

How well can a motor be modeled? Well enough to keep a robot arm moving smoothly when its load suddenly changes?

A small gearmotor swings an arm that picks up a weight on the way up and sets it down on the way down. A MATLAB model predicts the current and voltage the motor needs, then uses changes in current to adjust the voltage and hold the speed. The encoder is only used to build the model and check the results... Though I have an idea for how I could gather the data differently, only using endpoints, to eliminate the encoder in the training phase as well.

**Status:** the model and controllers run start to finish in simulation. All results here are simulated. The real rig has not been built or tested yet.

## Run it

Open `matlab/main_motorarm.m` in MATLAB and press Run. It needs no toolboxes. Figures are saved in `docs/figures`.

Then run `matlab/explore_motorarm.m` to move the arm with a slider and follow it on the graphs. You can also change the pickup weight and the stand, or play the whole swing. It shows simulated swings.

![Explorer](docs/figures/explorer.png)

## The model

Angle $\theta$ is measured from straight down. All torques are at the gearbox output.

$$V = R(T)\,i + K\omega + V_d\,\mathrm{sgn}(i), \qquad R(T) = R_0\left[1+\alpha\,(T-T_0)\right]$$

$$K i = (J_r + J_{arm})\,\dot\omega + G(\theta) + \mathrm{sgn}(\omega)\left(T_c + b|\omega| + \mu\,|G(\theta)|\right)$$

$$G(\theta) = g\left(m_a r_a + m_f L_f + m_h L_h\right)\sin\theta$$

The load-dependent friction $\mu$ takes one value when lifting ($\mu_{up}$) and another when lowering ($\mu_{dn}$).

Without the encoder, speed comes from the back-EMF, $\hat\omega = (V - R\,i - V_d)/K$. A three-state Kalman filter combines it with the torque balance to estimate angle, speed and hook weight.

## Setting the voltage without knowing the weight

At a steady speed the back-EMF $K\omega$ does not change, so the voltage equation leaves only

$$\Delta V = R\,\Delta i$$

The weight cancels out. The `reflex/` controller compares the measured current with what the model expects for the empty arm, and turns the difference straight into voltage. It also allows for the brush drop $V_d$, which flips when the current changes direction. It gives 70% of the correction at once and the rest over 50 ms, because giving it all at once makes the speed ring.

![Current only](docs/figures/7_current_only.png)

In simulation, picking up and setting down 46 g (average of 10 runs):

| | Weight worked out first | Current only |
|---|---|---|
| Speed dip at pickup | 43%, back in 88 ms | 32%, back in 54 ms |
| Speed dip at drop-off | 40%, back in 123 ms | 18%, back in 70 ms |

About 27% of the pickup dip is momentum: the arm has to get a still weight moving. No controller can remove that part.

## Files

`main_motorarm.m` reads as a table of contents, and `motorarm_config.m` holds every design choice. The rest is grouped by job:

| Folder | What is in it |
|---|---|
| `model/` | The equations above, one function per term. `predict_drive.m` puts them together |
| `bench/` | `load_tests.m` reads the test data and `fit_motor.m` identifies the motor in five steps |
| `twin/` | The encoderless twin, which is the part that will move to the Nano. `twin_step.m` is one 5 ms update |
| `reflex/` | The current-only controller, which never works out the weight |
| `simulation/` | The simulated rig and its fake bench tests. The twin never reads `hidden_motor.m` |
| `results/` | One file per headline result: it runs the test, prints the numbers and draws the figure |
| `plotting/` | Shared figure style |

The CAD is not included yet. The two files in `cad/` are exports the code reads: the arm's mass and the part outlines drawn in the explorer.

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
