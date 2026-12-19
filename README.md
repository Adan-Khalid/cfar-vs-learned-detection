# CFAR versus Learned Detection in Noise and K-Distributed Clutter

Classic CFAR detectors against a small convolutional network, in simulated clutter and on measured 77 GHz car radar maps, built and tested in MATLAB.

The project follows one engineering order, and so does this repository:

1. Theory: [docs/01_theory.md](docs/01_theory.md)
2. Design calculations from the problem statement: [docs/02_design.md](docs/02_design.md), [design/design_calculations.m](design/design_calculations.m)
3. Block diagram, which is also the code layout: [docs/03_block_diagram.md](docs/03_block_diagram.md)
4. MATLAB implementation, one subpackage of `+cfardet` per block: [docs/04_implementation.md](docs/04_implementation.md)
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

Requires MATLAB R2026a. The quick run and the tests need base MATLAB only.

```matlab
run_all('quick')   % design, tests and the theory and clutter checks with fewer trials
run_all('full')    % every step at full size; stop it at any time and run it again to resume
```
