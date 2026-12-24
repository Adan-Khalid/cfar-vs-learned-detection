# 5. Verification

Verification runs in the same order as the build: known truth first, then measured data. Every check writes its result to a CSV under `reports/`, and every step ends with a `checks.csv` that says PASS or FAIL per check, with the rule beside it. The outcome of each check is given below; the measured results themselves are in [06_results.md](06_results.md).

## Unit tests (`tests/`, `matlab.unittest`)

`runTestSuite('base')` runs every test that needs only base MATLAB; `runTestSuite('all')` adds the tests tagged `DeepLearning`, `Recordings` or `Slow`. CI runs the base set on every push.

| Class | What it proves |
| --- | --- |
| `TestTheory` | The CA threshold factor has its closed form; every threshold factor gives back the design Pfa; the GO, SO and OS closed forms agree with numerical integration; CA with 8 looks agrees with integration; P_GO + P_SO is twice the one-sided rate; the OS product form holds; Swerling 1 Pd is the Pfa at a scaled threshold; the ideal detector needs 11.75 dB (Swerling 0) and the closed-form SNR (Swerling 1) for Pd 0.9 at Pfa 1e-4, and CA-CFAR with 16 cells loses 1.33 dB; CFAR loss falls as the window grows; the noncentral chi-square tail reduces to the central one; the 8-look factors solve. |
| `TestClutter` | Gamma draws have the right mean and variance; clutter has unit power; the K tail at infinite shape (and nearly so at shape 400) and the Weibull tail at shape 2 reduce to the exponential tail; K clutter of small shape and Weibull clutter of shape 0.8 have heavier tails; block texture is shared inside each block. |
| `TestSim` | Noise power is one per look; a target lands in its cell; target power is set against its own cell's background on both sides of a clutter edge; clutter regions are where they are asked to be; the CA cell ratio has its known mean N / (N - 1). |
| `TestDetect` | Window and half sizes; `cfar1d` (wrap and reflect edges) and `cfar2d` (both GO/SO splits) agree with a direct loop over every cell for all four methods; truncate edges use only cells that exist and still give finite, larger thresholds at the corners; the `cells` option computes only where asked; local maxima are found. The log-t statistic agrees with a direct loop over every cell and does not change when the Weibull shape or level of the map changes. |
| `TestEval` | Clopper-Pearson edges at 0 and n events; intervals hold the estimate; the p-value and the intervals agree; the level search interpolates; the family rule fails a value far outside and lets a small family keep its chance misses. Bootstrap draws of a detector and its copy are identical (paired), centre on the level built into the data, and are NaN for a detector that never reaches the target. |
| `TestReport` | Settings lists come back as rows; the run checksum follows file content; GIFs keep every frame; the checks table sums up. |
| `TestData` | A complex tone at a known range and speed bin, on all 8 channels, peaks in the right cell of the range-Doppler map with the expected power. |
| `TestRecordings` | A label track moving away at 2 m/s gives 2 m/s wherever its window is full enough; a jump in the labels and a doubled label give no speed; matching respects the range gate, the speed tolerance and the Doppler wrap, and a label without a speed is matched on range alone; only moving road users in range and azimuth are scored; the chip-style margin finds a strong cell; found, stray counts, the stray-rate threshold and the bootstrap interval come out as worked by hand on a small made-up result; the calibrated threshold leaves exactly the target share above it and refuses too few cells. |
| `TestLearn` (`DeepLearning`) | The network has 9,457 parameters and keeps the size of 64 x 64 and 128 x 255 maps; scores have the shape of the maps; training stopped after two epochs and continued to three gives the same first two epochs, and the saved state stays small. |
| `TestRecordingsData` (`Recordings`) | One recording unpacks and reads: 128 x 255 positive power maps, frame numbers in order, label files with the six expected columns. |

## Known truth: Monte Carlo against theory

Each check compares a measured rate with the rate theory gives, using exact binomial intervals. When every cell of a profile or map is counted, neighbouring cells share training cells, so their false alarms are slightly correlated and the count varies more than a binomial count would. The profiles and maps themselves are independent, so e01 measures that extra variance between them and uses the effective number of independent trials (trials divided by the measured overdispersion, never less than 1) for the interval. A family of rates passes when no more of them fall outside their 95 % interval than chance allows, and none falls outside the family-wise 99.9 % interval ([section 1.8](01_theory.md#18-measuring-a-rate), `cfardet.eval.familyPass`).

| Step | Checks | Result files |
| --- | --- | --- |
| `design` | The design table gives the window sizes in `config/detectors.json` | `reports/design/` |
| `e01_theory` | Pfa on independent cells and Pfa of the detector code (1-D, 24 cells; 2-D, 248 cells; 1 and 8 looks; Pfa 1e-2 to 1e-4); Pd against SNR for Swerling 0 and 1; ROC points; Pd at the SNR theory needs for Pd 0.9 (the CFAR loss check); threshold factors and losses recomputed from the package agree with the design table | `reports/e01_theory/` |
| `e02_clutter` | K and Weibull generator tails against the closed-form tails at several thresholds, and mean intensity 1 | `reports/e02_clutter/` |
| `e03_edges` | Design Pfa away from a clutter edge, Pd away from the edge, Pd with no interfering target, design Pfa at the array ends for wrap and truncate edges | `reports/e03_edges/` |
| `e04_drift` | Design Pfa held in Gaussian clutter by every detector; the largest false-alarm rise in K and Weibull clutter is reported, since the drift is the result being measured | `reports/e04_drift/` |

`run_all('quick')` runs the design, the base tests and e01 to e04 with fewer trials (written to `reports/quick/`), which checks that everything runs and agrees with theory at a coarser resolution, and then predicts the length of the full run on the same computer. `run_all('full')` gives the numbers used in the results.

### Outcome of the full run

Every known-truth check passed. The family checks, from each step's `checks.csv` (allowed: the 99.9 % point of Binomial($n$, 0.05); the family-wise interval allows none outside):

| Step | Check | Values | Outside 95 % (allowed) | Outside family-wise 99.9 % | Largest $\lvert z \rvert$ |
| --- | --- | --- | --- | --- | --- |
| `e01_theory` | Pfa on independent cells | 48 | 2 (8) | 0 | 2.14 |
| `e01_theory` | Pfa of the detector code on profiles and maps | 48 | 6 (8) | 0 | 2.44 |
| `e01_theory` | Pd against SNR | 520 | 17 (43) | 0 | 3.49 |
| `e01_theory` | Pd at the SNR theory needs for 0.9 | 8 | 1 (3) | 0 | 2.16 |
| `e02_clutter` | Clutter tails against the closed forms | 36 | 4 (7) | 0 | 2.37 |
| `e03_edges` | Design Pfa away from the clutter edge | 104 | 6 (13) | 0 | 2.70 |
| `e03_edges` | Pd away from the clutter edge | 104 | 7 (13) | 0 | 2.76 |
| `e03_edges` | Pd without interferers | 84 | 0 (11) | 0 | 1.76 |
| `e03_edges` | Design Pfa near the array ends, wrap and truncate | 128 | 4 (15) | 0 | 2.90 |
| `e04_drift` | Design Pfa in Gaussian clutter | 4 | 0 (2) | 0 | 0.76 |

The other checks:

| Step | Check | Result |
| --- | --- | --- |
| `design` | The 1-D training cells, the guard cells and the 2-D window size in `config/detectors.json` follow from the calculations | 24, 2 and 248 cells: all agree |
| `e01_theory` | The 12 threshold factors of the package agree with the design table (separate code) | largest relative difference $9.4 \times 10^{-13}$ (limit $10^{-6}$) |
| `e01_theory` | The 5 CFAR losses agree with the design table | largest difference $7.1 \times 10^{-6}$ dB (limit 0.01 dB) |
| `e02_clutter` | Every mean clutter intensity is 1 | within 2.4 standard errors (limit 5) |
| `e04_drift` | Largest false-alarm rise in clutter (reported, not a pass condition) | 867 times the design rate, OS in Weibull clutter of shape 0.6 |

The largest deviation, $\lvert z \rvert = 3.49$ in the Pd family of e01 (SO-CFAR, 2-D window, Swerling 0 at 9 dB: 8,356 of 20,000 detected against 0.406 expected, `pd_curves.csv`), has a p-value of $5.0 \times 10^{-4}$. With 520 values the family-wise limit is $0.001/520 = 1.9 \times 10^{-6}$ (about $\lvert z \rvert = 4.8$), so it is a chance miss of the size a family this large produces.

## Networks on simulated maps

These steps need the Deep Learning Toolbox but not the recordings.

| Step | Checks | Result files |
| --- | --- | --- |
| `e06_train` | Each simulation-study network trained and calibrated; the parameter count equals the design (9,457) | `reports/e06_train/`, `models/` |
| `e07_compare_sim` | In noise, every CFAR detector holds the design Pfa and follows the closed-form Pd (family rule), on the same 2-D maps the networks see; the reference network's threshold is found again on the shared calibration maps; all six networks compared on every condition; the input-variant rule (DECISIONS D13) applied. The networks' own rates are measured, not checked | `reports/e07_compare_sim/` |
| `e11_visuals` | The hero figure, the clutter curves and the repository picture written, the picture 1280 x 640 | `reports/e11_visuals/`, `assets/` |

### Outcome of the full run

Every check passed (`reports/e06_train/checks.csv`, `reports/e07_compare_sim/checks.csv`, `reports/e11_visuals/checks.csv`):

| Step | Check | Result |
| --- | --- | --- |
| `e06_train` | All six simulation-study networks trained and calibrated | best epoch 14 or 15 of 15; thresholds 2.38 to 3.04 (logit) from 5,808,000 target-free cells each |
| `e06_train` | Parameters match the design | 9,457 per network |
| `e07_compare_sim` | CFAR false-alarm rate in noise equals the design (family rule) | 5 values, 0 outside 95 % (3 allowed), largest $\lvert z \rvert$ 0.98 |
| `e07_compare_sim` | CFAR Pd in noise follows the closed form (family rule) | 105 values, 6 outside 95 % (13 allowed), 0 outside the family-wise interval, largest $\lvert z \rvert$ 2.42 |
| `e07_compare_sim` | Shared calibration on the reference network's own maps | its threshold found again: 2.8244 (logit), as `e06_train` stored it |
| `e07_compare_sim` | Networks compared | 6 of the 6 named in `config/compare_sim.json` |
| `e07_compare_sim` | Input-variant rule applied | `cnn_sim_logcfar` needed less SINR in 12 of 14 conditions but had the higher worst false-alarm rate: not kept (DECISIONS D13) |
| `e11_visuals` | Pictures written; repository picture size | 3 files; 1280 x 640 |

The noise checks matter for the comparison: they show that the 2-D detectors, on the same 64 x 64 maps and interior cells the networks are scored on, behave exactly as their closed forms say, so the differences in clutter come from the clutter and not from the scoring code. The networks' rates have no closed form to check against; they are measured and reported in [06_results.md](06_results.md), section 6.6, with a note on the Monte Carlo spread of the SINR values.

## Measured data

The recordings have no known truth, so most numbers here are measurements, not pass checks. The checks that can fail are about the code and the bookkeeping.

| Step | Checks | Result files |
| --- | --- | --- |
| `e05_noise` | Tuning-day frames read. Reported: the cell power at the 99th percentile against Gamma(8) with the same median, and the range correlation of neighbouring cells, measured against simulated | `reports/e05_noise/` |
| `e06_train_radar` | Both measured-format networks trained and calibrated; the parameter count equals the design | `reports/e06_train_radar/`, `models/` |
| `e08_recordings` | Every recording processed; the matched thresholds, set on the tuning days, are found for every detector | `reports/e08_recordings/` |
| `e09_recordings_checks` | Counting only moving detections never finds more labels than counting any detection; every detector holds each equal stray rate on the test days. Reported: measured maps beside simulated ones (zero-Doppler ridge and noise tail) | `reports/e09_recordings_checks/` |
| `e10_timing` | Every detector timed on the same measured maps, one thread | `reports/e10_timing/` |
| `e11_visuals_recordings` | Every picture written, the animation under 8 MB, the repository picture 1280 x 640 | `reports/e11_visuals_recordings/`, `assets/` |

Thresholds are set on the tuning days (2019-04-09 and 2019-04-30) and then read on the test days (2019-05-09 and 2019-05-29), so the test-day numbers in `matched.csv` are held out. The equal-stray readings in e09 set each threshold on the test days themselves: they show the shape of the curves at equal stray rates and choose nothing.
