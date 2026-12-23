# 3. Block diagram

Each block is one subpackage of `+cfardet` (in `src/`), and each experiment in `experiments/` joins blocks into one result. Tests in `tests/` follow the same blocks.

```mermaid
flowchart LR
    subgraph inputs["Inputs"]
        cfg["config/*.json<br/>design/design_calculations.m"]
        rec[("Measured recordings<br/>adcData frames, labels")]
    end
    subgraph scenes["Scenes"]
        clutter["+clutter<br/>K and Weibull clutter, tails"]
        sim["+sim<br/>1-D profiles, 2-D maps,<br/>radar-format maps"]
        data["+data<br/>recordings reader,<br/>range-Doppler map"]
    end
    subgraph detectors["Detectors"]
        theory["+theory<br/>Pfa, Pd, threshold factor,<br/>CFAR loss"]
        detect["+detect<br/>CA, GO, SO, OS in 1-D and 2-D"]
        learn["+learn<br/>CNN: input transform, training,<br/>threshold calibration"]
    end
    subgraph scoring["Scoring and output"]
        evalb["+eval<br/>rates with intervals, matching,<br/>operating curves"]
        report["+report<br/>figures, GIFs, progress log"]
    end
    cfg --> sim
    cfg --> theory
    clutter --> sim
    rec --> data
    theory --> detect
    sim --> detect
    sim --> learn
    data --> detect
    data --> learn
    detect --> evalb
    learn --> evalb
    data --> evalb
    evalb --> report
    report --> out["reports/<br/>CSV, PNG, GIF"]
```

| Block | Folder | Main functions | Checked by |
| --- | --- | --- | --- |
| Theory | `src/+cfardet/+theory` | `pfa`, `pd`, `alphaFor`, `cfarLossDb`, `requiredSnrDb` and the closed forms | `tests/TestTheory.m`, against `design/design_calculations.m` and closed forms |
| Clutter | `src/+cfardet/+clutter` | `kTexture`, `weibullAmplitude`, `clutterComplex`, `kCcdf`, `weibullCcdf`, random draws | `tests/TestClutter.m`, generator tails against closed forms |
| Scenes | `src/+cfardet/+sim` | `sceneSpec`, `makeScenes` (1-D and 2-D), `radarScene` (measured format) | `tests/TestSim.m`, known-truth targets and powers |
| Recordings | `src/+cfardet/+data` | `fetchRecordings`, `listRecordings`, `openRecording`, `loadFrame`, `loadLabels`, `rangeDopplerPower`, `labelRadialSpeeds` | `tests/TestData.m` (tone at a known range and speed lands in its cell; recordings tests tagged) |
| Detectors | `src/+cfardet/+detect` | `cfar1d`, `cfar2d`, `localMaxima2d`, `chipCaso` | `tests/TestDetect.m`, against direct loops and theory |
| Learned detector | `src/+cfardet/+learn` | `cnnLayers`, `transform`, `simSampler`, `radarSampler`, `trainCnn`, `scoreMaps`, `calibrateThreshold` | `tests/TestLearn.m` (tagged: needs the Deep Learning Toolbox) |
| Scoring | `src/+cfardet/+eval` | `clopperPearson`, `wilson`, `rateTable`, `checkRates`, `familyPass`, `requiredLevel`, `matchDetections`, `scoreFrame` | `tests/TestEval.m`, hand-worked cases |
| Output | `src/+cfardet/+report` | `figureStyle`, `saveFigure`, `writeGif`, `checkTable`, `outDir`, `fingerprint` | `tests/TestReport.m`; used by every experiment and by `run_all.m` |

## Experiments (run in this order by `run_all`)

| Step | Experiment | Blocks | Needs |
| --- | --- | --- | --- |
| design | `design/design_calculations.m` | closed forms only | base MATLAB |
| e01 | `e01_theory_checks`: Pfa, Pd, ROC and CFAR loss in Gaussian noise against theory | theory, sim, detect, eval | base MATLAB |
| e02 | `e02_clutter_models`: K and Weibull generator tails against the closed forms | clutter, eval | base MATLAB |
| e03 | `e03_edges_masking`: clutter edges, close targets, array edges (1-D) | sim, detect, eval | base MATLAB |
| e04 | `e04_clutter_drift`: false-alarm drift and matched-rate detection in clutter (1-D) | clutter, sim, detect, eval | base MATLAB |
| e05 | `e05_measured_noise`: noise floor, cell statistics and correlation on the tuning days | data, sim, eval | recordings |
| e06 (`e06_train`) | `e06_train_cnn(mode, 'sim')`: train and calibrate the three simulation-study networks | sim, learn | Deep Learning Toolbox |
| e07 | `e07_compare_sim`: CFAR detectors against the networks on simulated 2-D maps, and the input-variant rule (D13) | sim, detect, learn, eval | Deep Learning Toolbox; e06 |
| e06 (`e06_train_radar`) | `e06_train_cnn(mode, 'radar')`: train and calibrate the two measured-format networks | sim, learn | Deep Learning Toolbox; e05 |
| e08 | `e08_recordings`: every detector on the tuning and test recordings, scored against the labels | data, detect, learn, eval | recordings, Deep Learning Toolbox |
| e09 | `e09_recordings_checks`: equal-stray readings, scoring-rule check, measured beside simulated maps | data, sim, eval | recordings; e08 |
| e10 | `e10_timing`: processing time per detector per measured map, on one thread | data, detect, learn | recordings, Deep Learning Toolbox; e06 (measured format) |
| e11 (`e11_visuals`) | `e11_visuals(mode, 'sim')`: README hero figure and repository picture from the simulated comparison | report | e06, e07 |
| e11 (`e11_visuals_recordings`) | `e11_visuals(mode, 'recordings')`: figures, animation and repository picture with the measured results | data, detect, learn, report | recordings, Deep Learning Toolbox; e07 to e09 |
| budget | `run_budget` (quick run only): times one unit of each costly part and predicts the length of every full-run step | sim, detect, learn, data | base MATLAB; the network rows need the Deep Learning Toolbox |

`run_all('quick')` runs the design calculations, the base-MATLAB tests, e01 to e04 with fewer trials and the budget step (minutes, no data). `run_all('full')` runs every step at full size and can be stopped and resumed; without the recordings it still runs the whole simulation study (the design, e01 to e04, the simulation-study networks, e07 and the README pictures) and skips the recordings steps with that reason; finished steps are skipped while their code and settings, and those of the steps whose results they use, are unchanged. With `download=true` it fetches the recordings when a recordings step needs them.
