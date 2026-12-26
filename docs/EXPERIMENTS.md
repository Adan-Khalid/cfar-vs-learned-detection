# Experiments

One entry per step of `run_all`, with its settings, seed and results, then a log of the runs. Every step sets its seed with `rng(seed, 'twister')` from its JSON file, so a rerun gives the same numbers. Numbers come from the file named beside them; the full tables are in `reports/<step>/` and the reading of them is in [06_results.md](06_results.md).

The quick mode runs the same code with fewer trials (written to `reports/quick/`, not kept in git) to check that everything runs; only full-mode numbers are reported.

## design: design calculations

- **Code and settings:** `design/design_calculations.m`, problem statement in [02_design.md](02_design.md). No random numbers.
- **Result:** 1-D window of 24 training cells (CA-CFAR loss 0.86 dB) and 2 guard cells (leakage $-30.9$ dB); 2-D window of 248 training cells with 120 per GO/SO half and OS rank 186; network of 9,457 parameters with a receptive field of 21 cells (`reports/design/design_table.csv`).
- **Checks:** 3 of 3 pass: the 1-D training cells, the guard cells and the 2-D window size agree with `config/detectors.json` (`reports/design/checks.csv`).

## e01_theory: CFAR detectors in Gaussian noise against the closed forms

- **Settings:** `config/theory.json`, seed 2027. Design rates $10^{-2}$, $10^{-3}$ and $10^{-4}$; 10 million cells per rate; 20,000 targets per Pd point (SNR 0 to 25 dB); 200,000 trials per ROC point; 100,000 targets for the CFAR-loss check.
- **Windows:** 1-D, 24 cells; 2-D, 248 cells; 1 and 8 looks.
- **Results** (`reports/e01_theory/checks.csv`), 6 of 6 checks pass:

| Check | Values | Outside 95 % (allowed) | Outside family-wise 99.9 % |
| --- | --- | --- | --- |
| Pfa on independent cells | 48 | 2 (8) | 0 |
| Pfa of the detector code on profiles and maps | 48 | 6 (8) | 0 |
| Pd against SNR | 520 | 17 (43) | 0 |
| Pd at the SNR theory needs for 0.9 | 8 | 1 (3) | 0 |

  The 12 threshold factors recomputed by the package agree with the design table to a relative $9.4 \times 10^{-13}$, and the 5 CFAR losses to $7.1 \times 10^{-6}$ dB (`design_agreement.csv`). The overdispersion of counts between independent maps was 1.00 to 1.12 (`pfa_checks.csv`).

## e02_clutter: K and Weibull generators against the closed-form tails

- **Settings:** `config/clutter.json`, seed 2028. Three K shapes (0.5, 1, 5) and three Weibull shapes (0.8, 1.4, 2.0), 10 million draws each, tail read at 0.5 to 20 times the mean.
- **Results** (`reports/e02_clutter/checks.csv`), 2 of 2 checks pass: 36 tail values with 4 outside their 95 % interval (7 allowed) and none outside the family-wise interval; every mean intensity within 2.4 standard errors of 1 (`means.csv`).

## e03_edges: clutter edges, close targets and the ends of the array

- **Settings:** `config/edges.json`, seed 2030. 1-D window of 24 cells. Clutter edge: Gaussian clutter at CNR 10 and 20 dB, offsets $-20$ to $+20$ cells, 1 million profiles and 20,000 Swerling 1 targets (SINR 20 dB) per offset. Close targets: 0 to 4 interferers of the target's SNR in random training cells, and one on each side, 10,000 trials per SNR. Array ends: noise only, 1 million profiles (2 million ends) per option.
- **Results**, 4 of 4 checks pass (`reports/e03_edges/checks.csv`):
  - Largest false-alarm rate at a 20 dB edge: CA $9.5 \times 10^{-3}$, GO $7.1 \times 10^{-4}$, SO 0.86, OS $1.5 \times 10^{-2}$ (`edge_pfa.csv`).
  - Extra SNR for Pd 0.5 with one interferer: CA 3.57 dB, GO 8.43 dB, SO 0.72 dB, OS 0.45 dB; with one on each side: SO 6.37 dB, OS 0.95 dB, CA and GO never reach Pd 0.5 below 40 dB (`masking_summary.csv`).
  - Reflected windows raise the rate at the first cells to $3.6 \times 10^{-4}$ (CA), $7.0 \times 10^{-4}$ (GO) and $6.4 \times 10^{-4}$ (OS); wrapped and truncated windows hold $10^{-4}$ (`array_ends.csv`). This settled the edge handling (DECISIONS D8).

## e04_drift: false-alarm drift and matched detection in K and Weibull clutter

- **Settings:** `config/clutter.json`, seed 2029 (the file's seed plus one). Profiles of 256 cells fully in clutter, CNR 20 dB, 24 training cells, wrapped windows. K shapes 0.5, 1, 2, 5 and 20 with texture per cell and per block of 16 cells; Weibull shapes 0.6, 0.8, 1.0, 1.4 and 2.0. 10,000,128 cells per condition; 4,000 Swerling 1 targets per SCNR level from 0 to 44 dB.
- **Results**, 2 of 2 checks pass (`reports/e04_drift/checks.csv`): every detector holds $10^{-4}$ in Gaussian clutter; the largest rise is OS in Weibull clutter of shape 0.6, 867 times the design rate.
  - False-alarm rate as designed, K $\nu = 0.5$ with texture per cell: $1.2 \times 10^{-2}$ (GO) to $2.6 \times 10^{-2}$ (OS); Weibull $c = 0.6$: $2.8 \times 10^{-2}$ (GO) to $8.7 \times 10^{-2}$ (OS) (`drift.csv`).
  - SCNR for Pd 0.9 at a matched rate: 20.54 to 20.99 dB in Gaussian clutter, 27.99 to 29.21 dB in K clutter with $\nu = 0.5$, 36.76 to 37.73 dB in Weibull clutter with $c = 0.6$ (`matched_summary.csv`).
  - K clutter with $\nu = 0.5$ and Weibull clutter with $c = 1$ have the same intensity distribution (LEARNING section 9), and their false-alarm rates agree to within counting error for all four detectors.

## e06_train: the simulation-study networks

- **Settings:** `config/learned.json`, seed 2031 for training, seed + 1 for validation, seed + 2 for calibration. One-look 64 x 64 maps drawn on the fly: 8,000 maps per epoch, batch 32, 15 epochs, learning rate $10^{-3}$, positive weight 50, early stop after 4 epochs without a better validation loss. Threshold for $10^{-4}$ set on 3,000 maps drawn like the training scenes.
- **Results** (`reports/e06_train/networks.csv`, `<name>_training.csv`), 7 of 7 checks pass (`checks.csv`):

| Network | Seed | Difference from `cnn_sim` | Best epoch | Minutes | Threshold (logit) |
| --- | --- | --- | --- | --- | --- |
| `cnn_sim` | 2031 | the reference (input: log power minus the map's median; clutter: none, K, Weibull; targets up to 25 dB) | 14 of 15 | 6.96 | 2.82 |
| `cnn_sim_konly` | 2031 | no Weibull clutter in training | 15 of 15 | 6.48 | 3.03 |
| `cnn_sim_logcfar` | 2031 | input: log of power over the CA-CFAR background | 14 of 15 | 7.28 | 3.04 |
| `cnn_sim_strong` | 2031 | training targets up to 40 dB | 14 of 15 | 7.03 | 2.38 |
| `cnn_sim_run2` | 2041 | seed only | 15 of 15 | 6.38 | 2.61 |
| `cnn_sim_run3` | 2051 | seed only | 15 of 15 | 6.38 | 2.82 |

  Each network has 9,457 parameters, as the design gives. The validation loss of `cnn_sim` fell from 0.0965 after the first epoch to 0.0818 at its best (`cnn_sim_training.csv`). The first three networks were also trained in the first version of this study; their thresholds came out the same.

  Seeds: each run trains from its seed, validates from seed + 1 and calibrates from seed + 2. For `cnn_sim_run2` these are 2041 to 2043, which are also the seeds of three test conditions in e07 (Weibull $c$ = 0.6, 0.8 and 1.0). The two programs read the random numbers in a different order, one map at a time in training and 50 maps at a time in the test, so no map is shared. The next version should still use seeds that do not meet.

## e07_compare_sim: CFAR against the networks in 14 simulated conditions

- **Settings:** `config/compare_sim.json`, seed 2033 plus the condition's number. One-look 64 x 64 maps, scored on the interior (10 cells from every side), CNR 20 dB. 5 million target-free cells per condition for false alarms and the matched thresholds; 4,000 Swerling 1 targets per SINR level from 0 to 40 dB in 2 dB steps, at 4 target cells per map. Bootstrap: 1,000 draws of whole maps, shared by all detectors. The 2-D CFAR window has 248 training cells, the window along Doppler 24. Shared calibration: the 3,000 calibration maps of `cnn_sim`. Conditions: noise, K $\nu$ = 0.5, 1, 2, 5, 20 (texture per cell), K $\nu = 1$ with texture per range cell, Weibull $c$ = 0.6, 0.8, 1.0, 1.4, 2.0, a range edge and a Doppler band. Example maps: seed 2300.
- **Results**, 5 of 5 checks pass (`reports/e07_compare_sim/checks.csv`): in noise the CFAR detectors with a closed form hold the design rate (5 values, none outside 95 %) and follow the closed-form Pd (105 values, 6 outside 95 %, 13 allowed).
  - Worst false-alarm rate over the 14 conditions with the shared calibration, as a multiple of the design rate: CA 30.4, GO 28.3, SO 0.0740, OS 53.7, CA along Doppler 12.9, log-t 15.8, `cnn_sim` 2.54, `cnn_sim_run2` 1.80, `cnn_sim_run3` 3.90 (`shared_calibration.csv`).
  - The same as designed: CFAR up to 851 (OS, Weibull $c = 0.6$), log-t up to 133, `cnn_sim_konly` 11.1, `cnn_sim_logcfar` 3.60, `cnn_sim_strong` 3.71 (`compare_summary.csv`).
  - SINR for Pd 0.9 in noise with the shared calibration: CA 26.2 dB, log-t 23.5 dB, SO 39.1 dB, `cnn_sim` 21.4 dB (`shared_calibration.csv`).
  - SINR for Pd 0.9 at a matched rate, CA minus `cnn_sim` with 95 % interval: $-3.1$ dB ($-3.6$ to $-2.6$) in Weibull $c = 0.6$, $+2.5$ dB (2.0 to 3.0) with K texture per range cell. CA along Doppler minus `cnn_sim`: $-1.7$ dB ($-2.2$ to $-1.3$) with K texture per range cell, $+10.8$ dB (10.3 to 11.2) in the Doppler band (`compare_summary.csv`).
  - Input-variant rule (DECISIONS D13): `cnn_sim_logcfar` needed less SINR in 12 of 14 conditions, but its worst as-designed rate was 3.60 times the design against 2.54 times for `cnn_sim`, so it is not kept (`input_variant_rule.csv`, `input_variant_decision.csv`).

This is the second version of e06 and e07. The first (run at 9230671, results in the history of `reports/`) had four CFAR detectors with thresholds from noise theory only, three networks, 1,000 targets per level and no intervals. DECISIONS D22 lists the changes; the settings of the second version were committed before it ran at full size.

## e11_visuals: README pictures from e07

- **Settings:** none of its own; reads `reports/e07_compare_sim/` and `reports/e06_train/`. The network shown is the one D13 keeps (`cnn_sim`).
- **Results**, 2 of 2 checks pass (`reports/e11_visuals/checks.csv`): `hero.png`, `clutter_curves.png` and the 1280 x 640 `social-preview.png` (the example map in Weibull clutter as a surface, power below 16 dB drawn at 16 dB, with its eight true targets circled), copied to `assets/`, and `scene_counts.csv` with the counts of every detector on the two example maps.

## Still to run: the recordings steps

These steps need the recordings archive (DECISIONS D21); `e06_train_radar`, e08, e10 and `e11_visuals_recordings` also need the Deep Learning Toolbox. Their settings and seeds are fixed in the config files below; results are added here after the run.

| Step | Settings | Seeds |
| --- | --- | --- |
| `e05_noise` | `config/recordings.json` and `radar.json`: tuning days only, every 30th frame | simulated noise for the correlation check: 1 |
| `e06_train_radar` | `config/learned.json`: the two measured-format networks, 15 epochs, patience 4, noise floor from e05 | training: 2032; validation: seed + 1; calibration: seed + 2 |
| `e08_recordings` | `config/recordings.json`: tuning days every third frame, test days every frame | bootstrap: 2034 |
| `e09_recordings_checks` | equal stray rates 0.5 to 10 per frame; 60 measured beside 60 simulated maps | bootstrap: 2034; simulated maps: 7 |
| `e10_timing` | 200 frames of recording 2019_04_30_mlms000, one CPU thread | none |
| `e11_visuals_recordings` | figures with the measured results, the animation and a second repository picture | none |

The measured-format network of the summary tables is chosen on the tuning days (D14). An earlier Python version already scored these recordings in November 2026, test days included (D15).

## Run log

All runs in MATLAB Online, release R2026b, from the files of one commit.

| Date | Commit | Mode | Result |
| --- | --- | --- | --- |
| 2026-12-20 | 8a37cdb | quick | Every step passed except one unit test: the GIF frame-size check compared `imfinfo`'s `uint16` sizes with doubles. Fixed in 44994df. |
| 2026-12-20 | e97612a | quick, then full | Quick: every step passed. Full: design and e01 to e04 passed (results committed in 7af5db3). The recordings download stopped: the archive link was out of its download quota and served a 2,040-byte web page with HTTP status 200, which the size check caught. e05 to e11 did not run. Since 353e9ec the download checks that the file starts like a zip archive, deletes a web page and says the quota is used up. |
| 2026-12-23 | 7af5db3 | quick, then full (two tries) | Both full runs stopped at the recordings download: the link served its "quota exceeded" page, which the fetch detected and deleted. Design and e01 to e04 came back from the MATLAB Drive copies as CACHED; the tests passed (57 of 58, the recordings test not run). This led to D21. |
| 2026-12-24 | 9230671 | full | The simulation study. tests (58 of 59 passed, the recordings test not run), e01 to e04 (the same numbers as on 20 Dec, byte for byte), `e06_train` (20.6 min), `e07_compare_sim` and `e11_visuals` passed; the recordings steps were skipped (D21). The MATLAB Online session stopped twice while the laptop slept, and `run_all('full')` carried on from the MATLAB Drive copies. e07's 14 conditions had finished before the second stop; the next run reused them because their key holds the same code checksum (`cfardet.report.partKey`), then wrote the tables and figures in 18 s. The e01 to e04 figures of this run came from its MATLAB Drive copies: the restarted run unzipped a fresh folder that already held the committed reports, and `cfardet.report.restoreCopies` keeps files that are already there, so the results zip carried the older pictures (every CSV was identical). |
| 2026-12-24 | 8004f75 | full, then quick | The second version of the simulation study (D22). Full: tests (61 of 62 passed, the recordings test not run), e01 to e04 (the same numbers as before, byte for byte), `e06_train` (six networks, 41.5 min), `e07_compare_sim` (27.9 min) and `e11_visuals` passed; the recordings steps were skipped (D21). The MATLAB Online session ended once, during e03, and `run_all('full')` carried on from the MATLAB Drive copies (`reports/progress_log.csv`, 19:31). This time the folder held no committed reports, so every figure is from this run. Quick: every step passed. |
| 2026-12-26 | b3f09a5 with the new preview code | `e11_visuals` only | The repository picture was redrawn from the committed tables by calling `e11_visuals('full', 'sim')` on its own, so `summary.csv` and `progress_log.csv` are still those of 24 Dec. `checks.csv` and `scene_counts.csv` came out byte for byte the same and `hero.png` pixel for pixel; `clutter_curves.png` came out one pixel wider, and the earlier file was kept. |
