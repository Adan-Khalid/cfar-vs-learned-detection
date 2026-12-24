# CFAR versus Learned Detection in Radar Clutter

**The standard radar detectors (CFAR, constant false-alarm rate) and a small neural network, compared on equal terms in MATLAB, on simulated radar maps where every target is known.**

![MATLAB R2026b](https://img.shields.io/badge/MATLAB-R2026b-blue)
![License: MIT](https://img.shields.io/badge/license-MIT-green)
[![CI](https://github.com/Adan-Khalid/cfar-vs-learned-detection/actions/workflows/ci.yml/badge.svg)](https://github.com/Adan-Khalid/cfar-vs-learned-detection/actions/workflows/ci.yml)

A radar must pick out real targets without raising too many false alarms. Clutter makes that hard: it is the unwanted echo from ground, sea or road, and spiky clutter has rare, very strong echoes that look like targets. Here six CFAR detectors and a network of 9,457 parameters are scored in 14 kinds of noise and clutter. With one fixed threshold, the network's false-alarm rate stayed below 4 times the design rate in all three training runs (2.54 times in the reference run). Five of the six CFAR detectors reached 12.9 to 53.7 times, and the sixth stayed low only because its threshold was too high to be useful. The price: in the spikiest clutter, at equal false-alarm rates, the network needs about 3 dB more signal than cell-averaging CFAR (CA-CFAR), the usual baseline.

<p align="center">
  <img src="assets/hero.png" alt="Eight range-Doppler maps with the same eight targets, in two kinds of clutter (rows) and for four detectors (columns). In K clutter, CA-CFAR with its noise threshold finds 8 of 8 targets with 7 false alarms, calibrated CA-CFAR 8 with none, log-t CFAR 7 with none and the network 8 with none. In the spikier Weibull clutter they find 8, 7, 7 and 4 targets with 68, 10, 8 and 2 false alarms" width="900">
</p>
<p align="center"><em>The same eight targets of fixed strength in two simulated clutters. Column 1 uses the textbook noise threshold; columns 2 to 4 set the threshold on the same calibration maps. In spiky clutter (bottom) the network raises the fewest false alarms and also misses the most targets. One map is only an example.</em></p>

**Scope of this version.** Every result here comes from simulation with known truth. The code for measured 77 GHz car radar recordings is included (reader, two networks in the radar's own map format, scoring against labels, held-out test days) but has not been run on the recordings yet, so no measured result is reported. An earlier, unpublished Python version of the study came first; what that means is under Limitations.

## Results at a glance

Simulated one-look 64 x 64 maps, design false-alarm rate $10^{-4}$. "Signal" is the target's power over the mean power of noise plus clutter in its cell. Clutter is 20 dB above the noise, and target strength fluctuates (Swerling 1). Best of these four in bold.

| Measure | CA-CFAR (baseline) | CA-CFAR along Doppler | Log-t CFAR | Network (`cnn_sim`) |
| --- | --- | --- | --- | --- |
| Worst false-alarm rate in 14 conditions, thresholds from one shared calibration (times the design rate) | 30.4 | 12.9 | 15.8 | **2.54** (1.80 to 3.90 over three training runs) |
| Signal for 90 % detection in plain noise, same thresholds | 26.2 dB | 31.1 dB | 23.5 dB | **21.4 dB** |
| Signal for 90 % detection in the spikiest Weibull clutter, equal false-alarm rates | **32.6 dB** | 36.6 dB | 33.2 dB | 35.6 dB |
| Signal for 90 % detection where each range cell has its own clutter power, equal false-alarm rates | 24.2 dB | **19.9 dB** | 25.1 dB | 21.6 dB |

Sources: [compare_summary.csv](reports/e07_compare_sim/compare_summary.csv), [shared_calibration.csv](reports/e07_compare_sim/shared_calibration.csv) and [training_spread.csv](reports/e07_compare_sim/training_spread.csv). No test map was used for training, validation or calibration, and all detectors in a condition are scored on the same maps and targets.

What this means for someone choosing a detector:

- **The threshold must be fixed before the clutter is known:** the network was the steadiest choice here, on clutter of the kinds it was trained on.
- **The clutter can be measured first, and is the same over the map:** CA-CFAR with a threshold set on it is simpler, far cheaper and more sensitive. With its textbook threshold it is not safe in spiky clutter, however uniform.
- **The clutter power is known to stay constant along one axis, with only noise-like speckle on top:** a CA-CFAR window along that axis beat the network, with nothing but its textbook threshold. The same window fails when a clutter band crosses it.

## The problem

A radar decides, cell by cell in its range-Doppler map, whether a cell holds a target or only noise and clutter. CFAR detectors set each cell's threshold from its neighbours, so the false-alarm rate stays at the design value as long as the background is the Gaussian noise the threshold was designed for. Sea, ground and road clutter is spikier than that, and the threshold then lets through far more false alarms than designed. A small convolutional network can learn its own background estimate from examples, but nothing guarantees its false-alarm rate.

Comparing the two is easy to get wrong, because it is natural to set a network's threshold on clutter and a CFAR threshold from noise theory. The first version of this study did exactly that: it gave 851 times the design rate for OS-CFAR against 2.54 for the network. With both thresholds set on the same maps OS-CFAR drops to 53.7, so most of those false alarms came from the calibration, not the detector. The comparison was redone on that basis ([docs/DECISIONS.md](docs/DECISIONS.md), D22).

The question itself is not new: F. Yavuz ("Radar Target Detection with CNN", EUSIPCO 2021) compared CA, GO, SO and OS-CFAR with a CNN in K and Weibull clutter. This repository adds checks against closed forms before any comparison, a calibration shared by all detectors, two classic detectors suited to these clutters, repeated training runs and intervals on the detection results ([docs/RESEARCH_LOG.md](docs/RESEARCH_LOG.md)).

## Approach

```mermaid
flowchart LR
    req["Requirements<br/>Pfa 1e-4, Pd 0.9"] --> design["Design calculations<br/>window, guard cells, OS rank"]
    design --> cfar["CFAR detectors<br/>CA, GO, SO, OS, log-t"]
    theory["Closed forms<br/>Pfa, Pd, CFAR loss"] --> checks
    cfar --> checks["Checks against theory<br/>Gaussian noise"]
    clutter["K and Weibull clutter<br/>checked against their tails"] --> sim["Simulated maps<br/>drawn on the fly"]
    sim --> cnn["CNN<br/>9,457 parameters"]
    sim --> cal["Calibration maps<br/>one threshold per detector"]
    cfar --> cal
    cnn --> cal
    cal --> compare["Comparison<br/>14 conditions, same maps"]
    checks --> out["reports/ and README"]
    compare --> out
```

The work follows one engineering order, and so do the docs:

1. Theory: closed forms for the false-alarm rate, detection probability and CFAR loss of CA, GO, SO and OS-CFAR ([docs/01_theory.md](docs/01_theory.md)).
2. Design calculations: the window, guard cells and OS rank follow from the requirements ([docs/02_design.md](docs/02_design.md), [design/design_calculations.m](design/design_calculations.m)).
3. Block diagram, which is also the code layout: one subpackage of `+cfardet` per block ([docs/03_block_diagram.md](docs/03_block_diagram.md), [docs/04_implementation.md](docs/04_implementation.md)).
4. Verification, known truth first: unit tests, then CA, GO, SO and OS-CFAR against their closed forms with a pass rule for a family of many values fixed in advance ([docs/05_verification.md](docs/05_verification.md)).
5. Results: the detectors in K and Weibull clutter, and against the networks on simulated maps ([docs/06_results.md](docs/06_results.md)).

**Classic detectors.** CA, GO, SO and OS-CFAR on a 21 x 13 cell window (248 training cells), CA-CFAR with 24 cells along Doppler only, and log-t CFAR (Goldstein, 1973), whose false-alarm rate does not depend on the shape of pure Weibull clutter. All but log-t have closed forms to check against; log-t gets its noise threshold from simulation.

**Networks.** All have the same 9,457 parameters. `cnn_sim` is the reference. Three variants each change one thing: the input (`cnn_sim_logcfar`), no Weibull clutter in training (`cnn_sim_konly`), and stronger training targets (`cnn_sim_strong`). Two more runs repeat `cnn_sim` from other seeds.

**Three readings of every comparison.** *As designed*: CFAR thresholds from noise theory. *Shared calibration*: every detector gets one threshold; CFAR takes it from the reference network's own calibration maps. (The two repeat runs draw calibration maps from their own seeds, and `cnn_sim_konly` calibrates without Weibull clutter.) *Matched*: every threshold is set on the condition's own clutter for the same false-alarm rate, which no real radar can do but which separates detecting power from false-alarm control.

The maths, design choices and rejected alternatives are in [docs/LEARNING.md](docs/LEARNING.md) and [docs/DECISIONS.md](docs/DECISIONS.md).

## Results

### CFAR against theory first

<p align="center">
  <img src="reports/e01_theory/pd_curves.png" alt="Probability of detection against SNR for CA, GO, SO and OS-CFAR with 24 training cells, Swerling 0 and Swerling 1 targets: closed-form lines through Monte Carlo markers, with the ideal detector dashed" width="760">
</p>
<p align="center"><em>Detection against SNR at a false-alarm rate of 1e-4 with 24 training cells: closed-form lines, Monte Carlo markers, the detector that knows the noise level dashed.</em></p>

In Gaussian noise every measured rate agrees with its closed form under the pass rule: 96 false-alarm rates and 528 detection values, in 1-D and 2-D windows ([reports/e01_theory/checks.csv](reports/e01_theory/checks.csv)). With 24 training cells, the extra SNR each detector needs over the ideal one for 90 % detection of a Swerling 1 target (its CFAR loss) is 0.86 dB for CA, 1.01 dB for GO, 1.45 dB for SO and 1.28 dB for OS ([reports/e01_theory/cfar_loss.csv](reports/e01_theory/cfar_loss.csv)). The clutter generators match their closed-form tails, and the edge, close-target and drift studies are in [docs/06_results.md](docs/06_results.md), sections 6.3 to 6.5.

### One threshold for every kind of clutter

<p align="center">
  <img src="assets/clutter_curves.png" alt="Two panels against the Weibull clutter shape, every detector with one threshold from the same calibration maps. Left: in the spikiest clutter the false-alarm rate of the four CFAR detectors rises above 1e-3 and the network's stays near the design rate of 1e-4. Right: the network needs the least signal in noise-like clutter and the most in the spikiest" width="900">
</p>
<p align="center"><em>Every threshold set once, on the same calibration maps. Left: false-alarm rate. Right: signal needed for 90 % detection. Neither panel is meaningful without the other: a detector can buy a low curve on one side by giving up the other.</em></p>

### Detection at equal false-alarm rates

<p align="center">
  <img src="reports/e07_compare_sim/compare_matched_sinr.png" alt="Bar chart with 95 % intervals of the SINR needed for 90 % detection at a matched false-alarm rate of 1e-4 for CA-CFAR, OS-CFAR, CA-CFAR along Doppler, log-t CFAR and the network in each of 14 simulated conditions" width="900">
</p>
<p align="center"><em>SINR for 90 % detection with every threshold set for 1e-4 on the condition's own clutter, with 95 % intervals. CA and OS-CFAR need less in uniform spiky clutter; the network or the window along Doppler needs less where the clutter power changes along range or in a band.</em></p>

All 14 conditions, from [compare_summary.csv](reports/e07_compare_sim/compare_summary.csv) (settings: [config/compare_sim.json](config/compare_sim.json), networks: [config/learned.json](config/learned.json)). Each condition uses 5 million target-free cells and 4,000 targets per SINR level. The columns marked "rate" give the false-alarm rate with the shared calibration as a multiple of $10^{-4}$; 0 means no false alarm in 5 million cells. The columns marked "dB" give the SINR for 90 % detection at a matched rate. "CA Doppler" is CA-CFAR along Doppler.

| Condition | CA (rate) | CA Doppler (rate) | Log-t (rate) | CNN (rate) | CA (dB) | CA Doppler (dB) | Log-t (dB) | CNN (dB) |
| --- | --- | --- | --- | --- | --- | --- | --- | --- |
| Noise | 0 | 0 | < 0.01 | 0.136 | 19.7 | 20.4 | 20.1 | 20.1 |
| K $\nu = 0.5$ | 1.27 | 0.0320 | 0.0900 | 0.378 | 26.2 | 27.9 | 26.7 | 27.9 |
| K $\nu = 1$ | 0.124 | 0 | 0.152 | 1.06 | 24.7 | 25.9 | 25.0 | 25.9 |
| K $\nu = 2$ | < 0.01 | 0 | 0.200 | 1.58 | 22.9 | 23.8 | 23.3 | 23.9 |
| K $\nu = 5$ | 0 | 0 | 0.0780 | 1.14 | 21.5 | 22.4 | 22.0 | 22.3 |
| K $\nu = 20$ | 0 | 0 | 0.0200 | 0.338 | 19.9 | 20.7 | 20.4 | 20.5 |
| K $\nu = 1$, texture per range cell | 0.0960 | 0 | 0.278 | 0.460 | 24.2 | 19.9 | 25.1 | 21.6 |
| Weibull $c = 0.6$ | 30.4 | 12.9 | 15.8 | 2.54 | 32.6 | 36.6 | 33.2 | 35.6 |
| Weibull $c = 0.8$ | 8.64 | 1.20 | 1.11 | 0.586 | 28.8 | 31.5 | 29.2 | 31.3 |
| Weibull $c = 1.0$ | 1.17 | 0.0340 | 0.0960 | 0.328 | 26.2 | 28.2 | 26.7 | 28.5 |
| Weibull $c = 1.4$ | < 0.01 | 0 | < 0.01 | 0.298 | 22.2 | 23.8 | 22.8 | 23.7 |
| Weibull $c = 2.0$ | 0 | 0 | 0 | 0.164 | 19.4 | 19.9 | 19.7 | 19.7 |
| Range edge | 0 | 0 | < 0.01 | 0.0380 | 27.2 | 20.5 | 25.8 | 20.9 |
| Doppler band | 0.332 | 0 | < 0.01 | 0.140 | 23.9 | 32.9 | 23.0 | 22.2 |

What the results show (GO, SO, OS, the as-designed thresholds, the other networks and all intervals are in [docs/06_results.md](docs/06_results.md), section 6.6):

- **With one threshold for all clutter, only the network never rose far above the design rate and still detected.** It lies between 0.0380 and 2.54 times the design rate. That is a statement about the worst case: in five of the 14 conditions another detector is closer to the design rate. In the spikiest Weibull clutter CA-CFAR reaches 30.4, OS 53.7, log-t 15.8 and CA along Doppler 12.9 times. (Log-t is immune to the shape of pure Weibull clutter; the receiver noise in these maps is the likely reason it still drifts, which was not tested separately.) On the clutter of the bottom row of the first figure, the four detectors shown there average 98.7, 12.5, 6.49 and 1.04 false alarms per map ([scene_counts.csv](reports/e11_visuals/scene_counts.csv)). SO-CFAR never exceeds the design rate, but its threshold is so high that it needs 39.1 dB in plain noise.
- **The CFAR detectors pay for that calibration in quiet conditions.** One threshold has to cover the spikiest maps, so in plain noise CA-CFAR needs 26.2 dB in place of the 19.7 dB of a matched threshold. The network needs 21.4 dB.
- **In spiky clutter CFAR detects better.** At a matched rate CA-CFAR needs less signal than the network in noise and in all ten uniform K and Weibull conditions, from 0.35 dB (Weibull shape 2) to 3.1 dB (shape 0.6), and every 95 % interval of the difference excludes zero. With the shared calibration it also needs less in K clutter of shape 0.5 and in Weibull clutter of shapes 0.6 to 1.0. At K shape 0.5 and Weibull shape 1.0 it does so close to the design rate (1.27 and 1.17 times), at Weibull shapes 0.6 and 0.8 with 30.4 and 8.64 times that rate.
- **Where the clutter power changes inside the 2-D window, the shape of the window decides.** The network needs 1.7 to 6.3 dB less than CA-CFAR there. CA-CFAR along Doppler needs 1.7 dB less than the network when texture changes along range and 0.43 dB less at the range edge, and its textbook threshold holds the design rate in both (0.990 and 0.932 times). In a Doppler band it needs 32.9 dB and the network 22.2 dB. The network stays within 1.8 dB of the best detector in all three cases; every CFAR detector is more than 4.6 dB behind in one of them.
- **Training matters.** Three runs that differ only in the seed give a worst rate of 1.80, 2.54 and 3.90 times. The network that never saw Weibull clutter reaches 11.1 times. Training on targets up to 40 dB in place of 25 dB did not close the gap in spiky clutter.
- **One input change was tested under a rule written before the first MATLAB run, and not kept.** The log-over-CA input needed less SINR in 12 of 14 conditions, but its worst rate was higher (3.60 against 2.54 times). That margin is smaller than the spread between training runs, so the rule keeps the simpler network without showing that the variant is really less steady (DECISIONS D13).

Among CA, GO, SO and OS none wins everywhere either: OS copes best with close targets, and GO holds the false-alarm rate best at a clutter edge ([docs/06_results.md](docs/06_results.md), section 6.4).

## Quickstart

```bash
git clone https://github.com/Adan-Khalid/cfar-vs-learned-detection.git
cd cfar-vs-learned-detection
```

Then, in MATLAB R2026b, from the repository folder:

```matlab
run_all('quick')   % design, tests, e01 to e04 with fewer trials, run-time prediction (reports/quick/)
run_all('full')    % the published results (reports/, assets/); run it again to resume after a stop
```

To run only the unit tests:

```matlab
addpath('src', 'tests'); results = runTestSuite('base'); table(results)
```

The theory, clutter and detector code needs base MATLAB only. Training and scoring the networks need the Deep Learning Toolbox. Everything runs on the CPU: the full simulation study took about 80 minutes on 8 cores in MATLAB Online ([reports/progress_log.csv](reports/progress_log.csv)).

`run_all` does three things to keep long runs manageable:

- It skips a step that passed with the same code and settings.
- It keeps partial results of long steps.
- It logs every step in `reports/progress_log.csv`.

Without the recordings, `run_all('full')` ends with `RESULT: INCOMPLETE` and lists the recordings steps it skipped. That is the expected result for this version. In MATLAB Online, unzip the code into `tempdir` and run it there. Finished steps are copied to MATLAB Drive as they are made (folders in [config/paths.json](config/paths.json)), so a run that stops carries on.

## Data

This version needs no download: every result is simulated from fixed seeds in [config/](config).

The recordings update uses the University of Washington raw ADC recordings of a TI AWR1843 radar:

| Dataset | Size | Licence | Citation |
| --- | --- | --- | --- |
| [Raw ADC Data of 77GHz MMWave radar for Automotive Object Detection](https://github.com/Xiangyu-Gao/Raw_ADC_radar_dataset_for_automotive_object_detection) | about 16 GB zipped | CC BY 4.0 | Gao, Luo, Xing, Roy, Liu, IEEE DataPort, 2022, doi 10.21227/xm40-jx59 |

`run_all('full', download=true)` fetches the archive when a step needs it. Download steps are in [data/README.md](data/README.md), and source, licence and known limits in [docs/DATA_CARD.md](docs/DATA_CARD.md). No recordings are in this repository.

## Limitations and next steps

- Everything here is simulated, so it holds for these simulation models: independent speckle, a chosen texture model, one look and point targets. Real clutter changes from look to look and has spatial structure beyond the few cases simulated here.
- The calibration maps and the test conditions come from the same clutter families, for the networks and for CFAR alike. The one exception is `cnn_sim_konly` on Weibull clutter. What happens when a radar is calibrated on the wrong clutter is not measured here.
- A matched threshold needs the statistics of the clutter actually present, which a radar does not have in advance. The matched results show detecting power, not what a deployed detector achieves.
- The 95 % intervals are for the SINR values and cover the random test maps and targets. They cover neither the training nor the draw of the calibration maps, and the false-alarm rates in the table have no interval. The network was trained and calibrated three times, which shows a spread but is too few to bound it. The CFAR detectors were calibrated once, so their worst rates (12.9 to 53.7 times) would also move with other calibration maps; by how much is not measured.
- All clutter tests are at 20 dB clutter over noise, and no two test targets share a window, so close targets are untested for the network.
- No CFAR detector that estimates the clutter's shape and adapts its multiplier was tested. The network also sees more than the CFAR windows do: 21 x 21 cells and the median of the whole map, against 248 or 24 cells.
- Texture drawn independently for every Doppler cell, which includes the spikiest case above, is the least physical one: real clutter texture is shared along Doppler. Where such clutter fills the whole map, the window along Doppler does best; where it fills only a band of Doppler cells, the same window does worst.
- A network costs 9,376 multiply-adds per cell, far more than a CFAR detector. Timing on measured maps comes with the recordings update.
- An earlier, unpublished Python version of this study ran the simulated comparison and scored the recordings, test days included, in November 2026. The choices here were made with its results known, and the evaluation on recordings will repeat a test whose outcome is roughly known, not a blind one. [docs/DECISIONS.md](docs/DECISIONS.md) (introduction and D14 to D17) says which rules came before that scoring and which after.
- Next is the recordings evaluation: thresholds and the choice between the two measured-format networks are set on two tuning days, then scored on the two other days. A candidate research question that follows from these results is whether a CFAR-like adaptive threshold on the network's output can combine its false-alarm control with CFAR's sensitivity.

## Tool experience summary

- **MATLAB (base):** closed forms, design calculations, CA, GO, SO and OS-CFAR in 1-D and 2-D, log-t CFAR in 2-D, K and Weibull clutter, Monte Carlo with intervals, a family pass rule and a paired bootstrap, written from the equations ([src/+cfardet](src/+cfardet)).
- **Deep Learning Toolbox:** a dilated convolutional detector trained on scenes drawn on the fly, with its threshold calibrated to a false-alarm rate and its training repeated from other seeds ([src/+cfardet/+learn](src/+cfardet/+learn), [tests/TestLearn.m](tests/TestLearn.m), [reports/e06_train](reports/e06_train)).
- **matlab.unittest:** one test class per block, checked against closed forms and direct loops ([tests/](tests), results in [reports/tests/test_results.csv](reports/tests/test_results.csv)).
- **Resumable pipeline:** step checksums of code and settings, partial results and copies to MATLAB Drive ([run_all.m](run_all.m)).
- **MISS_HIT:** style and lint ([miss_hit.cfg](miss_hit.cfg)).
- **GitHub Actions with the MATLAB actions:** base tests and MISS_HIT on every push ([.github/workflows/ci.yml](.github/workflows/ci.yml)).

## Citation and licence

If this repository helps your work, please cite it with [CITATION.cff](CITATION.cff), and cite the dataset authors above for anything that uses the recordings.

Code: MIT ([LICENSE](LICENSE)). The recordings keep their own licence, CC BY 4.0.

**Author:** Adan Khalid
