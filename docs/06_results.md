# 6. Results

These are the results of the full run (MATLAB R2026b): the design calculations, the four CFAR detectors in Gaussian noise, the clutter generators, clutter edges and close targets, false-alarm drift in K and Weibull clutter, and six classic detectors against small networks on simulated maps. Every number is read from the file named beside it, and every figure is drawn by the step that computes its numbers. Settings and seeds are in [EXPERIMENTS.md](EXPERIMENTS.md); the checks that make each step pass or fail are in [05_verification.md](05_verification.md). The results on the measured recordings are not in this version: they follow in an update (section 6.7).

## 6.1 Design values

From `reports/design/design_table.csv`:

| Quantity | Value |
| --- | --- |
| Ideal detector, threshold for $P_{fa} = 10^{-4}$, one look | 9.21 x noise power (9.64 dB) |
| Ideal detector, threshold for $10^{-4}$, 8 looks | 2.87 x mean noise power of the sum |
| Ideal detector, SNR for $P_d = 0.9$, Swerling 1 | 19.37 dB |
| 1-D window: training cells, guard cells, OS rank | 24, 2 per side, 18 |
| 1-D threshold factors (CA, GO, SO, OS) | 11.23, 10.01, 15.33, 9.34 |
| 2-D window: training cells, cells per GO/SO half, OS rank | 248, 120, 186 |
| 2-D window extent each side | 2.23 m, 0.38 m/s |
| 2-D threshold factors, 8 looks (CA, GO, SO, OS) | 2.882, 2.835, 2.941, 2.392 |
| Leakage into the first training cell with 2 guard cells | $-30.9$ dB |
| Network: parameters, multiply-adds per cell, receptive field | 9,457, 9,376, 21 cells |

## 6.2 The four detectors in Gaussian noise (e01)

![Probability of detection against SNR for CA, GO, SO and OS-CFAR with 24 training cells, Swerling 0 and Swerling 1 targets, closed-form lines through Monte Carlo markers, with the ideal detector dashed](../reports/e01_theory/pd_curves.png)

*Pd against SNR at $P_{fa} = 10^{-4}$ with 24 training cells: closed-form lines, Monte Carlo markers (20,000 targets per point), and the detector that knows the noise level dashed. Source: `reports/e01_theory/pd_curves.csv`.*

Every measured rate agrees with its closed form under the family rule: false-alarm rates on independent cells and from the detector code on whole profiles and maps (96 values), 520 Pd values and 8 Pd values at the SNR theory gives for Pd 0.9 (`reports/e01_theory/checks.csv`). The ROC points at 10, 13 and 16 dB lie on the theory curves (`roc.png`, `roc.csv`).

**CFAR loss**, the extra SNR over the ideal detector for Pd 0.9 at $10^{-4}$ (`reports/e01_theory/cfar_loss.csv`):

| Training cells | Looks | Swerling | CA (dB) | GO (dB) | SO (dB) | OS (dB) |
| --- | --- | --- | --- | --- | --- | --- |
| 8 | 1 | 1 | 2.73 | 2.98 | 5.35 | 3.94 |
| 16 | 1 | 1 | 1.31 | 1.50 | 2.32 | 1.93 |
| 24 | 1 | 1 | 0.86 | 1.01 | 1.45 | 1.28 |
| 32 | 1 | 1 | 0.64 | 0.76 | 1.05 | 0.96 |
| 64 | 1 | 1 | 0.32 | 0.39 | 0.49 | 0.48 |
| 248 | 1 | 1 | 0.081 | 0.108 | 0.121 | 0.126 |
| 248 | 8 | 0 | 0.025 | 0.035 | 0.036 | 0.041 |

![CFAR loss in dB against the number of training cells from 8 to 256 for CA, GO, SO and OS-CFAR, Swerling 1, Pd 0.9, Pfa 1e-4](../reports/e01_theory/cfar_loss.png)

*CFAR loss against window size (Swerling 1). CA loses least at every size, and all four are below 0.5 dB from 64 cells on. Source: `cfar_loss.csv` and the closed forms of `cfardet.theory`.*

In noise CA loses least at every window size, and from 8 to 64 cells the order is CA, GO, OS, SO. With the 2-D window of 248 cells the four are within 0.05 dB of each other and of the ideal detector to within 0.13 dB, so on the maps the choice of detector is not decided by its loss in noise.

## 6.3 Clutter generators (e02)

![Probability that intensity exceeds t against t for K clutter of shape 0.5, 1 and 5 and Weibull clutter of shape 0.8, 1.4 and 2, closed-form lines and simulated markers](../reports/e02_clutter/clutter_tails.png)

*Tails of the simulated clutter (10 million draws per shape) against the closed forms. For Weibull shape 2 at $t = 20$ no draw exceeded the level (the closed form expects 0.02 of a draw), and the marker is drawn at half a count. Source: `reports/e02_clutter/tails.csv`.*

All 36 tail values agree with the closed forms (4 outside their 95 % interval, 7 allowed), and every mean intensity is within 2.4 standard errors of 1 (`reports/e02_clutter/checks.csv`, `means.csv`).

## 6.4 Clutter edges, close targets and the ends of the array (e03)

![Left: false-alarm rate of the cell under test across a 20 dB clutter edge for the four detectors; right: Pd of a Swerling 1 target at SINR 20 dB near the edge](../reports/e03_edges/clutter_edge.png)

*A 20 dB clutter edge at cell 0, 24 training cells. Left: false-alarm rate (1 million profiles per offset; the bottom row means none observed). Right: Pd of a target at SINR 20 dB over its own cell's background (20,000 per offset). Source: `reports/e03_edges/edge_pfa.csv`, `edge_pd.csv`.*

| Clutter-to-noise ratio | | CA | GO | SO | OS |
| --- | --- | --- | --- | --- | --- |
| 10 dB | largest false-alarm rate | $6.0 \times 10^{-3}$ | $7.2 \times 10^{-4}$ | 0.27 | $1.2 \times 10^{-2}$ |
| 10 dB | lowest Pd near the edge | 0.517 | 0.352 | 0.853 | 0.526 |
| 20 dB | largest false-alarm rate | $9.5 \times 10^{-3}$ | $7.1 \times 10^{-4}$ | 0.86 | $1.5 \times 10^{-2}$ |
| 20 dB | lowest Pd near the edge | 0.009 | 0.000 | 0.854 | 0.015 |

The false alarms come on the clutter side, where part of the window still lies in the weaker noise; the missed targets come on the noise side, where the window reaches into the clutter. GO keeps the largest rate within 7.2 times the design rate at both edges but misses the most targets on the weak side; SO is the reverse. Far from the edge every detector holds the design rate and the closed-form Pd (`checks.csv`).

![Pd against the SNR of every target with one interferer in the window (left) and one interferer on each side (right), dotted lines without interferers](../reports/e03_edges/masking.png)

*Masking by interferers of the same SNR as the target, 10,000 trials per point. With interferers, the Pd of CA and GO (and of SO with one interferer on each side) levels off below 0.7 instead of reaching 1, because the interferers' power rises with the target's. Source: `reports/e03_edges/masking_pd.csv`.*

Extra SNR needed for Pd 0.5 with interferers at random training cells ("not reached": Pd 0.5 is not reached below 40 dB) (`masking_summary.csv`):

| Interferers | CA (dB) | GO (dB) | SO (dB) | OS (dB) |
| --- | --- | --- | --- | --- |
| 1 | 3.57 | 8.43 | 0.72 | 0.45 |
| 2 | not reached | not reached | 2.58 | 0.84 |
| 3 | not reached | not reached | 6.09 | 1.28 |
| 4 | not reached | not reached | not reached | 1.94 |
| one on each side | not reached | not reached | 6.37 | 0.95 |

OS is the only one of the four that copes with several close targets; with 18 of 24 cells as its rank it has room for 6.

![False-alarm rate in the first 16 cells of a noise-only profile with wrapped, reflected and truncated windows](../reports/e03_edges/array_ends.png)

*The ends of the array, noise only, 2 million profile ends per cell; the bottom row means none observed. Source: `reports/e03_edges/array_ends.csv`.*

Wrapped and truncated windows hold the design rate at every cell near the end. The reflected window fails in two ways. At the first two cells the mirrored cells repeat the neighbours of the cell under test, so the estimate is noisier than its threshold factor assumes and the rate rises to $3.6 \times 10^{-4}$ (CA), $7.0 \times 10^{-4}$ (GO) and $6.4 \times 10^{-4}$ (OS). At cells 3 to 8 the mirror maps one of the training positions back onto the cell under test itself, so a strong cell raises its own threshold: CA gave 20 false alarms in 12 million cells and GO none. This is why range edges are truncated (DECISIONS D8).

## 6.5 False-alarm drift and matched detection in clutter (e04)

![Measured false-alarm rate of the four detectors against the K shape (left) and the Weibull shape (right), thresholds designed for 1e-4 in Gaussian noise](../reports/e04_drift/drift.png)

*False-alarm rate in clutter with thresholds designed for $10^{-4}$ in Gaussian noise: 24 training cells, CNR 20 dB, 10,000,128 cells per condition, 95 % intervals shaded. Source: `reports/e04_drift/drift.csv`.*

False-alarm rate as designed (`drift.csv`):

| Condition | CA | GO | SO | OS |
| --- | --- | --- | --- | --- |
| Gaussian | $1.0 \times 10^{-4}$ | $1.0 \times 10^{-4}$ | $1.0 \times 10^{-4}$ | $1.0 \times 10^{-4}$ |
| K $\nu = 0.5$, texture per cell | $1.5 \times 10^{-2}$ | $1.2 \times 10^{-2}$ | $2.1 \times 10^{-2}$ | $2.6 \times 10^{-2}$ |
| K $\nu = 0.5$, texture per 16 cells | $2.0 \times 10^{-3}$ | $7.0 \times 10^{-4}$ | $5.7 \times 10^{-2}$ | $3.6 \times 10^{-3}$ |
| K $\nu = 1$, texture per cell | $7.3 \times 10^{-3}$ | $6.1 \times 10^{-3}$ | $9.0 \times 10^{-3}$ | $1.1 \times 10^{-2}$ |
| K $\nu = 1$, texture per 16 cells | $1.3 \times 10^{-3}$ | $5.1 \times 10^{-4}$ | $2.7 \times 10^{-2}$ | $2.2 \times 10^{-3}$ |
| K $\nu = 2$, texture per cell | $3.1 \times 10^{-3}$ | $2.7 \times 10^{-3}$ | $3.3 \times 10^{-3}$ | $3.9 \times 10^{-3}$ |
| K $\nu = 2$, texture per 16 cells | $7.2 \times 10^{-4}$ | $3.7 \times 10^{-4}$ | $9.1 \times 10^{-3}$ | $1.1 \times 10^{-3}$ |
| K $\nu = 5$, texture per cell | $9.9 \times 10^{-4}$ | $9.0 \times 10^{-4}$ | $9.1 \times 10^{-4}$ | $1.1 \times 10^{-3}$ |
| K $\nu = 5$, texture per 16 cells | $3.5 \times 10^{-4}$ | $2.4 \times 10^{-4}$ | $1.7 \times 10^{-3}$ | $4.3 \times 10^{-4}$ |
| K $\nu = 20$, texture per cell | $2.5 \times 10^{-4}$ | $2.4 \times 10^{-4}$ | $2.3 \times 10^{-4}$ | $2.5 \times 10^{-4}$ |
| K $\nu = 20$, texture per 16 cells | $1.5 \times 10^{-4}$ | $1.3 \times 10^{-4}$ | $2.4 \times 10^{-4}$ | $1.5 \times 10^{-4}$ |
| Weibull $c = 0.6$ | $3.4 \times 10^{-2}$ | $2.8 \times 10^{-2}$ | $5.7 \times 10^{-2}$ | $8.7 \times 10^{-2}$ |
| Weibull $c = 0.8$ | $2.4 \times 10^{-2}$ | $2.0 \times 10^{-2}$ | $3.7 \times 10^{-2}$ | $5.1 \times 10^{-2}$ |
| Weibull $c = 1$ | $1.5 \times 10^{-2}$ | $1.2 \times 10^{-2}$ | $2.1 \times 10^{-2}$ | $2.6 \times 10^{-2}$ |
| Weibull $c = 1.4$ | $3.5 \times 10^{-3}$ | $2.9 \times 10^{-3}$ | $4.3 \times 10^{-3}$ | $4.7 \times 10^{-3}$ |
| Weibull $c = 2$ | $1.1 \times 10^{-4}$ | $1.1 \times 10^{-4}$ | $9.9 \times 10^{-5}$ | $1.0 \times 10^{-4}$ |

![SCNR needed for Pd 0.9 at a matched false-alarm rate of 1e-4 for the four detectors in every clutter condition](../reports/e04_drift/matched_scnr.png)

*SCNR for Pd 0.9 (Swerling 1) when each threshold is set on its condition's own clutter to give exactly $10^{-4}$; 4,000 targets per SCNR level. Source: `reports/e04_drift/matched_summary.csv`.*

SCNR for Pd 0.9 at a matched rate, and at the designed threshold for comparison (`matched_summary.csv`). The designed column is lower in spiky clutter only because those thresholds sit far too low and give the false-alarm rates of the table above.

| Condition | CA | GO | SO | OS | CA as designed | GO as designed | SO as designed | OS as designed |
| --- | --- | --- | --- | --- | --- | --- | --- | --- |
| Gaussian | 20.5 | 20.7 | 21.0 | 20.9 | 20.5 | 20.7 | 21.0 | 20.9 |
| K $\nu = 0.5$, texture per cell | 28.0 | 28.3 | 29.2 | 28.6 | 20.5 | 21.1 | 20.1 | 19.5 |
| K $\nu = 0.5$, texture per 16 cells | 22.7 | 23.3 | 36.9 | 24.2 | 20.5 | 21.8 | 16.5 | 20.5 |
| K $\nu = 1$, texture per cell | 25.6 | 25.8 | 26.2 | 25.9 | 20.3 | 20.8 | 20.4 | 19.9 |
| K $\nu = 1$, texture per 16 cells | 22.0 | 22.7 | 33.6 | 23.3 | 20.3 | 21.5 | 18.3 | 20.4 |
| K $\nu = 2$, texture per cell | 24.0 | 24.2 | 24.6 | 24.2 | 20.5 | 21.0 | 20.7 | 20.5 |
| K $\nu = 2$, texture per 16 cells | 21.8 | 22.1 | 28.9 | 22.8 | 20.3 | 21.3 | 19.4 | 20.6 |
| K $\nu = 5$, texture per cell | 22.2 | 22.5 | 22.7 | 22.5 | 20.6 | 20.8 | 21.0 | 20.8 |
| K $\nu = 5$, texture per 16 cells | 21.5 | 21.9 | 23.9 | 22.2 | 20.0 | 20.8 | 20.0 | 20.6 |
| K $\nu = 20$, texture per cell | 21.1 | 21.2 | 21.7 | 21.5 | 20.4 | 20.5 | 21.1 | 20.8 |
| K $\nu = 20$, texture per 16 cells | 20.3 | 20.7 | 21.3 | 21.0 | 19.9 | 20.5 | 20.7 | 20.6 |
| Weibull $c = 0.6$ | 37.0 | 37.7 | 37.7 | 36.8 | 20.0 | 21.4 | 17.6 | 15.2 |
| Weibull $c = 0.8$ | 31.5 | 32.0 | 33.1 | 32.4 | 20.2 | 21.3 | 19.3 | 18.0 |
| Weibull $c = 1$ | 27.8 | 28.0 | 29.2 | 28.7 | 20.4 | 21.2 | 19.9 | 19.3 |
| Weibull $c = 1.4$ | 23.6 | 23.8 | 24.6 | 24.3 | 20.2 | 20.7 | 20.4 | 20.3 |
| Weibull $c = 2$ | 20.5 | 20.6 | 20.9 | 20.7 | 20.5 | 20.6 | 20.9 | 20.7 |

What these tables show:
- **Spiky clutter breaks the threshold, not the estimate.** With texture drawn per cell, all four detectors drift by up to 867 times the design rate (OS, Weibull $c = 0.6$). Once each threshold is set for the clutter, the four are within 1.7 dB of each other in every such condition, and the clutter itself costs CA 7.5 dB (K, $\nu = 0.5$) to 16.5 dB (Weibull, $c = 0.6$) over Gaussian clutter.
- **Correlated texture helps CA, GO and OS and hurts SO.** When the texture is constant over 16 cells, the training cells share the local power of the cell under test, so CA, GO and OS drift less and need less SCNR. SO picks the quieter block at every block border, so it drifts more and needs up to 36.9 dB.
- **K clutter with $\nu = 0.5$ and Weibull clutter with $c = 1$ are the same distribution** ([LEARNING.md](LEARNING.md#9-k-distributed-and-weibull-clutter-and-drawing-them), section 9). Drawn by different code, they give the same false-alarm rates within counting error, and their matched SCNR differs by at most 0.35 dB: a measure of the Monte Carlo spread of these SCNR values.
- **No classic detector wins everywhere.** OS is best with close targets, GO at clutter edges, CA in uniform noise and correlated clutter; SO is worst at edges and texture borders.

## 6.6 CFAR against the networks on simulated maps (e06, e07)

These are the results of the second version of this comparison. The first version set the CFAR thresholds from noise theory and the network thresholds on clutter maps, which is not a fair test of the detectors. What was changed after seeing it, and why, is in DECISIONS D22.

**The networks.** Six networks of 9,457 parameters each, with a receptive field of 21 cells, were trained on one-look 64 x 64 maps drawn on the fly (`config/learned.json`):

- `cnn_sim`, the reference, sees log power minus the map's median, so it has to learn the local background itself.
- `cnn_sim_logcfar` sees the log of power over the CA-CFAR background, which builds the CFAR idea into its input (DECISIONS D13).
- `cnn_sim_konly` is `cnn_sim` trained without Weibull clutter, to see what happens on a clutter family it never met.
- `cnn_sim_strong` is `cnn_sim` trained on targets up to 40 dB, the top of the test range, in place of 25 dB.
- `cnn_sim_run2` and `cnn_sim_run3` repeat `cnn_sim` from other seeds. The first run stays the reference, whichever is best.

The training scenes mix noise only (25 %), K clutter (40 %) and Weibull clutter (35 %) at a CNR of 0 to 30 dB. Half of the K maps have one texture value per range cell, shared by all its Doppler cells, and 30 % of the maps with clutter hold a range edge or a Doppler band. Each network trained for 15 epochs (6.38 to 7.28 minutes on the CPU of MATLAB Online) and kept its best validation epoch (14 or 15). Its threshold was then set once, for $10^{-4}$, on 5,808,000 target-free cells of 3,000 maps drawn like the training scenes (`reports/e06_train/networks.csv`, `checks.csv`).

**The classic detectors.** CA, GO, SO and OS-CFAR on the 2-D window of 248 training cells, CA-CFAR on 24 cells along Doppler only, and log-t CFAR on the 2-D window.

**The test.** e07 scores all twelve detectors on the same maps in 14 conditions (`config/compare_sim.json`):

- false alarms: 5 million target-free interior cells per condition;
- detection: 4,000 Swerling 1 targets per SINR level, from 0 to 40 dB in 2 dB steps;
- intervals: 95 % bootstrap intervals from 1,000 draws of whole maps, the same draws for every detector, for each SINR and for its difference from `cnn_sim`. A difference whose interval contains zero is called a tie.

In noise the CFAR detectors pass their checks on these maps. The false-alarm rates of the five with a closed form are 0.956 to 1.00 times the design rate (none outside its 95 % interval), and their Pd follows the closed form (105 values, 6 outside 95 %, 13 allowed) (`reports/e07_compare_sim/checks.csv`, `noise_pfa_check.csv`, `noise_pd_check.csv`).

### One threshold for every condition (shared calibration)

Every detector gets one threshold for $10^{-4}$. The classic detectors take theirs from the reference network's own calibration maps: same seed, same scenes, same cells. Each network keeps the threshold of its own calibration. For `cnn_sim_konly` that means maps without Weibull clutter, and for the two repeat runs maps from their own seeds. This is the fairest reading of what a radar with a fixed setting would get, and the one the README leads with.

![False-alarm rate (left) and SINR for 90 % detection (right) against the Weibull shape, with one threshold per detector from the same calibration maps, for CA-CFAR, OS-CFAR, CA-CFAR along Doppler, log-t CFAR and the network](../reports/e11_visuals/clutter_curves.png)

*Weibull clutter 20 dB above noise, one threshold per detector from the shared calibration. Left: false-alarm rate, with the design rate dashed; a point on the bottom line means none observed in 5 million cells. Right: SINR for Pd 0.9. Source: `reports/e07_compare_sim/compare_summary.csv`.*

False-alarm rate with the shared calibration, as a multiple of the design rate (`compare_summary.csv`, column `pfa_ratio_shared`; 0 means none observed):

| Condition | CA | GO | SO | OS | CA along Doppler | Log-t | CNN |
| --- | --- | --- | --- | --- | --- | --- | --- |
| Noise | 0 | 0 | 0 | 0 | 0 | < 0.01 | 0.136 |
| K $\nu = 0.5$ | 1.27 | 1.47 | 0 | 0.0480 | 0.0320 | 0.0900 | 0.378 |
| K $\nu = 1$ | 0.124 | 0.172 | 0 | 0 | 0 | 0.152 | 1.06 |
| K $\nu = 2$ | < 0.01 | < 0.01 | 0 | 0 | 0 | 0.200 | 1.58 |
| K $\nu = 5$ | 0 | 0 | 0 | 0 | 0 | 0.0780 | 1.14 |
| K $\nu = 20$ | 0 | 0 | 0 | 0 | 0 | 0.0200 | 0.338 |
| K $\nu = 1$, texture per range cell | 0.0960 | 0.258 | 0 | < 0.01 | 0 | 0.278 | 0.460 |
| Weibull $c = 0.6$ | 30.4 | 28.3 | 0.0260 | 53.7 | 12.9 | 15.8 | 2.54 |
| Weibull $c = 0.8$ | 8.64 | 8.92 | 0 | 3.26 | 1.20 | 1.11 | 0.586 |
| Weibull $c = 1.0$ | 1.17 | 1.38 | 0 | 0.0440 | 0.0340 | 0.0960 | 0.328 |
| Weibull $c = 1.4$ | < 0.01 | < 0.01 | 0 | 0 | 0 | < 0.01 | 0.298 |
| Weibull $c = 2.0$ | 0 | 0 | 0 | 0 | 0 | 0 | 0.164 |
| Range edge | 0 | 0 | 0.0740 | 0 | 0 | < 0.01 | 0.0380 |
| Doppler band | 0.332 | 0.560 | 0 | 0.0300 | 0 | < 0.01 | 0.140 |

SINR in dB for Pd 0.9 with the same thresholds (`sinr_pd90_shared_db`). A low value counts only where the false-alarm rate in the table above is acceptable:

| Condition | CA | GO | SO | OS | CA along Doppler | Log-t | CNN |
| --- | --- | --- | --- | --- | --- | --- | --- |
| Noise | 26.2 | 25.9 | 39.1 | 30.5 | 31.1 | 23.5 | 21.4 |
| K $\nu = 0.5$ | 26.0 | 25.9 | 39.0 | 28.8 | 31.4 | 28.8 | 29.5 |
| K $\nu = 1$ | 26.0 | 25.8 | 38.7 | 29.6 | 31.4 | 26.6 | 25.9 |
| K $\nu = 2$ | 26.0 | 25.8 | 39.0 | 30.6 | 31.6 | 24.7 | 23.6 |
| K $\nu = 5$ | 25.8 | 25.6 | 39.1 | 30.3 | 31.2 | 23.7 | 22.2 |
| K $\nu = 20$ | 25.9 | 25.6 | 39.0 | 30.6 | 31.3 | 23.1 | 21.2 |
| K $\nu = 1$, texture per range cell | 25.8 | 25.9 | 38.4 | 29.7 | 31.3 | 26.0 | 22.2 |
| Weibull $c = 0.6$ | 25.8 | 26.0 | 37.5 | 24.3 | 31.2 | 27.5 | 33.4 |
| Weibull $c = 0.8$ | 26.3 | 26.3 | 38.3 | 27.4 | 31.3 | 29.2 | 32.2 |
| Weibull $c = 1.0$ | 25.9 | 25.9 | 38.6 | 29.2 | 31.4 | 29.0 | 29.6 |
| Weibull $c = 1.4$ | 26.0 | 25.7 | 39.0 | 30.3 | 31.6 | 26.8 | 24.8 |
| Weibull $c = 2.0$ | 26.1 | 25.8 | 38.8 | 30.8 | 31.6 | 22.9 | 20.9 |
| Range edge | 32.7 | 34.7 | 38.8 | 30.9 | 31.5 | 31.0 | 22.7 |
| Doppler band | 25.1 | 25.0 | 37.9 | 29.5 | 39.3 | 27.9 | 23.7 |

- **Only the network keeps its false-alarm rate near the design in all 14 conditions and still detects.** Its worst rate is 2.54 times the design (Weibull $c = 0.6$). There CA reaches 30.4 times, GO 28.3, OS 53.7, log-t 15.8 and CA along Doppler 12.9. SO stays at or below 0.0740 times in every condition, but needs 39.1 dB in noise, where the network needs 21.4 dB (`shared_calibration.csv`).
- **The spikiest calibration maps set the CFAR thresholds.** One threshold has to hold the average rate over the whole mix, so it is far too high for quiet conditions: in noise CA has no false alarm in 5 million cells and needs 26.2 dB, 6.5 dB more than with a matched threshold. For log-t the loss is 3.4 dB, for the network 1.2 dB.
- **Neither side wins at every point.** With these thresholds CA needs clearly less SINR than the network in K $\nu = 0.5$ and Weibull $c = 0.6$ to 1.0. At K $\nu = 0.5$ and Weibull $c = 1.0$, which are the same clutter, its rate is 1.27 and 1.17 times the design, against 0.378 and 0.328 for the network, so part of its lead is a lower threshold. At equal rates its lead there is 1.7 and 2.3 dB. At $c = 0.6$ and 0.8 it pays with 30.4 and 8.64 times the design rate. In nine other conditions the network needs clearly less, and in K $\nu = 1$ the two are equal.

### Thresholds from noise theory (as designed)

![False-alarm rate over the design rate against the K shape (left) and the Weibull shape (right) for CA-CFAR, OS-CFAR, CA-CFAR along Doppler, log-t CFAR and the network, thresholds as designed](../reports/e07_compare_sim/compare_pfa_drift.png)

*False-alarm rate with the thresholds as designed, as a multiple of the design rate $10^{-4}$, on 64 x 64 maps at CNR 20 dB. CFAR thresholds assume Gaussian noise; the network's is its calibrated one. Source: `reports/e07_compare_sim/compare_pfa.csv`.*

False-alarm rate as designed, as a multiple of the design rate (`pfa_ratio`):

| Condition | CA | GO | SO | OS | CA along Doppler | Log-t | CNN |
| --- | --- | --- | --- | --- | --- | --- | --- |
| Noise | 0.956 | 0.988 | 0.962 | 0.998 | 1.00 | 1.00 | 0.136 |
| K $\nu = 0.5$ | 137 | 122 | 157 | 276 | 150 | 12.2 | 0.378 |
| K $\nu = 1$ | 74.0 | 67.6 | 82.0 | 122 | 72.6 | 12.4 | 1.06 |
| K $\nu = 2$ | 34.8 | 32.6 | 37.2 | 49.9 | 31.2 | 11.8 | 1.58 |
| K $\nu = 5$ | 11.9 | 11.3 | 12.4 | 14.8 | 9.80 | 6.54 | 1.14 |
| K $\nu = 20$ | 2.98 | 2.93 | 3.04 | 3.21 | 2.47 | 2.40 | 0.338 |
| K $\nu = 1$, texture per range cell | 73.2 | 67.9 | 148 | 123 | 0.990 | 15.1 | 0.460 |
| Weibull $c = 0.6$ | 241 | 207 | 308 | 851 | 343 | 133 | 2.54 |
| Weibull $c = 0.8$ | 200 | 176 | 240 | 512 | 245 | 38.5 | 0.586 |
| Weibull $c = 1.0$ | 137 | 122 | 158 | 275 | 150 | 12.2 | 0.328 |
| Weibull $c = 1.4$ | 36.7 | 33.7 | 40.5 | 52.3 | 35.6 | 2.47 | 0.298 |
| Weibull $c = 2.0$ | 1.07 | 1.06 | 1.04 | 1.05 | 1.04 | 1.04 | 0.164 |
| Range edge | 6.31 | 0.872 | 406 | 5.68 | 0.932 | 0.484 | 0.0380 |
| Doppler band | 57.6 | 50.3 | 94.5 | 116 | 97.5 | 2.78 | 0.140 |

- **Every CFAR detector drifts with spikiness, as in e04**, up to 851 times the design rate (OS, Weibull $c = 0.6$). At the range edge, SO reaches 406 times on the clutter side and GO holds the rate. Comparing this column with the shared one shows how much of the gap to the network was calibration: OS falls from 851 to 53.7 times, CA from 241 to 30.4.
- **Log-t drifts less, but it does drift**: 133 times in Weibull $c = 0.6$. Its false-alarm rate is the same for every shape of pure Weibull clutter ([01_theory.md](01_theory.md), section 1.2). These maps add receiver noise 20 dB below the mean clutter power. At $c = 0.6$ the Weibull distribution puts about 39 % of the cells below that noise level, so the low end of the log distribution is no longer Weibull. That is the likely cause; it was not tested separately.
- **CA along Doppler holds the design rate where the clutter power is constant along Doppler, with only speckle on top**: 0.990 times with K texture per range cell and 0.932 at the range edge. In the Doppler band, where the clutter changes inside its window, it reaches 97.5 times.

![False-alarm rate as designed against the range cell across a clutter edge for CA-CFAR, OS-CFAR, CA-CFAR along Doppler, log-t CFAR and the network](../reports/e07_compare_sim/compare_edge_profile.png)

*False-alarm rate with the thresholds as designed across a range edge, where Gaussian clutter 20 dB above noise starts at cell 0. The bottom line means none observed. Source: `reports/e07_compare_sim/compare_edge_profile.csv`.*

### Equal false-alarm rates (matched)

![SINR for Pd 0.9 at a matched false-alarm rate of 1e-4 with 95 % intervals for CA-CFAR, OS-CFAR, CA-CFAR along Doppler, log-t CFAR and the network in all 14 conditions](../reports/e07_compare_sim/compare_matched_sinr.png)

*SINR for Pd 0.9 when each detector's threshold is set on the condition's own clutter to give exactly $10^{-4}$, with 95 % bootstrap intervals. Every detector scores the same maps and targets. Source: `reports/e07_compare_sim/compare_summary.csv`.*

SINR in dB for Pd 0.9 at a matched rate of $10^{-4}$ (`sinr_pd90_matched_db`):

| Condition | CA | GO | SO | OS | CA along Doppler | Log-t | CNN |
| --- | --- | --- | --- | --- | --- | --- | --- |
| Noise | 19.7 | 19.8 | 19.7 | 19.8 | 20.4 | 20.1 | 20.1 |
| K $\nu = 0.5$ | 26.2 | 26.3 | 26.3 | 26.3 | 27.9 | 26.7 | 27.9 |
| K $\nu = 1$ | 24.7 | 24.7 | 24.8 | 24.7 | 25.9 | 25.0 | 25.9 |
| K $\nu = 2$ | 22.9 | 22.9 | 22.9 | 22.9 | 23.8 | 23.3 | 23.9 |
| K $\nu = 5$ | 21.5 | 21.6 | 21.6 | 21.7 | 22.4 | 22.0 | 22.3 |
| K $\nu = 20$ | 19.9 | 19.9 | 19.9 | 19.9 | 20.7 | 20.4 | 20.5 |
| K $\nu = 1$, texture per range cell | 24.2 | 25.0 | 25.3 | 24.6 | 19.9 | 25.1 | 21.6 |
| Weibull $c = 0.6$ | 32.6 | 32.9 | 32.7 | 32.4 | 36.6 | 33.2 | 35.6 |
| Weibull $c = 0.8$ | 28.8 | 28.8 | 29.1 | 28.9 | 31.5 | 29.2 | 31.3 |
| Weibull $c = 1.0$ | 26.2 | 26.3 | 26.3 | 26.3 | 28.2 | 26.7 | 28.5 |
| Weibull $c = 1.4$ | 22.2 | 22.3 | 22.2 | 22.1 | 23.8 | 22.8 | 23.7 |
| Weibull $c = 2.0$ | 19.4 | 19.4 | 19.4 | 19.4 | 19.9 | 19.7 | 19.7 |
| Range edge | 27.2 | 28.0 | 36.5 | 21.6 | 20.5 | 25.8 | 20.9 |
| Doppler band | 23.9 | 24.1 | 25.4 | 25.8 | 32.9 | 23.0 | 22.2 |

The same values minus the network's, with the 95 % interval of the difference (`matched_minus_reference_low_db`, `matched_minus_reference_high_db`). Negative means the CFAR detector needs less signal:

| Condition | CA | GO | SO | OS | CA along Doppler | Log-t |
| --- | --- | --- | --- | --- | --- | --- |
| Noise | -0.4 (-0.6 to -0.2) | -0.3 (-0.5 to -0.2) | -0.4 (-0.6 to -0.2) | -0.3 (-0.4 to -0.1) | +0.3 (+0.1 to +0.5) | -0.1 (-0.2 to +0.1) tie |
| K $\nu = 0.5$ | -1.7 (-2.3 to -1.3) | -1.6 (-2.2 to -1.3) | -1.6 (-2.1 to -1.3) | -1.6 (-2.1 to -1.2) | 0.0 (-0.3 to +0.2) tie | -1.2 (-1.7 to -0.9) |
| K $\nu = 1$ | -1.3 (-1.7 to -1.0) | -1.3 (-1.7 to -1.0) | -1.1 (-1.5 to -0.9) | -1.2 (-1.7 to -0.9) | 0.0 (-0.3 to +0.2) tie | -1.0 (-1.3 to -0.7) |
| K $\nu = 2$ | -1.0 (-1.5 to -0.8) | -1.1 (-1.5 to -0.8) | -1.0 (-1.5 to -0.8) | -1.0 (-1.5 to -0.8) | -0.2 (-0.4 to 0.0) tie | -0.6 (-0.9 to -0.4) |
| K $\nu = 5$ | -0.7 (-0.9 to -0.5) | -0.7 (-0.9 to -0.4) | -0.6 (-0.8 to -0.4) | -0.6 (-0.8 to -0.4) | +0.1 (-0.1 to +0.3) tie | -0.2 (-0.4 to -0.1) |
| K $\nu = 20$ | -0.7 (-0.8 to -0.4) | -0.7 (-0.8 to -0.4) | -0.6 (-0.8 to -0.3) | -0.6 (-0.8 to -0.3) | +0.2 (0.0 to +0.4) tie | -0.2 (-0.4 to 0.0) |
| K $\nu = 1$, texture per range cell | +2.5 (+2.0 to +3.0) | +3.4 (+2.9 to +3.8) | +3.7 (+3.3 to +4.1) | +3.0 (+2.4 to +3.4) | -1.7 (-2.2 to -1.3) | +3.5 (+3.0 to +3.8) |
| Weibull $c = 0.6$ | -3.1 (-3.6 to -2.6) | -2.8 (-3.3 to -2.4) | -2.9 (-3.4 to -2.5) | -3.2 (-3.7 to -2.8) | +1.0 (+0.6 to +1.3) | -2.5 (-2.9 to -2.1) |
| Weibull $c = 0.8$ | -2.5 (-3.1 to -2.1) | -2.4 (-3.0 to -2.0) | -2.2 (-2.7 to -1.8) | -2.4 (-2.9 to -2.0) | +0.3 (0.0 to +0.5) | -2.0 (-2.5 to -1.7) |
| Weibull $c = 1.0$ | -2.3 (-2.9 to -1.7) | -2.2 (-2.8 to -1.6) | -2.2 (-2.8 to -1.7) | -2.1 (-2.7 to -1.6) | -0.2 (-0.5 to 0.0) tie | -1.8 (-2.4 to -1.4) |
| Weibull $c = 1.4$ | -1.5 (-2.1 to -1.1) | -1.4 (-2.0 to -1.0) | -1.5 (-2.1 to -1.1) | -1.6 (-2.1 to -1.1) | +0.1 (-0.2 to +0.3) tie | -0.9 (-1.4 to -0.6) |
| Weibull $c = 2.0$ | -0.4 (-0.5 to -0.3) | -0.3 (-0.5 to -0.2) | -0.3 (-0.5 to -0.2) | -0.3 (-0.4 to -0.2) | +0.2 (+0.1 to +0.4) | 0.0 (-0.2 to +0.1) tie |
| Range edge | +6.3 (+5.8 to +6.9) | +7.1 (+6.6 to +7.8) | +15.6 (+15.0 to +16.2) | +0.7 (+0.4 to +1.2) | -0.4 (-0.8 to -0.2) | +4.9 (+4.2 to +5.6) |
| Doppler band | +1.7 (+1.3 to +2.2) | +2.0 (+1.5 to +2.6) | +3.2 (+2.7 to +3.8) | +3.7 (+3.2 to +4.3) | +10.8 (+10.3 to +11.2) | +0.9 (+0.6 to +1.1) |

- **In noise and uniform spiky clutter CFAR is the more sensitive.** CA, GO, SO and OS each need less SINR than `cnn_sim` in noise and in all ten K and Weibull conditions with texture drawn per cell, and none of these intervals contains zero. For CA the difference runs from 0.35 dB (Weibull $c = 2.0$) to 3.1 dB (Weibull $c = 0.6$). Log-t needs less in nine of these eleven conditions and ties in the other two. A matched threshold needs the clutter's statistics, which a radar does not have in advance (DECISIONS D10), so this is detecting power, not what CFAR achieves as designed.
- **In noise the price of the network is small**: 20.1 dB against 19.7 dB for CA.
- **Where the clutter power changes inside the 2-D window, all CFAR detectors with that window need more than the network**: CA 2.5 dB more with K texture per range cell, 6.3 dB at the range edge and 1.7 dB in the Doppler band. OS copes best with the edge (0.65 dB more).
- **A window that fits the clutter beats the network.** CA along Doppler needs 1.7 dB less than the network with K texture per range cell and 0.43 dB less at the range edge, with only 24 training cells and its textbook threshold. It pays with 0.30 dB more in noise and fails in the Doppler band (10.8 dB more). The network, trained on all three structures, stays within 1.8 dB of the best detector in each of them, and no CFAR detector does: each is more than 4.6 dB behind in one. So the network buys robustness against not knowing the structure, not the best detection for a known one.

### The six networks

False-alarm rate with each network's own calibrated threshold, as a multiple of the design rate (`pfa_ratio`):

| Condition | `cnn_sim` | run 2 | run 3 | strong targets | log over CA | no Weibull |
| --- | --- | --- | --- | --- | --- | --- |
| Noise | 0.136 | 0.140 | 0.0600 | 0.0740 | 0.0940 | 0.132 |
| K $\nu = 0.5$ | 0.378 | 0.326 | 0.300 | 0.478 | 0.212 | 1.65 |
| K $\nu = 1$ | 1.06 | 1.09 | 0.932 | 1.14 | 0.742 | 2.55 |
| K $\nu = 2$ | 1.58 | 1.55 | 1.23 | 1.43 | 1.42 | 2.50 |
| K $\nu = 5$ | 1.14 | 1.09 | 0.748 | 0.874 | 0.988 | 1.37 |
| K $\nu = 20$ | 0.338 | 0.368 | 0.214 | 0.252 | 0.280 | 0.346 |
| K $\nu = 1$, texture per range cell | 0.460 | 0.588 | 0.372 | 0.250 | 0.132 | 0.530 |
| Weibull $c = 0.6$ | 2.54 | 1.80 | 3.90 | 3.71 | 3.60 | 11.1 |
| Weibull $c = 0.8$ | 0.586 | 0.508 | 0.626 | 0.942 | 0.540 | 3.07 |
| Weibull $c = 1.0$ | 0.328 | 0.326 | 0.326 | 0.504 | 0.220 | 1.60 |
| Weibull $c = 1.4$ | 0.298 | 0.320 | 0.214 | 0.306 | 0.120 | 0.676 |
| Weibull $c = 2.0$ | 0.164 | 0.150 | 0.0780 | 0.0760 | 0.0920 | 0.168 |
| Range edge | 0.0380 | 0.456 | 0.0640 | 0.0620 | 0.0720 | 0.558 |
| Doppler band | 0.140 | 0.740 | 0.270 | 0.140 | 0.0200 | 0.302 |

SINR in dB for Pd 0.9 at a matched rate (`sinr_pd90_matched_db`):

| Condition | `cnn_sim` | run 2 | run 3 | strong targets | log over CA | no Weibull |
| --- | --- | --- | --- | --- | --- | --- |
| Noise | 20.1 | 20.1 | 20.1 | 20.2 | 19.9 | 20.3 |
| K $\nu = 0.5$ | 27.9 | 27.7 | 27.5 | 27.8 | 27.0 | 28.2 |
| K $\nu = 1$ | 25.9 | 25.7 | 25.8 | 25.9 | 25.2 | 26.1 |
| K $\nu = 2$ | 23.9 | 23.6 | 23.7 | 23.9 | 23.5 | 24.0 |
| K $\nu = 5$ | 22.3 | 22.2 | 22.1 | 22.3 | 22.0 | 22.4 |
| K $\nu = 20$ | 20.5 | 20.4 | 20.3 | 20.5 | 20.1 | 20.7 |
| K $\nu = 1$, texture per range cell | 21.6 | 21.3 | 21.6 | 21.6 | 21.8 | 21.0 |
| Weibull $c = 0.6$ | 35.6 | 35.9 | 35.3 | 35.9 | 34.7 | 37.2 |
| Weibull $c = 0.8$ | 31.3 | 31.1 | 30.7 | 31.5 | 30.2 | 32.1 |
| Weibull $c = 1.0$ | 28.5 | 28.0 | 27.9 | 28.4 | 27.4 | 28.9 |
| Weibull $c = 1.4$ | 23.7 | 23.4 | 23.6 | 23.7 | 23.0 | 23.7 |
| Weibull $c = 2.0$ | 19.7 | 19.6 | 19.7 | 19.8 | 19.6 | 19.8 |
| Range edge | 20.9 | 20.7 | 21.3 | 21.1 | 21.1 | 21.4 |
| Doppler band | 22.2 | 21.8 | 21.9 | 22.0 | 21.8 | 21.4 |

- **Repeated training moves the worst false-alarm rate more than it moves detection.** The three runs of `cnn_sim` reach 1.80, 2.54 and 3.90 times the design rate in Weibull $c = 0.6$. Their matched SINR values stay within 0.61 dB of each other in every condition (`training_spread.csv`). All three stay below every CFAR detector except SO in the shared calibration.
- **A clutter family missing from training costs false alarms.** `cnn_sim_konly` reaches 11.1 times the design rate in Weibull $c = 0.6$, outside the range of the three normal runs and close to CA along Doppler (12.9). Its calibration maps had no Weibull clutter either.
- **Stronger training targets do not explain CFAR's lead.** `cnn_sim_strong` ties with `cnn_sim` in nine conditions, needs more in four, among them Weibull $c = 0.6$ and 0.8, and less only in the Doppler band. The gap to CA in spiky clutter is therefore not caused by training targets that stop at 25 dB.
- **The input variant is not kept (DECISIONS D13).** `cnn_sim_logcfar` needed less SINR than `cnn_sim` in 12 of the 14 conditions, which meets the first half of the rule. Its worst as-designed false-alarm rate, 3.60 times the design, is higher than the 2.54 times of `cnn_sim`, which fails the second half (`input_variant_rule.csv`, `input_variant_decision.csv`). The rule was applied as written. But 3.60 lies inside the 1.80 to 3.90 of the three runs of `cnn_sim`, so a single training run cannot show that the variant is less steady. Its lower SINR (up to 1.1 dB) is the clearer effect. Settling this needs repeated runs of the variant too.

### Example maps

![Eight range-Doppler maps with the same eight targets, in K clutter (top) and Weibull clutter (bottom), for CA-CFAR with its noise threshold and calibrated, log-t CFAR and the network](../reports/e11_visuals/hero.png)

*The same eight targets (18 to 32 dB) in K clutter with $\nu = 1$ and texture per range cell, and in Weibull clutter with $c = 0.6$. The scenes are fixed in `config/compare_sim.json`. `reports/e11_visuals/scene_counts.csv` gives the counts for all twelve detectors on both maps and the average number of false alarms per map over the full test.*

### How precise the numbers are

Every SINR interval at a matched rate is at most 1.1 dB wide. Differences within a condition have their own intervals, from paired draws, because all detectors there share their maps and targets. K clutter with $\nu = 0.5$ and Weibull clutter with $c = 1$ have the same intensity distribution (LEARNING section 9), so they repeat each other with other random numbers: the matched SINR of CA, GO, SO, OS and log-t agrees within 0.04 dB, that of CA along Doppler within 0.36 dB, and that of the networks within 0.37 to 0.70 dB. The intervals describe the random maps and targets of the test. They do not include the training, whose spread is the three runs above, nor the draw of the calibration maps. The repeat runs drew their own calibration maps, so their spread holds both effects; the classic detectors were calibrated once, and how far their rates would move with other calibration maps is not measured. The false-alarm rates in the tables have no interval.

**Reading.** No detector wins everywhere. If the threshold has to be fixed before the clutter is known, this trained network is the steadiest of the twelve that still detects well, on the clutter families it was trained and calibrated on. If the clutter can be measured and is the same over the map, CA-CFAR with a threshold set on it needs less signal and far less arithmetic. If the clutter power is known to stay constant along one axis, with only speckle on top, a CA window along that axis does best of all. A candidate research question that follows is whether a network's output can be given a CFAR-like threshold that adapts to the clutter, so that the two strengths combine. This is untested here.

## 6.7 Not in this version: the measured recordings

The evaluation on measured 77 GHz recordings (steps e05, `e06_train_radar` and e08 to e10) needs the recordings archive. Its download link was over its daily quota on every try (EXPERIMENTS, run log), so this version reports the simulation study only (DECISIONS D21). The recordings results follow in an update under these rules:

- the split by day (D15);
- how detections are scored against the labels (D16);
- the operating points, set on the tuning days (D17);
- the choice between the two measured-format networks (D14).

An earlier, unpublished Python version of this study scored these recordings once, test days included, in November 2026. The split and the scoring rule came before that; two extra readings of the test days came after (D17). The MATLAB evaluation therefore repeats a test whose outcome is roughly known.
