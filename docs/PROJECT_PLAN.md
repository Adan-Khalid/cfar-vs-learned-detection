# Project plan

## The question in plain words

A radar decides, cell by cell in its range-Doppler map, whether a cell holds a target or only noise and clutter. A fixed threshold fails as soon as the background level changes, so radars use CFAR (constant false-alarm rate) detectors: each cell is compared with an estimate of the background taken from its neighbours. Four classic ways to form that estimate are cell averaging (CA), greatest-of (GO), smallest-of (SO) and ordered statistic (OS). Each keeps its design false-alarm rate only in the background it was designed for, usually Gaussian noise. A small convolutional network can learn its own background estimate, but its false-alarm rate has no closed form.

This project measures, with theory checks first, where each CFAR detector and a learned detector keep their false-alarm rate, how much they detect when the false-alarm rate is matched, and (in an update) whether the results hold on measured 77 GHz automotive radar maps.

## End picture

- Every CFAR detector checked against its closed-form Pfa, Pd and CFAR loss, with intervals and a pass rule stated in advance.
- The false-alarm rate of each detector against the clutter shape (K-distributed and Weibull), with the design value as a line, for the CFAR detectors and for networks trained on simulated clutter, one of them on K clutter only.
- Detection at a matched false-alarm rate, so that a detector is not rewarded for simply firing more.
- The same detectors on measured range-Doppler maps, thresholds set on some recording days and scored on others (the update).

## Non-goals

- No hardware. Simulated results hold for the simulation models; the measured part uses recordings from a public dataset.
- No new CFAR detector and no novelty claim. Open questions stay candidate research questions in [RESEARCH_LOG.md](RESEARCH_LOG.md).
- No tracking, no angle estimation, no large networks and no GPU: the network trains on a CPU.

## Order of work

1. Theory ([01_theory.md](01_theory.md)) and design calculations from the requirements ([02_design.md](02_design.md), `design/design_calculations.m`).
2. Block diagram, which is also the code layout ([03_block_diagram.md](03_block_diagram.md)).
3. MATLAB implementation, one subpackage of `+cfardet` per block ([04_implementation.md](04_implementation.md)).
4. Verification, known truth first: unit tests, then Monte Carlo checks against theory (e01 to e04), then the networks on simulated maps (e06, e07), then the recordings (e05, e08 to e10) ([05_verification.md](05_verification.md)).
5. Results and documentation ([06_results.md](06_results.md), README).

## Baselines and comparisons

- Baseline: CA-CFAR designed for Gaussian noise. GO, SO and OS are the classic alternatives, each with a known weakness (masking, edges, cost).
- Two more classic detectors, for the clutter that hurts CA-CFAR most: log-t CFAR (Weibull clutter) and CA-CFAR along Doppler (clutter that is uniform along Doppler).
- Learned detector: `cnn_sim`, trained three times, with three single changes tested against it: `cnn_sim_logcfar` (input change, kept only under rule D13), `cnn_sim_konly` (training clutter change, to test a clutter family it never saw) and `cnn_sim_strong` (training targets up to the top of the test range).
- Every comparison is reported three ways: thresholds as designed, one threshold per detector from a shared calibration (D22), and thresholds matched to the same false-alarm rate on the condition's own clutter (D10).

## Acceptance

- Each step ends with a `checks.csv` of pass checks with the rule beside each, and `run_all` ends with one result line.
- Every number in the README comes from a file in `reports/` written by a step of `run_all`.
- Rules that choose between networks or set operating points on the recordings are written in [DECISIONS.md](DECISIONS.md) before the results they act on exist.

## Risks

- The recordings archive is hosted with a daily download quota (DECISIONS D21); the simulation study does not depend on it.
- A network calibrated on simulated maps can drift on measured maps; this is why the recordings evaluation sets every threshold on separate tuning days.
- Monte Carlo at Pfa $10^{-4}$ needs millions of trials per point; the steps keep partial results so that a stopped run carries on.
