# 6. Results

These are the results of the full run (MATLAB R2026b): the design calculations, the four CFAR detectors in Gaussian noise, the clutter generators, clutter edges and close targets, false-alarm drift in K and Weibull clutter, and the four detectors against three small networks on simulated maps. Every number is read from the file named beside it, and every figure is drawn by the step that computes its numbers. Settings and seeds are in [EXPERIMENTS.md](EXPERIMENTS.md); the checks that make each step pass or fail are in [05_verification.md](05_verification.md). The results on the measured recordings are not in this version: they follow in an update (section 6.7).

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

## 6.6 CFAR against three networks on simulated maps (e06, e07)

**The networks.** Three networks of 9,457 parameters each, with a receptive field of 21 cells, were trained on one-look 64 x 64 maps drawn on the fly (`config/learned.json`):

- `cnn_sim` sees log power minus the map's median, so it has to learn the local background itself.
- `cnn_sim_logcfar` sees the log of power over the CA-CFAR background, which builds the CFAR idea into its input (DECISIONS D13).
- `cnn_sim_konly` is `cnn_sim` trained without Weibull clutter, to see what happens on a clutter family it never met.

The training scenes mix noise only (25 %), K clutter (40 %) and Weibull clutter (35 %) at a CNR of 0 to 30 dB. Half of the K maps share their texture along range, and 30 % of all maps hold a range edge or a Doppler band. Each network trained for 15 epochs (6.56 to 6.82 minutes on the CPU of MATLAB Online) and kept its best validation epoch (14, 15 and 14). Its threshold was then set once, for $10^{-4}$, on 5,808,000 target-free cells of 3,000 maps drawn like the training scenes (`reports/e06_train/networks.csv`, `checks.csv`). That single threshold is the network's "as designed" threshold: like the CFAR threshold factors, which are designed for Gaussian noise, it is not reset for each condition.

**The test.** e07 scores the four CFAR detectors (2-D window of 248 training cells) and the three networks on the same maps in 14 conditions (`config/compare_sim.json`):

- false alarms: 5 million target-free interior cells per condition;
- detection: 1,000 Swerling 1 targets per SINR level, from 0 to 40 dB in 2 dB steps.

In noise the CFAR detectors pass their checks on these maps. Their false-alarm rates are 0.956 to 0.998 of the design rate (none of the 4 outside its 95 % interval), and their Pd follows the closed form (84 values, 2 outside 95 %, 11 allowed) (`reports/e07_compare_sim/checks.csv`, `noise_pfa_check.csv`, `noise_pd_check.csv`).

![False-alarm rate over the design rate against the K shape (left) and the Weibull shape (right) for the four CFAR detectors and the three networks, thresholds as designed](../reports/e07_compare_sim/compare_pfa_drift.png)

*False-alarm rate with the thresholds as designed, as a multiple of the design rate $10^{-4}$, on 64 x 64 maps at CNR 20 dB. The bottom of each axis means none observed. Source: `reports/e07_compare_sim/compare_pfa.csv`.*

False-alarm rate as designed, as a multiple of the design rate (`compare_summary.csv`, column `pfa_ratio`):

| Condition | CA | GO | SO | OS | CNN | CNN, log over CA | CNN, no Weibull |
| --- | --- | --- | --- | --- | --- | --- | --- |
| Noise | 0.956 | 0.988 | 0.962 | 0.998 | 0.136 | 0.0940 | 0.132 |
| K $\nu = 0.5$ | 137 | 122 | 157 | 276 | 0.378 | 0.212 | 1.65 |
| K $\nu = 1$ | 74.0 | 67.6 | 82.0 | 122 | 1.06 | 0.742 | 2.55 |
| K $\nu = 2$ | 34.8 | 32.6 | 37.2 | 49.9 | 1.58 | 1.42 | 2.50 |
| K $\nu = 5$ | 11.9 | 11.3 | 12.4 | 14.8 | 1.14 | 0.988 | 1.37 |
| K $\nu = 20$ | 2.98 | 2.93 | 3.04 | 3.21 | 0.338 | 0.280 | 0.346 |
| K $\nu = 1$, texture per range cell | 73.2 | 67.9 | 148 | 123 | 0.460 | 0.132 | 0.530 |
| Weibull $c = 0.6$ | 241 | 207 | 308 | 851 | 2.54 | 3.60 | 11.1 |
| Weibull $c = 0.8$ | 200 | 176 | 240 | 512 | 0.586 | 0.540 | 3.07 |
| Weibull $c = 1.0$ | 137 | 122 | 158 | 275 | 0.328 | 0.220 | 1.60 |
| Weibull $c = 1.4$ | 36.7 | 33.7 | 40.5 | 52.3 | 0.298 | 0.120 | 0.676 |
| Weibull $c = 2.0$ | 1.07 | 1.06 | 1.04 | 1.05 | 0.164 | 0.0920 | 0.168 |
| Range edge | 6.31 | 0.872 | 406 | 5.68 | 0.0380 | 0.0720 | 0.558 |
| Doppler band | 57.6 | 50.3 | 94.5 | 116 | 0.140 | 0.0200 | 0.302 |

![SINR for Pd 0.9 at a matched false-alarm rate of 1e-4 for the four CFAR detectors and the three networks in all 14 conditions](../reports/e07_compare_sim/compare_matched_sinr.png)

*SINR for Pd 0.9 when each detector's threshold is set on the condition's own clutter to give exactly $10^{-4}$. Every detector scores the same maps and targets. Source: `reports/e07_compare_sim/compare_pd.csv`.*

SINR in dB for Pd 0.9 at a matched rate of $10^{-4}$ (`compare_summary.csv`, column `sinr_pd90_matched_db`):

| Condition | CA | GO | SO | OS | CNN | CNN, log over CA | CNN, no Weibull |
| --- | --- | --- | --- | --- | --- | --- | --- |
| Noise | 19.3 | 19.4 | 19.5 | 19.5 | 19.8 | 19.7 | 19.8 |
| K $\nu = 0.5$ | 26.4 | 26.4 | 26.6 | 26.4 | 28.2 | 27.2 | 28.4 |
| K $\nu = 1$ | 24.3 | 24.2 | 24.5 | 24.4 | 26.0 | 25.2 | 25.9 |
| K $\nu = 2$ | 22.9 | 22.9 | 23.0 | 22.8 | 24.0 | 23.9 | 24.2 |
| K $\nu = 5$ | 21.1 | 21.1 | 21.1 | 21.0 | 22.1 | 21.7 | 22.2 |
| K $\nu = 20$ | 20.9 | 20.9 | 20.9 | 20.9 | 21.0 | 21.1 | 21.2 |
| K $\nu = 1$, texture per range cell | 24.4 | 25.9 | 26.2 | 25.1 | 21.3 | 21.6 | 20.6 |
| Weibull $c = 0.6$ | 33.2 | 33.3 | 33.3 | 32.8 | 36.1 | 35.1 | 37.3 |
| Weibull $c = 0.8$ | 29.4 | 29.4 | 29.4 | 29.4 | 31.0 | 30.1 | 32.2 |
| Weibull $c = 1.0$ | 25.6 | 25.5 | 25.7 | 25.6 | 27.4 | 26.3 | 27.8 |
| Weibull $c = 1.4$ | 22.6 | 22.6 | 22.8 | 22.6 | 23.7 | 23.2 | 23.6 |
| Weibull $c = 2.0$ | 19.3 | 19.3 | 19.3 | 19.3 | 19.7 | 19.6 | 19.8 |
| Range edge | 27.4 | 28.1 | 36.5 | 21.2 | 20.5 | 21.0 | 20.9 |
| Doppler band | 23.8 | 24.0 | 25.4 | 25.6 | 22.0 | 21.6 | 21.4 |

The SINR each detector needs with its threshold as designed is in the same file (`sinr_pd90_as_designed_db`). For CFAR in spiky clutter that value is low only because the threshold sits far too low, as the first table shows.

![False-alarm rate as designed against the range cell across a clutter edge for the four CFAR detectors and the three networks](../reports/e07_compare_sim/compare_edge_profile.png)

*False-alarm rate with the thresholds as designed across a range edge, where Gaussian clutter 20 dB above noise starts at cell 0. The bottom line means none observed. Source: `reports/e07_compare_sim/compare_edge_profile.csv`.*

What the tables show:

- **With the thresholds as designed, false alarms drift far more with CFAR than with the networks.** The two are not on equal footing: CFAR's thresholds assume Gaussian noise, while each network's was set on calibration maps that contain K clutter and, for two of the three, Weibull clutter. CFAR drifts with spikiness as in e04, up to 851 times the design rate (OS, Weibull $c = 0.6$). At the range edge, SO reaches 406 times on the clutter side and GO holds the rate. `cnn_sim` stays between 0.0380 and 2.54 times the design rate in all 14 conditions. `cnn_sim_konly` reaches 11.1 times in Weibull $c = 0.6$, a clutter family it never saw in training: still far below CFAR, but more than 4 times the rate of the network that saw Weibull clutter.
- **In noise the price of the network is small.** At a matched rate the CFAR detectors need 19.3 to 19.5 dB, which is the ideal detector's 19.37 dB (section 6.1) within the Monte Carlo spread, and the networks need 19.7 to 19.8 dB. As designed, the networks' single threshold is conservative in noise (0.0940 to 0.136 times the design rate), which costs them 1.0 to 1.3 dB more.
- **In uniform spiky clutter, CFAR with a matched threshold is the more sensitive.** With each threshold set on the condition's own clutter, the best CFAR detector needs less SINR than `cnn_sim` in all ten K and Weibull conditions with texture drawn per cell: from 0.12 dB less (K $\nu = 20$) to 3.3 dB less (Weibull $c = 0.6$). A matched threshold needs the clutter's statistics, which a radar does not have in advance (DECISIONS D10). So this is the best CFAR can do, not what it does as designed.
- **Where the clutter power changes inside the window, all three networks need less SINR than the four CFAR detectors with this one 2-D window.** With K texture per range cell, `cnn_sim` needs 21.3 dB and the best CFAR detector (CA) 24.4 dB. In the Doppler band it is 22.0 dB against 23.8 dB (CA), and at the range edge 20.5 dB against 21.2 dB (OS). The fixed 2-D window averages cells of different clutter power. Along Doppler, the first and the last of these cases are uniform, so a CFAR window along Doppler would suit them better; it is not tested here. The networks were trained on these structures (range-shared texture, edges and bands), so this shows what training on them buys. It does not show how a network copes with structures it was never trained on.
- **The input variant is not kept (DECISIONS D13).** `cnn_sim_logcfar` needed less SINR than `cnn_sim` in 11 of the 14 conditions, which meets the first half of the rule. Its worst as-designed false-alarm rate, 3.60 times the design (Weibull $c = 0.6$), is higher than the 2.54 times of `cnn_sim`, which fails the second half. `cnn_sim` stays the reference, and the log-over-CA input is reported as a trade-off: slightly more sensitive, less steady in the spikiest clutter (`input_variant_rule.csv`, `input_variant_decision.csv`).
- **How precise the SINR values are.** K clutter with $\nu = 0.5$ and Weibull clutter with $c = 1$ have the same intensity distribution (LEARNING section 9), and here they give the same CFAR false-alarm rates (CA: 137 times the design in both). Their matched SINR values differ by 0.60 to 0.96 dB, with all seven detectors shifted the same way. All detectors in a condition score the same targets, so a condition's luck moves every detector together. An absolute value therefore carries close to 1 dB of Monte Carlo spread, while differences between detectors in one condition are much tighter: `cnn_sim` needs 1.88 dB more than CA-CFAR in one of the two and 1.77 dB more in the other. Differences of a few tenths of a dB between detectors are still within the spread.

**Reading.** No detector wins everywhere. If the threshold can be set on the clutter actually present, classic CFAR is the more sensitive detector in uniform spiky clutter. If the threshold is fixed in advance, CFAR's false-alarm rate is off by up to three orders of magnitude, while this one trained network stays within a few times the design on the clutter families it was trained and calibrated on, and it detects better than the 2-D window where the clutter changes within that window. A candidate research question that follows is whether a network's output can be given a CFAR-like threshold that adapts to the clutter, so that the two strengths combine. This is untested here.

## 6.7 Not in this version: the measured recordings

The evaluation on measured 77 GHz recordings (steps e05, `e06_train_radar` and e08 to e10) needs the recordings archive. Its download link was over its daily quota on every try (EXPERIMENTS, run log), so this version reports the simulation study only (DECISIONS D21). The recordings results follow in an update under these rules:

- the split by day (D15);
- how detections are scored against the labels (D16);
- the operating points, set on the tuning days (D17);
- the choice between the two measured-format networks (D14).

An earlier, unpublished Python version of this study scored these recordings once, test days included, in November 2026. The split and the scoring rule came before that; two extra readings of the test days came after (D17). The MATLAB evaluation therefore repeats a test whose outcome is roughly known.
