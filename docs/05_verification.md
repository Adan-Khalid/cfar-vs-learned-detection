# 5. Verification

Verification runs in the same order as the build: known truth first, then measured data. Every check writes its result to a CSV under `reports/`, and every step ends with a `checks.csv` that says PASS or FAIL per check, with the rule beside it. The numbers themselves are in [06_results.md](06_results.md) and in the files, not here.

## Unit tests (`tests/`, `matlab.unittest`)

`runTestSuite('base')` runs every test that needs only base MATLAB; `runTestSuite('all')` adds the tests tagged `DeepLearning`, `Recordings` or `Slow`. CI runs the base set on every push.

| Class | What it proves |
| --- | --- |
| `TestTheory` | The CA threshold factor has its closed form; every threshold factor gives back the design Pfa; the GO, SO and OS closed forms agree with numerical integration; CA with 8 looks agrees with integration; P_GO + P_SO is twice the one-sided rate; the OS product form holds; Swerling 1 Pd is the Pfa at a scaled threshold; the ideal detector needs 11.75 dB (Swerling 0) and the closed-form SNR (Swerling 1) for Pd 0.9 at Pfa 1e-4, and CA-CFAR with 16 cells loses 1.33 dB; CFAR loss falls as the window grows; the noncentral chi-square tail reduces to the central one; the 8-look factors solve. |
| `TestClutter` | Gamma draws have the right mean and variance; clutter has unit power; the K tail at infinite shape (and nearly so at shape 400) and the Weibull tail at shape 2 reduce to the exponential tail; K clutter of small shape and Weibull clutter of shape 0.8 have heavier tails; block texture is shared inside each block. |
| `TestSim` | Noise power is one per look; a target lands in its cell; target power is set against its own cell's background on both sides of a clutter edge; clutter regions are where they are asked to be; the CA cell ratio has its known mean N / (N - 1). |
| `TestDetect` | Window and half sizes; `cfar1d` (wrap and reflect edges) and `cfar2d` (both GO/SO splits) agree with a direct loop over every cell for all four methods; truncate edges use only cells that exist and still give finite, larger thresholds at the corners; the `cells` option computes only where asked; local maxima are found. |
| `TestEval` | Clopper-Pearson edges at 0 and n events; intervals hold the estimate; the p-value and the intervals agree; the level search interpolates; the family rule fails a value far outside and lets a small family keep its chance misses. |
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

## Measured data

The recordings have no known truth, so most numbers here are measurements, not pass checks. The checks that can fail are about the code and the bookkeeping.

| Step | Checks | Result files |
| --- | --- | --- |
| `e05_noise` | Tuning-day frames read. Reported: the cell power at the 99th percentile against Gamma(8) with the same median, and the range correlation of neighbouring cells, measured against simulated | `reports/e05_noise/` |
| `e06_train` | Every network trained and calibrated; the parameter count equals the design | `reports/e06_train/`, `models/` |
| `e07_compare_sim` | In noise, every CFAR detector holds the design Pfa and follows the closed-form Pd (family rule); the networks are compared on every condition (reported) | `reports/e07_compare_sim/` |
| `e08_recordings` | Every recording processed; the matched thresholds, set on the tuning days, are found for every detector | `reports/e08_recordings/` |
| `e09_recordings_checks` | Counting only moving detections never finds more labels than counting any detection; every detector holds each equal stray rate on the test days. Reported: measured maps beside simulated ones (zero-Doppler ridge and noise tail) | `reports/e09_recordings_checks/` |
| `e10_timing` | Every detector timed on the same measured maps, one thread | `reports/e10_timing/` |
| `e11_visuals` | Every picture written, the animation under 8 MB, the repository picture 1280 x 640 | `reports/e11_visuals/`, `assets/` |

Thresholds are set on the tuning days (2019-04-09 and 2019-04-30) and then read on the test days (2019-05-09 and 2019-05-29), so the test-day numbers in `matched.csv` are held out. The equal-stray readings in e09 set each threshold on the test days themselves: they show the shape of the curves at equal stray rates and choose nothing.
