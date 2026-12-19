# CFAR versus Learned Detection in Noise and K-Distributed Clutter

Classic CFAR detectors against a small convolutional network, in simulated clutter and on measured 77 GHz car radar maps, built and tested in MATLAB.

The project follows one engineering order, and so does this repository:

1. Theory: [docs/01_theory.md](docs/01_theory.md)
2. Design calculations from the problem statement: [docs/02_design.md](docs/02_design.md), [design/design_calculations.m](design/design_calculations.m)
3. Block diagram, which is also the code layout: [docs/03_block_diagram.md](docs/03_block_diagram.md)
4. MATLAB implementation, one subpackage of `+cfardet` (in `src/`) per block: [docs/04_implementation.md](docs/04_implementation.md)
5. Verification, known truth first: unit tests in [tests/](tests) and Monte Carlo checks against theory in [experiments/](experiments), described in [docs/05_verification.md](docs/05_verification.md)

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

## Running it

Requires MATLAB R2026b. The tests and the checks of the quick run need base MATLAB only; training and scoring the network need the Deep Learning Toolbox. Everything runs on the CPU.

```matlab
run_all('quick')                  % design, tests and the theory and clutter checks with fewer
                                  % trials, then a prediction of the full run's length
run_all('full')                   % every step at full size; run it again to resume
run_all('full', download=true)    % also fetch the recordings (15.8 GB) when a step needs them
```

In MATLAB Online, unzip the code into `tempdir` and run it there. Finished steps, logs and training checkpoints are copied to MATLAB Drive as they are made (folders in `config/paths.json`), so `run_all('full')` in a later session restores them and carries on; the results zip is copied to MATLAB Drive at the end.
