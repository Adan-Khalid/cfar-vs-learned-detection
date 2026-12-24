# Research log

What was checked before building, with sources and dates. Nothing here claims novelty: open questions are written as candidate research questions until the literature supports more.

## 1. Classic references (checked 2026-11-22)

DOIs checked against Crossref (`https://api.crossref.org/works/<doi>`); the RCA Review paper, which has no DOI, on the scanned issue's contents page.

| Topic | Reference | Used for |
| --- | --- | --- |
| CA-CFAR | H. M. Finn, R. S. Johnson, "Adaptive Detection Mode with Threshold Control as a Function of Spatially Sampled Clutter-Level Estimates," RCA Review, vol. 29, no. 3, pp. 414-464, Sept. 1968 (contents page: https://worldradiohistory.com/ARCHIVE-RCA/RCA-Review/RCA-Review-1968-09.pdf) | the cell-averaging detector |
| SO-CFAR | G. V. Trunk, "Range Resolution of Targets Using Automatic Detectors," IEEE TAES, vol. AES-14, no. 5, pp. 750-755, 1978, doi 10.1109/TAES.1978.308625 | smallest-of selection for close targets |
| GO-CFAR | V. Hansen, J. Sawyers, "Detectability Loss Due to 'Greatest Of' Selection in a Cell-Averaging CFAR," IEEE TAES, vol. AES-16, no. 1, pp. 115-118, 1980, doi 10.1109/TAES.1980.308885 | greatest-of selection and its loss |
| GO and SO with interferers | M. Weiss, "Analysis of Some Modified Cell-Averaging CFAR Processors in Multiple-Target Situations," IEEE TAES, vol. AES-18, no. 1, pp. 102-114, 1982, doi 10.1109/TAES.1982.309210 | GO and SO in multiple-target scenes (the closed forms used here are derived in [LEARNING.md](LEARNING.md) section 3, so they do not rest on this paper) |
| OS-CFAR | H. Rohling, "Radar CFAR Thresholding in Clutter and Multiple Target Situations," IEEE TAES, vol. AES-19, no. 4, pp. 608-621, 1983, doi 10.1109/TAES.1983.309350 | ordered-statistic detector, rank choice |
| Non-homogeneous backgrounds | P. P. Gandhi, S. A. Kassam, "Analysis of CFAR processors in nonhomogeneous background," IEEE TAES, vol. 24, no. 4, pp. 427-445, 1988, doi 10.1109/7.7185 | clutter edges and interferers for CA, GO, SO, OS |
| Swerling targets | P. Swerling, "Probability of detection for fluctuating targets," IRE Trans. Information Theory, vol. IT-6, no. 2, pp. 269-308, 1960, doi 10.1109/TIT.1960.1057561 | Swerling 0 and 1 models |
| K-distributed clutter | K. D. Ward, "Compound representation of high resolution sea clutter," Electronics Letters, vol. 17, no. 16, pp. 561-563, 1981, doi 10.1049/el:19810394 | compound Gaussian model (texture times speckle) |
| K clutter and noise | S. Watts, "Radar Detection Prediction in K-Distributed Sea Clutter and Thermal Noise," IEEE TAES, vol. AES-23, no. 1, pp. 40-45, 1987, doi 10.1109/TAES.1987.313334 | detection in K clutter plus noise |
| K distribution book | K. D. Ward, R. J. A. Tough, S. Watts, *Sea Clutter: Scattering, the K Distribution and Radar Performance*, 2nd ed., IET, 2013, doi 10.1049/PBRA025E | reference for the K model and shape values |
| Weibull clutter | D. C. Schleher, "Radar Detection in Weibull Clutter," IEEE TAES, vol. AES-12, no. 6, pp. 736-743, 1976, doi 10.1109/TAES.1976.308352 | Weibull clutter model |
| Textbook | M. A. Richards, *Fundamentals of Radar Signal Processing*, 2nd ed., McGraw-Hill, 2014, ISBN 978-0-07-179832-7; CFAR is chapter 7 in the author's table of contents (https://mrichards.ece.gatech.edu/?p=174, which does not state the edition; a 3rd edition appeared in 2022) | CFAR derivations and CFAR loss |
| Intervals | C. J. Clopper, E. S. Pearson, "The use of confidence or fiducial limits illustrated in the case of the binomial," Biometrika, vol. 26, no. 4, pp. 404-413, 1934, doi 10.1093/biomet/26.4.404 | exact binomial intervals for Pfa and Pd |

Added 2026-12-24: G. B. Goldstein, "False-Alarm Regulation in Log-Normal and Weibull Clutter," IEEE Trans. Aerospace and Electronic Systems, vol. AES-9, no. 1, pp. 84-92, 1973, doi 10.1109/TAES.1973.309705 (DOI checked against Crossref; paper not read). Source of the log-t detector. Its independence of the Weibull shape is derived in [01_theory.md](01_theory.md) and tested in `TestDetect`, not taken from the paper.

## 2. Closest work on learned detectors against CFAR (checked 2026-11-22)

DOIs checked against Crossref; the five closest (Yavuz, Feintuch et al., Roldan et al., Rohling above, Diskin et al.) were checked twice. "Read" means the full text was read; "abstract" means only the abstract or listing.

| Work | What it does | Limit relative to this project |
| --- | --- | --- |
| F. Yavuz, "Radar Target Detection with CNN," EUSIPCO 2021, pp. 1581-1585, doi 10.23919/EUSIPCO54536.2021.9616316 (read: https://eurasip.org/Proceedings/Eusipco/Eusipco2021/pdfs/0001581.pdf) | CNN on simulated pulse-Doppler range-Doppler patches; Weibull (shape 1, 2) and K (shape 3, 15) clutter, clutter edges, multiple targets; compared with 2-D CA, SO, GO and OS-CFAR at a nominal Pfa of $10^{-3}$; CNN threshold chosen to give $10^{-3}$ (it averages $1.5 \times 10^{-3}$) | **The closest work: the same detector family and both clutter families.** Test data come from the training scenario; no clutter shape or family outside training; no closed-form checks; no measured data |
| S. Feintuch, H. Permuter, I. Bilik, J. Tabrikian, "Neural Network-Based Multi-Target Detection within Correlated Heavy-Tailed Clutter," IEEE TAES, 2023, doi 10.1109/TAES.2023.3264448 (read: arXiv 2210.12042) | network detector on range-Doppler data in correlated K-distributed clutter (trained on $\nu$ from 0.1 to 1.5) and recorded IPIX sea clutter; compared with CA-CFAR, trimmed-mean CFAR and ANMF at Pfa $5 \times 10^{-4}$; checks achieved against desired Pfa for $\nu$ = 0.2, 0.5, 1 | K clutter only, test shapes inside the training range; no GO, SO or OS; maritime, not automotive |
| I. Roldan, A. Palffy, J. F. P. Kooij, D. M. Gavrila, F. Fioranelli, A. Yarovoy, "A Deep Automotive Radar Detector Using the RaDelft Dataset," IEEE Trans. Radar Systems, vol. 2, pp. 1062-1075, 2024, doi 10.1109/TRS.2024.3485578 (arXiv 2406.04723) | detector trained on measured automotive radar data with lidar as the label, compared with CFAR on Pd, Pfa and Chamfer distance | no clutter-distribution study, no theory checks |
| D. Brodeski, I. Bilik, R. Giryes, "Deep Radar Detector," IEEE RadarConf 2019, doi 10.1109/RADAR.2019.8835792 (arXiv 1906.12187) | network detector on measured automotive raw data, trained on calibration data with augmentation, compared with classical detection | no clutter-model study, no matched-Pfa CFAR comparison |
| T. Diskin, Y. Beer, U. Okun, A. Wiesel, "CFARnet: Deep learning for target detection with constant false alarm rate," Signal Processing, vol. 223, 109543, 2024, doi 10.1016/j.sigpro.2024.109543 (arXiv 2208.02474) | trains networks under a CFAR constraint; shows the constrained Bayes detector approaches the GLRT | generic and hyperspectral tests, not range-Doppler CFAR variants or radar recordings |
| Q. Qu, W. Liu, J. Wang, B. Li, N. Liu, Y.-L. Wang, "Enhanced CNN-based Small Target Detection in Sea Clutter with Controllable False Alarm," IEEE Sensors Journal, 2023, doi 10.1109/JSEN.2023.3259953 (found 2026-11-26 through its public code repository, quqizhe-whu/ADN; paper not read) | CNN detector for small targets in sea clutter whose false-alarm rate is controlled, according to the title and repository README | maritime, a single detector rather than the CFAR family; the repository holds the network code only. To read before any claim about learned detectors and false-alarm control |
| Q. Liang, Y. Cai, J. Mo, M. Tao, "CFARNet: Learning-Based High-Resolution Multi-Target Detection for Rainbow Beam Radar," arXiv 2505.10150, 2025 (found 2026-11-26 through its public code repository, SJTU-WirelessAI-Lab/CFARNet; paper not read) | a CNN that takes the place of the CFAR detector for multi-target detection in rainbow-beam radar, according to the repository README | a different radar type; not about the CFAR family in clutter or about false-alarm drift. To read before any claim |
| A. Coluccia, A. Fascista, G. Ricci, "CFAR Feature Plane: A Novel Framework for the Analysis and Design of Radar Detectors," IEEE TSP, vol. 68, pp. 3903-3916, 2020, doi 10.1109/TSP.2020.3000952 | adaptive detectors seen as classifiers in a plane where CFAR holds by construction | not a CNN on range-Doppler maps; no clutter-shape study |
| C.-H. Lin et al., "DL-CFAR: A Novel CFAR Target Detection Method Based on Deep Learning," IEEE VTC2019-Fall, doi 10.1109/VTCFall.2019.8891420 (abstract) | learns the CFAR background level to avoid masking; compared with CA and OS | simulation only |
| L. Wang, J. Tang, Q. Liao, "A Study on Radar Target Detection Based on Deep Neural Networks," IEEE Sensors Letters, vol. 3, no. 3, 2019, doi 10.1109/LSENS.2019.2896072 (abstract) | CNN detector against traditional detectors | noise only (as described by Yavuz) |
| J. Akhtar, K. E. Olsen, "GO-CFAR Trained Neural Network Target Detectors," IEEE RadarConf 2019, doi 10.1109/RADAR.2019.8835765; J. Akhtar, "Training of Neural Network Target Detectors Mentored by SO-CFAR," EUSIPCO 2020, doi 10.23919/Eusipco47968.2020.9287495 (abstracts) | networks trained on CFAR decisions, fewer false alarms than the mentor CFAR | data and clutter model not verified |

Not verified, so not used: M. V. Carretero, R. Harmanny, R. Trommel, "Smart-CFAR" (EuRAD 2019; only a listing found). The English-language sources I found gave no further deep detector tested in K-distributed clutter. The search did not cover IEEE Xplore full text or Chinese-language journals.

## 3. Candidate research question

The comparison itself is not new: Yavuz (2021) already compares CA, GO, SO, OS-CFAR and a CNN at a nominal false-alarm rate in K and Weibull clutter, and Feintuch et al. (2023) check a network's achieved false-alarm rate in K clutter inside its training range. This repository therefore does not claim to be first at the comparison. Three things were not found together in any checked paper:

1. the false-alarm drift of a learned detector on clutter it never saw in training (a Weibull family when trained on K only; shapes outside the training range), measured with intervals against the CFAR family's drift;
2. a CFAR family that is first checked against closed-form Pfa and Pd, so the comparison rests on detectors that match theory wherever theory exists;
3. the same detectors on measured 77 GHz automotive range-Doppler maps, compared by operating curves against labels. (the recordings evaluation is added in an update; see DECISIONS D21)

**Candidate research question:** does a small CNN detector trained on simulated clutter keep its false-alarm rate on clutter shapes, clutter families and measured automotive maps outside its training data, and what does it gain over OS-CFAR at a matched false-alarm rate? It stays a candidate: a fuller search (IEEE Xplore full text, 2024 to 2026 radar conferences) has not been done, so the README claims nothing here as new. A search of public code repositories on 2026-11-26 added Qu et al. (2023) and Liang et al. (2025) above and found no repository that compares a learned detector's false-alarm rate outside its training clutter with that of CA, GO, SO and OS-CFAR (the CFARnet code of Diskin et al. compares with GLRT-type adaptive detectors instead).

## 4. Tools and products

- **TI mmWave SDK (the software of the AWR1843 that made the recordings).** TI mmWave SDK 3.6 LTS user guide, `cfarCfg` command (p. 27, https://dr-download-cdn.ti.com/software-development/software-development-kit-sdk/MD-PIrUeCYr3X/03.06.00.00-LTS/mmwave_sdk_user_guide.pdf): CFAR modes CA, CAGO and CASO only, no OS mode; range and Doppler are separate 1-D passes; the divisor is a power of two; the library's CFAR routines take logarithmic samples. This is why a chip-style detector (`cfardet.detect.chipCaso`, DECISIONS D18) is scored on the recordings beside the four CFAR detectors.
- **MATLAB `phased.CFARDetector2D`** (Phased Array System Toolbox, https://www.mathworks.com/help/phased/ref/phased.cfardetector2d-system-object.html): CA, GOCA, SOCA and OS. Not used: the detectors here are written in base MATLAB and checked against closed forms (DECISIONS D1, D3), so they run on any MATLAB installation, including the CI runner.
- **Deep Learning Toolbox:** the network (`cfardet.learn`) is the only part that needs a toolbox; its steps and tests are tagged and skipped without it.

## 5. Theory pre-checks (2026-11-22)

Done before the design, to make sure the closed forms behave as expected: a scratch Monte Carlo (independent cells, square-law, one look) agreed with each closed-form value below. The repository's own checks, with intervals, are e01 to e04 (`reports/e01_theory/` to `reports/e04_drift/`, summarised in [05_verification.md](05_verification.md)).

| Check | Setting | Closed form |
| --- | --- | --- |
| Pd Swerling 1, SNR 15 dB, design Pfa $10^{-3}$ | CA, GO, SO, OS ($N = 16$, $k = 12$) | 0.7690, 0.7621, 0.7365, 0.7475 |
| Pd Swerling 0, SNR 12 dB | CA (Marcum Q averaged over the noise estimate) | 0.9228 |
| Required SNR, Pd 0.9, Pfa $10^{-4}$, known noise | Swerling 0, Swerling 1 | 11.75 dB, 19.37 dB |
| CA-CFAR loss at the same point | $N$ = 8, 16, 24, 32, 64 (Swerling 0) | 2.83, 1.33, 0.87, 0.65, 0.32 dB |
| K-distribution CCDF | $\nu = 0.5$, $P(z > 10)$ | $1.142 \times 10^{-2}$ |
| K-distribution CCDF | $\nu = 5$, $P(z > 10)$ | $8.19 \times 10^{-4}$ |

The scratch run also showed the false-alarm rate of Gaussian-designed CA and OS-CFAR rising sharply in spiky K and Weibull clutter, OS-CFAR most. That made the drift study (e04) and the same question for the network (e07) worth doing.

## 6. Public code search (2026-11-26, 2026-12-19, 2026-12-23)

GitHub searches with generic keywords (CFAR, learned or CNN detector, K and Weibull clutter, MATLAB CFAR). Read from each repository's README; claims there are the authors', not checked here.

| Repository | What it does, according to its README | Relation to this project |
| --- | --- | --- |
| tzvid/CFARnet (code of Diskin et al. above) | networks trained under a CFAR constraint | compares with GLRT-type adaptive detectors, not the CFAR family on range-Doppler maps |
| SJTU-WirelessAI-Lab/CFARNet (code of Liang et al. above) | a CNN in place of CFAR for rainbow-beam radar | different radar type |
| quqizhe-whu/ADN (code of Qu et al. above) | CNN small-target detector in sea clutter, network code only | maritime, one detector |
| every1320/xband-radar-ai (found 2026-12-23) | simulated X-band FMCW MIMO radar; a dilated fully convolutional network of about 9.4 thousand parameters against CA and OS-CFAR (after clutter removal) at Pfa $10^{-4}$, besides angle and classification stages | closest in network size and operating point; simulation only, no GO or SO, no closed-form checks of the CFAR detectors and no study of clutter shapes or families outside training, as far as its README shows |
| AbdullahArif04/ai-drone-detection (found 2026-12-23) | a small U-Net against CA-CFAR on drone range-Doppler maps, trained on simulation and fine-tuned on measured recordings | one CFAR type; fine-tuned on measured data |
| mohamad-mahayni1/radar-mti-cfar | pulse-Doppler chain with CA and OS-CFAR and acceptance checks against closed forms | no GO or SO, no clutter families, no learned detector |
| paulchen2713/DL_CFAR | attempted reproduction of DL-CFAR; its README says it does not work | nothing reusable |

None of these, as far as their READMEs show, measures a learned detector's false-alarm rate on clutter outside its training data against CA, GO, SO and OS-CFAR checked against theory. This is a statement about public code found by these searches, not about the literature, so the candidate research question above stays a candidate.
