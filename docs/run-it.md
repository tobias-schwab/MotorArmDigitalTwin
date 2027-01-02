# Run it yourself

[← Back to the README](../README.md)

You can try the analysis without any hardware. The recordings from my motor are in the repo, and everything runs in plain MATLAB with no toolboxes.

## Without the hardware

Open `matlab/main_motorarm.m`, set `DATA` and run it:

- `"real"` fits the model to my recordings, scores it on the weights left out, and compares it with the first real pickups.
- `"sim"` runs the whole analysis on a simulated arm.

Every other graph has its own function in `matlab/results`. `matlab/explore_motorarm.m` opens a simulated swing with sliders for the arm angle, the weight and the pickup angle. The same thing runs in a browser:

[![The simulated arm in the browser, with sliders and live graphs](figures/explorer.png)](https://tobias-schwab.github.io/MotorArmDigitalTwin/)

## The electronics

![The finished machine](figures/machine.jpg)

| Part | What it does |
|---|---|
| 12 V gearmotor, 130 RPM, 45:1 | Turns the arm. Its encoder is only for collecting data and safety stops |
| BTS7960 motor driver | Switches the 12 V on and off at 4 kHz to set the motor's voltage |
| INA240A2 current sensor | Reads the motor's current across a 0.1 Ω shunt at 50 V/V, up to about ±0.43 A |
| Arduino Nano | Runs the controller every 5 ms and sends its readings to MATLAB over USB |
| 12 V, 2 A adapter | Powers the motor only. The Nano runs on USB |

The motor's current flows through the sensor on its way from the driver, so the Nano sees exactly what the motor draws. A 1 kΩ resistor and a 0.1 µF capacitor smooth that signal before the Nano reads it.

![Wiring diagram: 12 V adapter, motor driver, current sensor, motor with encoder, and Arduino Nano](figures/wiring.svg)

| Nano pin | Goes to |
|---|---|
| D9 | Driver RPWM, which lifts the arm |
| D10 | Driver LPWM, which lowers it |
| D2, D3 | Encoder A (yellow) and B (white) |
| A0 | Current sensor OUT, through the 1 kΩ resistor, with the 0.1 µF capacitor from A0 to ground |
| 5V | Encoder, current sensor, and the driver's VCC, R_EN and L_EN |
| GND | Every ground, including the 12 V supply's |

The motor's black lead is **not** ground. It goes to M− on the driver.

## Safety

- **Never stall the motor above 2.5 V.** At 12 V a stall draws over 1 A, which the current sensor can't read and which can damage the gearbox.
- **Unplug the 12 V before uploading code or reconnecting to the Nano.** Its pins float while it restarts, and the motor can twitch.
- **Take the stand out for every test except pickups**, and keep your hands clear of the arm.

The Nano cuts the power by itself when:

| What happens | Limit |
|---|---|
| The motor is stuck | 0.1 s above 2.6 V |
| The current sensor is at its limit | 0.5 s |
| MATLAB goes quiet | 0.5 s |
| The arm leaves its range | A few degrees past either end |
| The arm falls behind during a sweep | 20° |
| The controller asks for too much during a pickup | 8 V |
| The program hangs | About 0.1 s |

Ctrl+C in MATLAB also stops the motor.

## Bench tests

Upload `arduino/motorarm_bench/motorarm_bench.ino` from the Arduino IDE. Then set your measured supply voltages and weights in `matlab/motorarm_config.m`. Connect from the project folder:

```matlab
addpath(genpath('matlab'))

cfg  = motorarm_config();
nano = connect_nano(cfg);
```

Move my recordings out of `data/real` first, along with `manifest.csv` and `conditions.csv`. `record_test` starts new ones and lists each test as you go:

| Setup | Command | Gives |
|---|---|---|
| Arm off | `record_test(nano, cfg, "noload")` | $b$ |
| Arm off | `record_test(nano, cfg, "step")` | $J_r$ |
| Arm on | `record_test(nano, cfg, "stall")` | First estimate of $R_0$ |
| Arm on, 0, 21.6 and 38.0 g bolted on | `record_test(nano, cfg, "sweep 60 100 2", Bolted=0.0216)`, then again at 120 | $R_0$, $K$, $V_b$, $T_c$, $\mu$ |
| Arm on, other weights | `record_test(nano, cfg, "sweep 90 100 2", Bolted=0.0325, Use="check")` | The error on unseen weights |
| Arm on | `record_test(nano, cfg, "warm 900")` | $R_{th}$, $C_{th}$ |

The sweep numbers are the speed in °/s, the feedback gain in %, and the number of lifts. Only the last lift is kept. Keep at least two weights marked `check`, because they give you an honest error.

Run `main_motorarm.m` with `DATA = "real"` to fit your motor.

## Pickups

Put a stand back in, set the weight on it, and send the Nano the fitted model:

```matlab
fit = load('data/fit_real.mat');

send_model(nano, cfg, fit.motor, cfg.weight.bolted)
record_swing(nano, cfg, "selfcorrect", "data/real/swings/my_first_pickup")
```

The third argument picks the controller:

| Name | Controller |
|---|---|
| `"ignore"` | No correction |
| `"ir"` | Plain IR compensation |
| `"reflex"` | Mine, assuming a cold motor |
| `"selfcorrect"` | Mine, measuring its resistance on every press |
| `"learn"` | The same, and learning from one lift to the next |

`selfcorrect` compares each reading with `cfg.bench.press_ohms`, so set that to what your motor reads when it is cold.

## File guide

| Folder | What is in it |
|---|---|
| `arduino/motorarm_bench/` | The Nano's code: bench tests, safety limits, controller and learning |
| `matlab/model/` | The model's equations, one function per term |
| `matlab/bench/` | Recording from the Nano, fitting the motor, scoring and weighing |
| `matlab/reflex/` | The controller, as simulated |
| `matlab/twin/` | The Kalman filter. Simulation only |
| `matlab/simulation/` | The simulated arm. `hidden_motor.m` is an invented motor, and `fitted_rig.m` uses the real one's values |
| `matlab/results/` | One file per graph |
| `data/real/` | Bench tests, listed in `manifest.csv` |
| `data/real/repeats/` | The repeated lifts that tracked down the loose hub |
| `data/real/swings/` | Pickups. `NOTES.md` describes each folder, including the runs that failed |
| `cad/` | The CAD model of the arm |

## The original simulated results

**Everything in this section is simulated.** I built the whole analysis before running the real arm, using an invented motor whose parameters the model never saw. It included effects the model leaves out: inductance, gear ripple, extra friction near zero speed, supply sag and sensor error.

| | Simulated | Real |
|---|---|---|
| Current error on unseen weights | 4.5% of peak | 7.3% |
| Voltage error on unseen weights | 2.4% of peak | 3.0% |
| Speed lost at the pickup, 90°/s | 32% with 46 g | 37% with 43.6 g |
| Recovery | 54 ms, to within 5% | 58 ms, to within 10% |

The simulation was too kind, but not by much. What it missed entirely was the driver's dead zone, the loose hub, and a hook that takes 5° to pick up its load.

![Simulated pickup and drop-off of 46 g with three controllers](figures/7_current_only.png)

It was useful for finding out which errors matter. In simulation, a motor constant that is 3% too high gives a 4.7% error in speed, while friction that is 25% off gives at most 2.3%:

![Simulated effect of errors in the fitted motor](figures/4_stress_test.png)

The effect of the motor constant grows steadily in both directions, while resistance and friction barely matter up to 10% off:

<img src="figures/extra/sim_sensitivity.png" width="420" alt="Simulated speed error against error in the motor constant, resistance and friction">

The stress test used the [Kalman filter](controller.md#the-kalman-filter-simulation-only). The rest of the simulated graphs are at [the end of the README](../README.md#more-graphs).
