# Decisions

Each entry gives the choice, the reason and what was rejected. Dates are when the choice was made. "Before e07 has run" means before the MATLAB step ran. An earlier, unpublished Python version of this study ran the simulated comparison and scored the recordings in November 2026, so the MATLAB entries were written with its results known; D14 to D17 say what that means for the recordings. Results that later test a choice are added under it, not written over it.

## D1 (2026-12-19): MATLAB only, base MATLAB except for the network

The whole project (theory, design calculations, simulation, detectors, training, scoring, figures) is one MATLAB package, `+cfardet`. Everything except the network uses base MATLAB: gamma draws by the Marsaglia and Tsang method, Weibull draws by inverse transform, the noncentral chi-square tail as a Poisson mixture of `gammainc` terms, Clopper-Pearson limits from `betaincinv`, the normal quantile from `erfinv` and the Hann window written out. The network needs the Deep Learning Toolbox; the steps and tests that use it are tagged and skipped without it. Rejected: functions from the Statistics and Machine Learning, Signal Processing and Communications toolboxes (each written here in a few lines, and the tests then run on any MATLAB installation, including the CI runner) and a second language for any part of the pipeline.

## D2 (2026-12-20): runs in MATLAB Online, in steps that carry on after a stop

Every run, quick or full, is made in MATLAB Online from the files of one commit. MATLAB Online deletes the files of a run when it closes, so `run_all` skips steps that already passed with the same checksum of code and settings, saves partial results of long steps under a key of their settings and code, and copies finished results to MATLAB Drive. The recordings archive is downloaded by the run itself, and one recording at a time is unpacked (radar frames and labels only) and deleted after use. Rejected: one long run without checkpoints (MATLAB Online closing midway would lose hours of work) and unpacking the whole archive (it closed MATLAB Online when tried).

## D3 (2026-11-22): own detectors, tested against theory

CA, GO, SO and OS-CFAR, their threshold factors and the edge handling are written from the equations of [01_theory.md](01_theory.md), so every line traces to an equation and can be tested against closed forms. Rejected: toolbox detectors (`phased.CFARDetector2D` needs the Phased Array System Toolbox, and a detector whose internals cannot be traced to the equations cannot be checked the same way).

## D4 (2026-11-22): two noise formats, one detector code

The theory and clutter studies use single-look power (exponential noise), the textbook case with exact closed forms. The measured maps sum 8 virtual channels (Gamma(8) noise). The detectors take the number of looks as a setting and compute their threshold factors for it, and each format has its own networks. Rejected: one format for everything (either the theory checks lose their closed forms, or the measured comparison uses the wrong statistics).

## D5 (2026-12-20): the window follows from the requirements

The 1-D window has 24 training cells, the smallest of the sizes checked with a CA-CFAR loss within 1 dB (0.86 dB), and 2 guard cells, the fewest that keep a target's leakage into its own training cells below $-30$ dB ($-30.9$ dB). The 2-D window has 2 x 2 guard cells and 8 range x 4 Doppler training cells on each side (248 cells), 21 range cells across like the network's receptive field (`reports/design/design_table.csv`). The design step fails if `config/detectors.json` disagrees with the calculation. Rejected: values taken from a textbook example without the calculation behind them.

## D6 (2026-11-22): GO and SO in 2-D split the ring along range

The training ring is split into the cells before and after the cell under test in range. Cells level with it in range belong to neither half, so both halves have 120 cells and the closed forms hold exactly. The split axis is a setting (Doppler is the other option). Rejected: four-sided splits (no simple closed form, and the clutter edges studied here run along one axis at a time).

## D7 (2026-11-22): OS rank three quarters of the training cells

$k = \text{round}(0.75N)$, the value suggested by H. Rohling, "Radar CFAR Thresholding in Clutter and Multiple Target Situations," IEEE Trans. Aerospace and Electronic Systems, vol. 19, no. 4, 1983. It tolerates up to $N - k$ interfering targets at a small loss in noise. Other ranks can be set in the config; a sweep of the rank is not part of the results.

## D8 (2026-11-23): edge handling compared, then chosen

Wrap, reflect and truncate are all implemented and compared on noise-only profiles in e03. Reflect raises the false-alarm rate at the first cells to $3.6 \times 10^{-4}$ (CA), $7.0 \times 10^{-4}$ (GO) and $6.4 \times 10^{-4}$ (OS) against a design rate of $10^{-4}$, because the mirrored cells repeat the neighbours of the cell under test, and at cells 3 to 8 it gives almost none, because the mirror puts the cell under test into its own training cells; wrap and truncate hold the design rate (`reports/e03_edges/array_ends.csv`). Choice: truncate along range, with the threshold factor solved for each cell's own number of training cells, and wrap along Doppler, which is periodic. The simulated 2-D comparison counts interior cells only, where the choice makes no difference.

## D9 (2026-12-20): pass rule when many values are compared with theory

About one value in twenty falls outside its 95 % interval by chance, so "every value inside" would fail a correct detector. A family of values passes when the number outside its 95 % interval is at most the 99.9 % point of Binomial($n$, 0.05), and no value lies outside a family-wise 99.9 % interval (p-value below $0.001/n$, Bonferroni). When every cell of a map is counted, the interval uses the number of trials divided by the overdispersion measured between independent maps. Rejected: a fixed share outside, such as 10 % (too loose for large families, too strict for small ones), and intervals that ignore the correlation between neighbouring cells.

## D10 (2026-11-22): the false-alarm rate is matched in two ways

"As designed" uses each detector's own rule for its threshold (Gaussian theory for CFAR, one calibration set for a network), which is what a deployed radar would do. "Matched" resets every threshold per condition on that condition's target-free cells, which no real radar can do, but which separates detecting power from false-alarm control. Both are reported, and every table says which is which.

## D11 (2026-11-22): the networks learn from simulation only

Every network learns from scenes drawn from its seed; the recordings are never used to train one, so the measured comparison is a test of transfer from simulation. Rejected for now: training on tuning-day recordings with the camera-based labels as targets (the labels miss objects, and it would be its own experiment).

## D12 (2026-12-10): training runs a set number of epochs, with no time limit

Training runs the epochs in its config (15), stops early only after 4 epochs without a better validation loss, and keeps the epoch with the lowest validation loss. A time limit would make the trained network depend on how fast and how busy the computer is. Training draws its scenes in order from one seeded generator and saves its state after every epoch, so a stopped run continues where it ended.

## D13 (2026-11-23, fixed before e07 has run): one input change for the network, and when it is kept

The baseline network `cnn_sim` sees log power minus the map's median, so it has to learn local adaptation itself. The variant `cnn_sim_logcfar` sees the log of power over the CA-CFAR background, which builds the CFAR idea into the input; everything else is the same. Rule: the variant is kept only if, on the simulated conditions of e07, it needs less SINR for Pd 0.9 at a matched false-alarm rate in more than half of the 14 conditions and its worst false-alarm rate as designed is no higher (`reports/e07_compare_sim/compare_summary.csv`). Otherwise `cnn_sim` stays the reference and the variant is reported as a trade-off.

Added 2026-12-23, before e07 has run: e07 applies the rule itself (`input_variant_rule.csv` per condition, `input_variant_decision.csv`), and a condition where a network does not reach Pd 0.9 by the top SINR of 40 dB counts as that network needing more. The worst false-alarm rate is the largest over all 14 conditions.

Outcome (2026-12-24, full run of 8004f75): `cnn_sim_logcfar` needed less SINR than `cnn_sim` in 12 of the 14 conditions, but its worst false-alarm rate as designed was $3.60 \times 10^{-4}$ (Weibull $c = 0.6$) against $2.54 \times 10^{-4}$ for `cnn_sim`. The variant is not kept: `cnn_sim` stays the reference, and the log-over-CA input is reported as a trade-off (`reports/e07_compare_sim/input_variant_decision.csv`, [06_results.md](06_results.md) section 6.6). The first full run (9230671, 1,000 targets per level) gave 11 of 14 and the same two rates.

What the rule could not know: three training runs of `cnn_sim` itself spread from 1.80 to 3.90 times the design rate at the same point (D22), and 3.60 lies inside that. The rule compares one training run with one training run, so its second half was decided by a margin smaller than the training spread. The decision stands as written, but it is not evidence that the variant holds the rate less well.

## D14 (2026-11-23): which measured-format network is "the network"

Real movers spread over many Doppler cells (limbs, wheels), which point targets do not do. `cnn_radar_smear` adds Doppler-smeared targets (40 % of targets spread over 0.5 to 2.5 m/s) to the training scenes; everything else is as `cnn_radar`. Rule: both run on the tuning days, and the one that finds more scored labels at OS-CFAR's tuning-day stray rate (`reports/e08_recordings/tuning/matched.csv`) is the network of the summary tables (`network_choice.csv`, written by e08 before it scores the test days). Both are reported on the test days either way.

## D15 (2026-11-22): the recordings are split by day

Every choice made on measured data uses the tuning days, 2019-04-09 and 2019-04-30 (every third frame). The test days, 2019-05-09 and 2019-05-29 (every frame), are scored with thresholds fixed on the tuning days. They are no longer unseen: the earlier Python version scored them once in November 2026 (8,980 frames). The split and the scoring rule (D16) were set before that scoring, and no threshold is set on these days, but the MATLAB run repeats a test whose outcome is roughly known. Neighbouring frames of one recording are nearly the same scene, so a split by frame would leak.

## D16 (2026-11-23): how detections on the recordings are scored

Every detector decides on the same candidates: 3 x 3 local maxima of the power map from 1 to 27.6 m. Each detector gives each candidate a statistic scaled so that its design point is one number (CFAR: power over the design threshold, detection above 1; network: logit minus its calibrated threshold, above 0; chip-style: margin in dB, no design point). A scored label is a pedestrian, cyclist or car moving at 0.5 m/s or more, 1 to 27.6 m away and within 50 degrees of boresight. It is found when a candidate above threshold lies inside its range gate (1.5 m, cars 2.5 m) and within 1.0 m/s of its labelled radial speed, with the difference folded into the unambiguous interval of $\pm 8.08$ m/s. A candidate moving at 0.3 m/s or more that matches no label at all, scored or not, is a stray detection; a label without a fitted speed matches on range alone. Settings: `config/recordings.json`. The speed tolerance is fixed at 1.0 m/s before scoring; e08 reports found and stray at 0.5 to 1.5 m/s on the tuning days so its effect can be seen (`tolerance.csv`).

## D17 (2026-11-26): operating points on the recordings, set on the tuning days

The true false-alarm rate of the recordings is unknown, so detectors are compared at an equal stray rate, at two points: OS-CFAR's own stray rate at its design threshold, and a strict 3 stray detections per frame, which shows whether the order of the detectors holds when few stray detections are allowed. Each detector's thresholds for both points are set on the tuning days (`matched_thresholds.csv`) and used unchanged on the test days. Two readings of the test days were added after the earlier version had scored them, as checks that choose nothing: every detector read at exactly the same stray rates (0.5 to 10 per frame, thresholds set on the test days), and the same thresholds scored again with a label found only by a moving detection. Differences in found get a paired bootstrap interval that resamples whole recordings (2,000 draws, seed 2034). Rejected: one design threshold per detector only (the network's calibration on simulated maps would then decide the result).

## D18 (2026-11-22): a radar-chip style detector as a practical reference

Radar chips commonly run CFAR as separate 1-D passes on log power. `chipCaso` does that (smallest-of in range, cell averaging in Doppler) and is scored on the recordings beside the others. It has no closed-form false-alarm rate, so its threshold is only ever set from data and it takes no part in the theory checks.

## D19 (2026-11-22): what the comparison claims

F. Yavuz, "Radar Target Detection with CNN," EUSIPCO 2021, already compares CA, GO, SO and OS-CFAR with a CNN at a nominal false-alarm rate in K and Weibull clutter. This project does not claim that comparison as new. Its weight goes on what that work does not do: closed-form checks of every detector first, false-alarm drift on a clutter family outside a network's training data (`cnn_sim_konly` tested on Weibull clutter), comparison at a matched false-alarm rate, and measured automotive maps scored against labels.

## D20 (2026-12-19): every figure is drawn by the step that computes its numbers

Each figure is drawn in MATLAB by the step that computes the numbers in it, in one style (`cfardet.report.figureStyle`, one colour and marker per detector), and saved as a 150 dpi PNG beside the CSV it comes from. Every number in the README is read from a file in `reports/`. Rejected: drawing figures from numbers typed into a script, and figures made outside the run.

## D21 (2026-12-23, before e06 and e07 have run): the simulation study is published first

The recordings archive could not be fetched: twice (2026-12-20 and 2026-12-23) its download link was over its daily quota and served a small web page instead, which the fetch detected and deleted. The other copy of the dataset needs a paid subscription. The simulation study does not depend on the recordings: the three simulation-study networks are trained on simulated one-look maps only and never read the noise floor that e05 measures, and e07 uses only those networks. So training is split into two steps, `e06_train` (simulation-study networks, no recordings needed) and `e06_train_radar` (measured-format networks, after e05), and the README pictures into `e11_visuals` (from e07) and `e11_visuals_recordings`. The first release reports the design, e01 to e04 and the simulated comparison (e06, e07); the recordings evaluation (e05, e06_train_radar, e08 to e10) follows in an update, under rules D14 to D17. A copy of the recordings is on the author's laptop, but every MATLAB run is made in MATLAB Online, which could not fetch them; moving about 16 GB there was put off. Rejected: training the measured-format networks now on a design value in place of the measured floor (they could not be scored without the recordings anyway, and the floor would then be chosen without the data it describes), and waiting for the archive with nothing published.

## D22 (2026-12-24, after the first e07 results): the comparison is put on equal footing

The first run of e07 compared CFAR thresholds from Gaussian-noise theory with network thresholds set on maps that contain K and Weibull clutter. That measures the calibration as much as the detector. These changes were made after seeing those results, and after a small trial outside MATLAB (not reported) in which a shared calibration removed a large part of CA-CFAR's extra false alarms in spiky clutter:

- **Shared calibration.** Every classic detector also gets one threshold set on the reference network's own calibration maps: same seed, same scenes, same cells, same rate. The step finds the network's threshold again on those maps and fails if it differs from the stored one. As designed, shared and matched are all reported, and the README leads with shared.
- **Two more classic detectors.** Log-t CFAR (Goldstein, 1973), whose false-alarm rate does not depend on the Weibull shape in pure Weibull clutter, and CA-CFAR along Doppler, because three conditions have clutter that is uniform along Doppler and the 2-D window is a poor match for it.
- **More targets and intervals.** 4,000 targets per SINR level in place of 1,000, and a 95 % bootstrap interval for every SINR and for its difference from the reference network, resampling whole maps. A difference whose interval contains 0 is called a tie.
- **Three training runs.** `cnn_sim` is trained again from seeds 2041 and 2051. The tables keep the first run (seed 2031) as the reference, whichever is best, and `training_spread.csv` gives the range over the three.
- **Stronger training targets.** `cnn_sim_strong` trains on targets up to 40 dB, the top of the test range, in place of 25 dB. It is reported as a separate experiment and does not replace `cnn_sim`.
- **Example maps.** The scene of the first README figure (clutter, seed, target cells and SINRs) is written in `config/compare_sim.json` before it has been drawn, and is kept however it turns out. A small trial run then showed a fault in the figure around it: the classic detector was picked as the one with the lowest worst false-alarm rate, and the pick was SO-CFAR, whose calibrated threshold is so high that it found 2 of the 8 targets, while CA-CFAR with the same calibration found all 8 with no false alarm, as the network did. Nothing is picked now. The figure always shows CA-CFAR with both thresholds, log-t CFAR and the network; the first map stays, and a second one puts the same seed and targets in the spikiest Weibull clutter of the test, where the trial gave most detectors, the network included, their highest false-alarm rate. `scene_counts.csv` lists every detector on both maps.

Outcome (2026-12-24, full run of 8004f75, [06_results.md](06_results.md) section 6.6): the shared calibration removed most of CFAR's extra false alarms (OS from 851 to 53.7 times the design rate in Weibull clutter of shape 0.6, CA from 241 to 30.4), so most of the first gap was calibration. The network still has the lowest worst rate of the detectors that detect well (2.54 times; 1.80 and 3.90 for the two repeat runs). CA-CFAR along Doppler needs less signal than the network in two of the three conditions with changing clutter power, which the first version, without that detector, had credited to the network alone.

The rule for D13 is applied to the new numbers unchanged. Rejected: dropping the as-designed comparison (it is what a radar with textbook thresholds gets), and choosing the best of the three training runs.
