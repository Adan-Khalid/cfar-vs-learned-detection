# Data card

Two sources: simulated scenes made by this repository, and measured recordings from a public dataset.

## 1. Simulated scenes

| Item | Value |
| --- | --- |
| Made by | `src/+cfardet/+clutter` and `src/+cfardet/+sim`, from the seeds in `config/` |
| Content | square-law power profiles (1-D) and range-Doppler maps (2-D) with noise, K-distributed or Weibull clutter, clutter edges, and Swerling 0 or 1 point targets; a second format mimics the measured radar (128 x 255 cells, 8 channels, Hann windows, zero-Doppler clutter ridge) |
| Truth | every target's cell is known exactly; target-free cells give the false-alarm counts |
| Licence | generated data, MIT with the code |
| Limits | idealised physics: independent speckle, a chosen texture model, point targets; the measured recordings test how far this carries |

## 2. Measured recordings

| Item | Value |
| --- | --- |
| Name | Raw ADC Data of 77GHz MMWave radar for Automotive Object Detection |
| Authors | Gao, Luo, Xing, Roy, Liu (University of Washington) |
| Publisher, year | IEEE DataPort, 2022 |
| DOI | 10.21227/xm40-jx59 |
| Tools repository | https://github.com/Xiangyu-Gao/Raw_ADC_radar_dataset_for_automotive_object_detection |
| Version used | `Automotive.zip`, 15,798,165,115 bytes (14.71 GiB), from the Google Drive link in the tools repository README (file id `1OfqXXgoFg6xRYZkRqPJye4cQ29Fomh3l`); 22 recordings, 19,754 radar frames, top folder `Automotive/` |
| Licence | Creative Commons Attribution 4.0 (CC BY 4.0), as linked on the IEEE DataPort record |
| Access | Google Drive link: no sign-in. IEEE DataPort: subscription. |
| How it is read | `cfardet.data.fetchRecordings` downloads the archive into the data folder of `config/paths.json`, checks its exact size and counts the recordings and radar frames in its table of contents; each step unpacks one recording at a time (radar frames and labels only) and deletes it after use; nothing from it enters git |

Source, licence, size and access were checked on the dataset pages on 2026-11-16, 2026-11-19 and again on 2026-12-20 (the Google Drive file id in the code is the one the tools repository README links to).

Citations requested by the authors:

- X. Gao, Y. Luo, G. Xing, S. Roy, H. Liu, "Raw ADC Data of 77GHz MMWave radar for Automotive Object Detection", IEEE DataPort, 2022, doi 10.21227/xm40-jx59.
- X. Gao, G. Xing, S. Roy, H. Liu, "RAMP-CNN: A Novel Neural Network for Enhanced Automotive Radar Object Recognition", IEEE Sensors Journal, vol. 21, no. 4, pp. 5119-5132, 2021, doi 10.1109/JSEN.2020.3036047.

### Sensor and frame

| Item | Value | Source |
| --- | --- | --- |
| Radar | TI AWR1843 board, 77 GHz FMCW | dataset README |
| Antennas | 2 transmit, 4 receive, time-division MIMO: 8 virtual channels | dataset README |
| Frame | one MAT file per frame, variable `adcData`, 128 samples x 255 chirp loops x 4 RX x 2 TX, complex | dataset README, checked on load (`cfardet.data.loadFrame`) |
| Frame rate | 30 per second | dataset `config.py`, `config/radar.json` |
| Range cell, maximum range | 0.223 m, 28.6 m (complex sampling) | `cfardet.data.radarParams` from `config/radar.json` |
| Speed cell, maximum speed | 0.063 m/s, ±8.08 m/s | same |
| Labels | one CSV per frame: uid (track), class, px (lateral, m), py (forward, m), wid, len | dataset README |

### Content and split

- 22 recordings of about 30 s on four days in 2019 (campus, road, parking lot, daytime), each about 900 frames, from a parked radar.
- Split by recording day (`config/recordings.json`): 2019-04-09 (6 recordings) and 2019-04-30 (6) for every choice; 2019-05-09 (5) and 2019-05-29 (5) for the test. An earlier Python version of this study scored the test days once in November 2026 (DECISIONS D15).
- Labels come from a camera-based detector with a depth estimate and manual correction (RAMP-CNN paper). They are reference positions with their own error, not survey truth, and some road users are unlabelled. A few recordings have one to three fewer label files than radar frames.

### Checks on measured maps

`experiments/e05_measured_noise.m` measures the noise floor against range, the statistics of cells away from targets and the zero-Doppler ridge, and the correlation of neighbouring cells, on every 30th frame of the tuning days. Its numbers are in `reports/e05_noise/` after the full run.

### Known limits

- Daytime, one campus area, 2019, parked radar.
- Horizontal virtual array only; angle is not used in this project.
- Research and education use.
