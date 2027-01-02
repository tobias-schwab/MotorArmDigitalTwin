# Real swings without the encoder, December 31, 2026

21.6 g bolted to the arm, longer hub screw, 75 degree stand, 90 degrees per second.
The encoder is recorded but never used by the controller.

| Folder | What it is |
|---|---|
| `bare_arm` | First swing, nothing on the arm, before the driver fix |
| `pilot_before_fix` | First real pickup. It lost track of its angle while lowering and was stopped by the safety limit. This run is what showed the driver's extra voltage follows the voltage, not the current |
| `pickup_44g_75deg` | 43.6 g: 10 plain IR, 10 current only, 5 with no correction |
| `pickup_60g_75deg` | 60.3 g: 5 plain IR, 5 current only |
| `pickup_44g_speeds` | 43.6 g, current only, 5 runs each at 30, 45, 60, 75, 105 and 120 degrees per second, in random order |
| `pickup_44g_45deg` | 43.6 g, current only, 10 runs, 45 degree stand. Tape was added so the pickup didn't rub, and the weight came on 4 degrees later than expected, so the stand probably sits near 49 degrees |
| `pickup_44g_105deg` | 43.6 g, current only, 10 runs, 105 degree stand. The hook brushes the weight near 106.5 degrees before taking it at 110.5 |
| `heating_test` | 43.6 g, 75 degree stand: 5 cold pickups, 15 minutes pressing on the lower stop at 2.5 V, then 5 hot pickups. `warming.csv` is the winding temperature worked out from its resistance |
| `self_correction` | 43.6 g, 75 degree stand: 5 cold runs of each controller, 10 minutes pressing at 2.5 V, then 6 hot runs of each, taking turns. `selfcorrect` reads the winding's resistance at every press |
| `learning` | January 1, 2027. 43.6 g, 75 degree stand, at 90, 120, 150 and 180 degrees per second: 3 normal swings, then 6 that learn from each other. The learning uses the motor's voltage and current, not the encoder |
| `blind_test` | January 1, 2027. Three weights Tobias built and weighed without saying what they were. `answers.csv` was written by the arm before he gave the real weights, which are in `results.csv` |
| `top_speed` | 43.6 g at 210 degrees per second, 3 swings. Video: IMG_5703.mov |
| `video` | January 1, 2027, late evening. 43.6 g, 75 degree stand, 90 degrees per second: 3 with no correction and 2 self-correcting, for the side-by-side video. It shows `ignore_03` (IMG_5720) and `selfcorrect_02` (IMG_5722). The uncorrected runs stalled near 84 degrees, against 90.4 the evening before. The reason is not known |
| `no_power_ignore_these` | The 12 V was not plugged in |

`ignore` = no correction, `ir` = plain IR compensation, `reflex` = current only,
with the fitted model.

`predicted_before_testing.csv` was written before the runs in the two pickup
folders. It uses the simulated arm's true speed. `show_real_swings.m` compares
real and simulated swings through the same encoder counts, which is fairer and
gives slightly smaller predicted dips.

`predicted_speeds.csv` was written before the runs in `pickup_44g_speeds`, and the
model was not changed in between. The runs at 90 degrees per second were recorded
before that file, so they are not a blind check. `show_speed_test.m` compares them.

`predicted_stands.csv` was written before any run on the 45 and 105 degree stands. It
holds the first model (bench tests only) and the improved one (also learned from the
75 degree stand). Scoring was changed after those runs to ignore a brief touch before
the real pickup. The simulated numbers did not change.

`predicted_hot.csv` was written before the heating test. It gives the effect of a
warmer winding on the controller, for several temperatures. The temperature reached
was higher than the one guessed beforehand (about 12 C, not 8 C). The first reading of
each pressing block was dropped, because the current was still building.

`predicted_selfcorrect.csv` was written before the self-correction test. The last hot run
of the old controller (`hot/reflex_06.csv`) carried the weight almost at full speed, unlike
the other five. The reason is not known, and it is kept in the averages.

`predicted_learning.csv` was written before the learning runs. 210 degrees per second was
predicted but not run: one swing at 180 already peaked at 406 mA, close to the current
sensor's limit of about 430. At 180 the learned push reached its 2 V cap.

Blind test: the result is the first round, three weights, off by 0.7 g on average and 1.7 g at
worst. Weight 1 was lifted six more times afterward (`weight_1_repeat`) and read 50.5 g. That was
no longer blind, so it is only a footnote.
