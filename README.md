# CFAR versus Learned Detection in Noise and K-Distributed Clutter

**The four classic CFAR detectors, each checked against its closed forms, compared with a 9,457-parameter convolutional network on simulated radar maps in K and Weibull clutter, built and tested in MATLAB. With thresholds set in advance, OS-CFAR's false-alarm rate in spiky Weibull clutter rises to 851 times the design value and the network's to 2.54 times. CFAR's threshold comes from Gaussian-noise theory, the network's from maps with the same kinds of clutter, so this gap shows what that calibration is worth as much as what the network is worth. In the same clutter, with every threshold matched to the same false-alarm rate, OS-CFAR reaches 90 % detection at 32.8 dB SINR and the network needs 36.1 dB.**

![MATLAB R2026b](https://img.shields.io/badge/MATLAB-R2026b-blue)
![License: MIT](https://img.shields.io/badge/license-MIT-green)
[![CI](https://github.com/Adan-Khalid/cfar-vs-learned-detection/actions/workflows/ci.yml/badge.svg)](https://github.com/Adan-Khalid/cfar-vs-learned-detection/actions/workflows/ci.yml)

<p align="center">
  <img src="assets/hero.png" alt="Two panels against the Weibull clutter shape: on the left the false-alarm rate of four CFAR detectors and three networks with their thresholds as designed, CFAR far above the dashed design rate of 1e-4 in spiky clutter and the networks close to it; on the right the SINR each needs for 90 % detection when all thresholds give the same false-alarm rate, CFAR lower than the networks" width="900">
</p>
<p align="center"><em>Simulated 64 x 64 maps in Weibull clutter 20 dB above noise. Left: with thresholds as designed, CFAR's false alarms (Gaussian-noise thresholds) rise up to 851 times the design rate as the clutter gets spikier; the networks (thresholds calibrated on clutter) reach 2.54 to 11.1 times. Right: with every threshold set for the same false-alarm rate, CFAR needs less signal than the networks.</em></p>

**Scope of this version.** Every result here comes from simulation with known truth. The code for measured 77 GHz car radar recordings is included: the reader, two networks in the radar's own map format, scoring against labels and held-out test days. It has not been run on the recordings yet, so no measured result is reported. An earlier, unpublished Python version of this study did score them once, test days included, in November 2026, so the MATLAB evaluation will repeat a test whose outcome is roughly known, not a blind one. [docs/DECISIONS.md](docs/DECISIONS.md) (D14 to D17) says which rules came before that scoring and which after.

## Results at a glance

Simulated one-look 64 x 64 maps, design false-alarm rate $10^{-4}$, Swerling 1 targets. The baseline is CA-CFAR designed for Gaussian noise; "best other CFAR" is the best of GO, SO and OS.

| Condition | Measure | CA-CFAR (baseline) | Best other CFAR | Network (`cnn_sim`) | Source |
| --- | --- | --- | --- | --- | --- |
| Gaussian noise | SINR for 90 % detection, matched false-alarm rate | **19.3 dB** | 19.4 dB (GO) | 19.8 dB | `reports/e07_compare_sim/compare_summary.csv` |
| Weibull clutter, shape 0.6 | False-alarm rate with thresholds as designed, times the design rate | 241 | 207 (GO) | **2.54** | same |
| Weibull clutter, shape 0.6 | SINR for 90 % detection, matched false-alarm rate | 33.2 dB | **32.8 dB** (OS) | 36.1 dB | same |
| K clutter, shape 1, texture changing along range | SINR for 90 % detection, matched false-alarm rate | 24.4 dB | 25.1 dB (OS) | **21.3 dB** | same |

The networks were trained, validated and calibrated on maps from other seeds than the test maps, and every detector in a condition is scored on the same maps and targets. The network's wins come where the clutter power changes inside the 2-D CFAR window, a structure its training scenes contained. A CFAR window shaped to that structure is not tested here.

## The problem

A radar decides, cell by cell in its range-Doppler map, whether a cell holds a target or only noise and clutter. CFAR detectors set each cell's threshold from its neighbours, so the false-alarm rate stays at the design value as long as the background is the Gaussian noise the threshold was designed for. Sea, ground and road clutter is spikier than that, and the threshold then lets through far more false alarms than designed. A small convolutional network can learn its own background estimate from examples, but nothing guarantees its false-alarm rate on clutter it was not trained on. Choosing between the two needs both measured the same way: false alarms with the thresholds as designed, and detection when every threshold gives the same false-alarm rate. The comparison itself is not new: F. Yavuz ("Radar Target Detection with CNN", EUSIPCO 2021) compared the same four CFAR detectors with a CNN in K and Weibull clutter. This repository adds closed-form checks of every detector, false-alarm drift outside a network's training clutter and detection at a matched rate ([docs/RESEARCH_LOG.md](docs/RESEARCH_LOG.md)).

## Approach

```mermaid
flowchart LR
    req["Requirements<br/>Pfa 1e-4, Pd 0.9"] --> design["Design calculations<br/>window, guard cells, OS rank"]
    design --> cfar["CA, GO, SO, OS-CFAR<br/>1-D and 2-D"]
    theory["Closed forms<br/>Pfa, Pd, CFAR loss"] --> checks
    cfar --> checks["Checks against theory<br/>Gaussian noise"]
    clutter["K and Weibull clutter<br/>checked against their tails"] --> drift["False-alarm drift and<br/>matched detection"]
    cfar --> drift
    sim["Simulated maps<br/>drawn on the fly"] --> cnn["CNN, 9,457 parameters<br/>threshold calibrated"]
    cnn --> compare["CFAR against the networks<br/>14 simulated conditions"]
    cfar --> compare
    drift --> out["reports/ and README"]
    compare --> out
    checks --> out
```

The work follows one engineering order, and so do the docs:

1. Theory: closed forms for the false-alarm rate, detection probability and CFAR loss of all four detectors ([docs/01_theory.md](docs/01_theory.md)).
2. Design calculations: the window, guard cells and OS rank follow from the requirements ([docs/02_design.md](docs/02_design.md), [design/design_calculations.m](design/design_calculations.m)).
3. Block diagram, which is also the code layout: one subpackage of `+cfardet` per block ([docs/03_block_diagram.md](docs/03_block_diagram.md), [docs/04_implementation.md](docs/04_implementation.md)).
4. Verification, known truth first: unit tests, then every detector against its closed forms with a pass rule for a family of many values fixed in advance ([docs/05_verification.md](docs/05_verification.md)).
5. Results: the same detectors in K and Weibull clutter, and against three networks trained on simulated maps ([docs/06_results.md](docs/06_results.md)).

The three networks are `cnn_sim` (input: log power minus the map's median), `cnn_sim_logcfar` (input: log power over the CA-CFAR background) and `cnn_sim_konly` (trained without Weibull clutter, to test a clutter family it never saw). Every comparison is read two ways. "As designed" uses each detector's own threshold rule: Gaussian theory for CFAR, one calibration set for a network. "Matched" sets every threshold on the condition's own clutter for the same false-alarm rate, which no real radar can do but which separates detecting power from false-alarm control. The maths, design choices and rejected alternatives are in [docs/LEARNING.md](docs/LEARNING.md) and [docs/DECISIONS.md](docs/DECISIONS.md).

## Results

### Every detector against theory first

<p align="center">
  <img src="reports/e01_theory/pd_curves.png" alt="Probability of detection against SNR for CA, GO, SO and OS-CFAR with 24 training cells, Swerling 0 and Swerling 1 targets: closed-form lines through Monte Carlo markers, with the ideal detector dashed" width="760">
</p>
<p align="center"><em>Detection against SNR at a false-alarm rate of 1e-4 with 24 training cells: closed-form lines, Monte Carlo markers, the detector that knows the noise level dashed.</em></p>

In Gaussian noise every measured rate agrees with its closed form under the pass rule: 96 false-alarm rates and 528 detection values, in 1-D and 2-D windows ([reports/e01_theory/checks.csv](reports/e01_theory/checks.csv)). With 24 training cells, the extra SNR each detector needs over the ideal one for 90 % detection of a Swerling 1 target (its CFAR loss) is 0.86 dB for CA, 1.01 dB for GO, 1.45 dB for SO and 1.28 dB for OS ([reports/e01_theory/cfar_loss.csv](reports/e01_theory/cfar_loss.csv)). The clutter generators match their closed-form tails, and the edge, close-target and drift studies are in [docs/06_results.md](docs/06_results.md), sections 6.3 to 6.5.

### CFAR against the networks in simulated clutter

<p align="center">
  <img src="reports/e07_compare_sim/compare_matched_sinr.png" alt="Bar chart of the SINR needed for 90 % detection at a matched false-alarm rate of 1e-4 for the four CFAR detectors and the three networks in each of 14 simulated conditions" width="900">
</p>
<p align="center"><em>SINR for 90 % detection with every threshold set for 1e-4 on the condition's own clutter. CFAR is lower in uniform spiky clutter, and the networks are lower where the clutter power changes along range or in a Doppler band.</em></p>

All 14 conditions for CA-CFAR, OS-CFAR and `cnn_sim`, from [reports/e07_compare_sim/compare_summary.csv](reports/e07_compare_sim/compare_summary.csv) (config: [config/compare_sim.json](config/compare_sim.json), networks: [config/learned.json](config/learned.json)). Each condition uses 5 million target-free cells and 1,000 targets per SINR level. The first three columns give the false-alarm rate with thresholds as designed, as a multiple of $10^{-4}$. The last three give the SINR in dB for 90 % detection at a matched rate.

| Condition | CA | OS | CNN | CA | OS | CNN |
| --- | --- | --- | --- | --- | --- | --- |
| Noise | 0.956 | 0.998 | 0.136 | 19.3 | 19.5 | 19.8 |
| K $\nu = 0.5$ | 137 | 276 | 0.378 | 26.4 | 26.4 | 28.2 |
| K $\nu = 1$ | 74.0 | 122 | 1.06 | 24.3 | 24.4 | 26.0 |
| K $\nu = 2$ | 34.8 | 49.9 | 1.58 | 22.9 | 22.8 | 24.0 |
| K $\nu = 5$ | 11.9 | 14.8 | 1.14 | 21.1 | 21.0 | 22.1 |
| K $\nu = 20$ | 2.98 | 3.21 | 0.338 | 20.9 | 20.9 | 21.0 |
| K $\nu = 1$, texture per range cell | 73.2 | 123 | 0.460 | 24.4 | 25.1 | 21.3 |
| Weibull $c = 0.6$ | 241 | 851 | 2.54 | 33.2 | 32.8 | 36.1 |
| Weibull $c = 0.8$ | 200 | 512 | 0.586 | 29.4 | 29.4 | 31.0 |
| Weibull $c = 1.0$ | 137 | 275 | 0.328 | 25.6 | 25.6 | 27.4 |
| Weibull $c = 1.4$ | 36.7 | 52.3 | 0.298 | 22.6 | 22.6 | 23.7 |
| Weibull $c = 2.0$ | 1.07 | 1.05 | 0.164 | 19.3 | 19.3 | 19.7 |
| Range edge | 6.31 | 5.68 | 0.0380 | 27.4 | 21.2 | 20.5 |
| Doppler band | 57.6 | 116 | 0.140 | 23.8 | 25.6 | 22.0 |

What the table shows (GO, SO and the other two networks are in [docs/06_results.md](docs/06_results.md), section 6.6):

- **As designed, false alarms drift far more with CFAR than with the networks.** CFAR's rate rises with spikiness, up to 851 times the design rate. `cnn_sim` lies between 0.0380 and 2.54 times it, and where it is far below, it pays in detection: 21.0 dB in noise as designed against 19.8 dB matched. The network trained without Weibull clutter reaches 11.1 times in the spikiest Weibull clutter, a family it never saw. The two kinds of threshold are not on equal footing: CFAR's assumes Gaussian noise, the network's was set on maps that contain these clutter families.
- **At a matched rate, CFAR is the more sensitive in uniform spiky clutter.** The best CFAR detector needs less SINR than `cnn_sim` in every K and Weibull condition with texture drawn per cell, from 0.12 dB (K shape 20, within the spread) to 3.3 dB (Weibull shape 0.6). In noise the gap is small (19.3 dB against 19.8 dB).
- **Where the clutter power changes inside the window, the networks need less SINR than these four detectors with this one 21 x 13 cell window:** texture changing along range, a range edge (by 0.71 dB, close to the spread) and a Doppler band. Along Doppler the first two are uniform, so a CFAR window along Doppler would suit them better; it is not tested here.
- **One input change was tested under a rule written before this run, and not kept.** The log-over-CA input needed less SINR than `cnn_sim` in 11 of 14 conditions, but its worst as-designed false-alarm rate was higher (3.60 against 2.54 times the design), so `cnn_sim` stays the reference ([reports/e07_compare_sim/input_variant_decision.csv](reports/e07_compare_sim/input_variant_decision.csv), DECISIONS D13).
- **Precision.** K clutter of shape 0.5 and Weibull clutter of shape 1 have the same intensity distribution. Here they give the same CFAR false-alarm rates (137 times the design for CA in both), while their SINR values differ by up to about 1 dB for all detectors alike, because every detector in a condition shares the same targets. Differences between detectors in one condition are much tighter than that, but a few tenths of a dB is still within the spread.

Among the classic detectors none wins everywhere either: OS copes best with close targets, and GO holds the false-alarm rate best at a clutter edge ([docs/06_results.md](docs/06_results.md), section 6.4).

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

The theory, clutter and detector code needs base MATLAB only. Training and scoring the networks need the Deep Learning Toolbox. Everything runs on the CPU.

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
- The networks are tested on clutter families and structures that were in their training mix. The one exception is `cnn_sim_konly` on Weibull clutter. How a network copes with a structure it never saw is not measured here.
- A matched threshold needs the statistics of the clutter actually present, which a radar does not have in advance. The matched results show detecting power, not what a deployed detector achieves.
- Absolute SINR values carry close to 1 dB of Monte Carlo spread from one condition to the next, and no interval is given for them.
- Each network was trained once, from one seed. Another training run would give other false-alarm rates, so 2.54 times is one draw, not a bound.
- The training targets go up to 25 dB SINR, while in spiky clutter the networks are scored up to 40 dB. Part of CFAR's lead there may come from that.
- Texture drawn independently for every Doppler cell, the case behind the headline, is the least physical one: real clutter texture is shared along Doppler.
- A network costs 9,376 multiply-adds per cell, far more than a CFAR detector. Timing on measured maps comes with the recordings update.
- Next is the recordings evaluation: thresholds and the choice between the two measured-format networks are set on two tuning days, then scored on the two other days. A candidate research question that follows from these results is whether a CFAR-like adaptive threshold on the network's output can combine its false-alarm control with CFAR's sensitivity.

## Tool experience summary

- **MATLAB (base):** closed forms, design calculations, CA, GO, SO and OS-CFAR in 1-D and 2-D, K and Weibull clutter, Monte Carlo with intervals and a family pass rule, written from the equations ([src/+cfardet](src/+cfardet)).
- **Deep Learning Toolbox:** a dilated convolutional detector trained on scenes drawn on the fly, with its threshold calibrated to a false-alarm rate ([src/+cfardet/+learn](src/+cfardet/+learn), [tests/TestLearn.m](tests/TestLearn.m), [reports/e06_train](reports/e06_train)).
- **matlab.unittest:** one test class per block, checked against closed forms and direct loops ([tests/](tests), results in [reports/tests/test_results.csv](reports/tests/test_results.csv)).
- **Resumable pipeline:** step checksums of code and settings, partial results and copies to MATLAB Drive ([run_all.m](run_all.m)).
- **MISS_HIT:** style and lint ([miss_hit.cfg](miss_hit.cfg)).
- **GitHub Actions with the MATLAB actions:** base tests and MISS_HIT on every push ([.github/workflows/ci.yml](.github/workflows/ci.yml)).

## Citation and licence

If this repository helps your work, please cite it with [CITATION.cff](CITATION.cff), and cite the dataset authors above for anything that uses the recordings.

Code: MIT ([LICENSE](LICENSE)). The recordings keep their own licence, CC BY 4.0.

**Author:** Adan Khalid
