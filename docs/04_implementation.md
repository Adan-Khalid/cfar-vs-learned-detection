# 4. Implementation in MATLAB

Everything is in the package `+cfardet` in `src/`, one subpackage per block of the diagram in [03_block_diagram.md](03_block_diagram.md). The simulation, detector, scoring and report blocks use base MATLAB only. The learned detector needs the Deep Learning Toolbox and runs on the CPU.

## Conventions

- A power map has range along rows and Doppler along columns. A batch of 1-D profiles is a matrix with one profile per row.
- With K looks, a cell holds the sum of K independent unit-power looks, so noise power in a cell is Gamma(K, 1) with mean K.
- A CFAR detector forms a background estimate Z from the training cells and declares a detection where the cell under test is larger than `alpha * Z`. The threshold factor `alpha` is solved from the design false-alarm probability (1e-4 unless stated).
- Every setting lives in `config/*.json` and is read with `cfardet.settings(name)`, which calls `jsondecode` and turns every list into a row. Every experiment sets its own seed with `rng(seed, 'twister')`, and the seed is in its JSON file.

## Theory (`+theory`)

| Function | What it computes |
| --- | --- |
| `pfa(method, alpha, N, looks, k, halves)` | False-alarm probability of CA, GO, SO or OS. CA uses the closed form for any number of looks (`pfaCa`). GO, SO and OS with one look use their closed forms (`pfaGoK1`, `pfaSoK1`, `pfaOsK1`); with more looks they average the conditional false-alarm probability over the density of Z (`expectOverBackground`, numerical integration). |
| `alphaFor(method, pfa, N, looks, k, halves)` | The threshold factor that gives the design Pfa: `fzero` on log(Pfa(alpha)) minus log(design Pfa), after the upper end of the bracket is widened until it holds the root. Results are cached per argument set, since the same factors are asked for many times. |
| `pd(method, alpha, snrDb, N, looks, k, halves, swerling)` | Detection probability. A Swerling 1 target with one look scales the threshold: Pd(alpha) = Pfa(alpha / (1 + SNR)). A Swerling 0 target, for any number of looks, uses the noncentral chi-square tail `ncx2Upper` averaged over the density of Z. |
| `pdIdeal`, `requiredSnrDb`, `cfarLossDb` | The detector that knows the noise level, the SNR at which a Pd curve reaches a target, and the CFAR loss: required SNR of the CFAR detector minus that of the ideal detector. |
| `gammaPdf`, `betaPdf`, `defaultRank` | Densities written out in base MATLAB, and the OS rank `k = round(0.75 N)`. |

## Clutter (`+clutter`)

- K clutter is a Gamma texture with mean 1 and shape nu (`kTexture`) times complex Gaussian speckle (`complexGaussian`). The texture is shared by the looks of a cell. `textureField` makes the texture independent from cell to cell, one value per range cell, or one value per block of 16 range cells (the last two shared across Doppler).
- Weibull clutter draws an amplitude of shape c scaled to unit mean power (`weibullAmplitude`) with a uniform phase.
- `clutterComplex` returns unit-power voltages of size `[sz looks]` for either model, and `kCcdf` and `weibullCcdf` give the closed-form intensity tails the generators are checked against.
- `gammaRnd` draws Gamma variables without the Statistics and Machine Learning Toolbox: `-log(U)` for shape 1, and the Marsaglia and Tsang squeeze method otherwise (with the `U^(1/shape)` boost for shapes below 1).

## Scenes with known truth (`+sim`)

- `sceneSpec` holds the settings of a scene: size, looks, clutter model and shape, CNR, where clutter is present (`full`, `range_edge` or `doppler_band`) and how its texture is correlated (`independent`, `range` or `block16`).
- `makeScenes(spec, batch, targetCells, sinrDb, swerling)` returns the power of a batch of scenes. Targets are added as complex voltages with a random phase per look, so a target and the background add the way they do in a receiver. A Swerling 1 target draws one exponential power per target, shared by its looks. Each target's power is set against the mean background of its own cell (`meanBackground`), so a target on the clutter side of an edge has the stated SINR over clutter plus noise.
- `cellRatios` is the fast path for false-alarm checks on independent cells: it draws the training cells and the cell under test directly and returns `x0 / Z` for each detector, so one call checks millions of cells.

## Detectors (`+detect`)

- `cfar1d(power, method, Name=Value)` runs along each row of a batch. CA, GO and SO take the two window sums from one cumulative sum per row, so the cost per cell does not grow with the window. OS gathers the 24 training values of every cell into a third dimension, sorts them and takes rank k.
- `cfar2d(power, method, Name=Value)` does the same on one map with a 2-D cumulative sum (an integral image): each window sum is four lookups, minus the guard rectangle. The GO and SO halves are split along range by default (`splitAxis` 1; 2 splits along Doppler) and leave out the cells level with the cell under test, so both halves have 120 cells.
- Edges: `padIndex` maps every padded position back to a source cell for `wrap`, `reflect` or `truncate`. With `truncate`, the window only uses cells that exist, the code counts them, and `alphaMap` gives each cell the threshold factor for its own count. The default is truncate in range and wrap in Doppler, because Doppler is periodic and range is not.
- `logt2d(power, guard, train)` gives the log-t statistic on the same 2-D window: two convolutions of the log power and its square with the ring, both axes wrapped.
- `localMaxima2d` keeps cells that are the largest of their 3 x 3 neighbourhood, which turns a detection mask into one point per target.
- `chipCaso` is the radar-chip style detector used on the recordings: two 1-D passes on log power (smallest-of in range, 8 training and 4 guard cells per side; cell averaging in Doppler, 4 and 2, wrapping). Its statistic is the smaller of the two margins in dB. It has no closed-form false-alarm rate, so its threshold is only ever set from data.

## Networks (`+learn`)

- `detectorNet(channels, dilations)` builds the fully convolutional network: 3 x 3 dilated convolutions with ReLU (dilations 1, 2, 4, 2, 1; 16 channels) and a 1 x 1 convolution to one logit per cell, 9,457 parameters and a 21-cell receptive field. It has no input layer, so the network trained on 64 x 64 crops scores whole 128 x 255 maps.
- `transform` and `networkInput` turn power into the network input: log power minus the map's median log power (`log_median`), or the log of power over the CA-CFAR background (`log_cfar`).
- `simSampler` and `cfardet.sim.radarScenes` draw fresh training maps with labels and a loss mask on the fly, so no training set is stored.
- `trainDetector` runs Adam on a weighted binary cross-entropy (positive cells weighted, the cells a target spreads into left out), keeps the epoch with the lowest loss on a validation set drawn from a fixed seed, and saves its state after every epoch, so a stopped run continues from the last epoch.
- `calibrateThreshold` sets the logit threshold that target-free calibration cells exceed at the design rate, and `scoreMaps` scores batches of maps.

## Recordings (`+data`)

`rangeDopplerPower(frame)` turns one raw frame (samples x loops x RX x TX) into a range-Doppler power map: periodic Hann windows in both directions, each FFT divided by its window sum, zero speed moved to column 128 of 255 with `fftshift`, and power summed over the 8 virtual channels.

- `listRecordings`, `framePaths`, `loadFrame` and `loadLabels` find the recordings and read one frame and its labels. `radarParams` derives the range cell, wavelength, unambiguous speed and axes from the chirp settings in `config/radar.json`.
- `labelRadialSpeeds` gives each labelled object a radial speed: a straight-line fit of its range over 11 frames, kept only when at least 10 of them hold the object, it is not listed twice in a frame, and its fitted ground speed is at most 20 m/s (a faster one is a jump in the labels).
- `labelTable` gives every label of a frame its range, azimuth, speed, range gate (by class) and whether it is scored: a moving road user with a known speed, inside the scored range and azimuth.

## Scoring (`+eval`)

- `clopperPearson` (exact, from `betaincinv`) and `wilson` give intervals for k events in n trials; `rateTable` adds counts, rates and 95 % intervals to a table.
- `checkRates` compares each measured rate with the rate theory expects: it adds the interval, a z value, whether the expected value lies inside the 95 % and 99.9 % intervals, and the exact two-sided binomial p-value (written with `betainc`).
- `familyPass` applies one rule to a whole family of comparisons ([section 1.8](01_theory.md#18-measuring-a-rate)): no more values outside their 95 % interval than the 99.9 % point of Binomial(n, 0.05), and no p-value below 0.001 / n. A few 95 % misses are expected by chance; a value outside the family-wise interval points to a real error.
- `requiredLevel` finds where a measured curve first reaches a target, by linear interpolation.
- `bootstrapLevel` resamples maps to give the spread of the SINR at which detection reaches 0.9. All detectors share each draw, so differences between them are paired.
- `matchDetections` pairs detections with labels: inside the label's range gate and within the speed tolerance, with the speed difference folded into the unambiguous interval, since a fast object shows up wrapped in Doppler.
- `foundStray` counts labels found and stray detections at one threshold from the per-recording results of e08 (the best statistic of each label, and a fine histogram of stray statistics). `strayThreshold` finds the lowest threshold that holds a given stray rate, and `foundDiffBootstrap` gives a paired bootstrap interval for the difference in found between two detectors, resampling whole recordings so that frames of one recording stay together.

## Output (`+report`) and the runner

- `figureStyle`, `newFigure`, `styleAxes` and `detectorStyle` fix one look for every figure (each detector keeps its colour and marker everywhere). `saveFigure` writes 150 dpi PNGs, and `writeGif` writes looping GIFs with `rgb2ind` and `imwrite`.
- `checkTable` writes the pass checks of a step to `checks.csv`, prints one PASS or FAIL line per check, and returns the step result.
- `run_all(mode)` runs the steps in order. For each step it computes a checksum of the step's code, its settings files and the mode, together with those of every step whose results it uses (`fingerprint`); a step that passed with the same checksum is skipped, so a stopped run carries on where it ended, and a change upstream runs the steps that depend on it again. Inside a step, partial results (maps of each recording, trained networks, simulated conditions, scores of each recording) are saved under a key of their settings and of that checksum (`partKey`), so results made by older code are never mixed into a new run; `run_all('full', reuse=true)` keeps the ones made before a fix that does not change them, such as a fix in the tables at the end of a step. Every step start and end is a row of `progress_log.csv`, and the run ends with `summary.csv`, one line, `RESULT: PASS`, `FAIL` or `INCOMPLETE`, and `cfar_<mode>_results.zip` with the results and the log. Steps that need the recordings or the Deep Learning Toolbox are skipped with that reason when either is missing.
- Folders come from `config/paths.json` through `cfardet.paths`: the data folder (`{tempdir}/radar_data` by default, or the `CFAR_DATA_ROOT` environment variable), the checkpoint copies folder and the folder the results zip is copied to (both in MATLAB Drive, `{matlabdrive}`, and empty where MATLAB Drive is not available).
- A MATLAB Online session loses its files when it ends. So `run_all` copies every finished step's results, its checksum, the progress log and the run log to the checkpoint copies folder (`cfardet.report.keepCopy`), training copies its state after every epoch and each finished network, and a new run first restores whatever is missing (`cfardet.report.restoreCopies`). Copies are written under a temporary name and renamed, and empty files are never restored, so a copy cut short is not mistaken for a result. Large intermediate files are not copied.
- `cfardet.data.fetchRecordings` downloads the recordings archive with `curl` (which resumes a partial file; `websave` where there is no `curl`), checks that it starts like a zip archive (a download link out of quota serves a small web page instead, which is deleted with a clear message so a later resume never appends to it) and has its exact size, and lists its contents with `unzip -Z1`, checking the number of recordings and radar frames. Each part is skipped when its result is already in place, so the archive is fetched once per session. `run_all` calls it only with `download=true`.
- The archive is not unpacked whole. `cfardet.data.openRecording` unpacks one recording's radar frames and labels (not its camera images) and deletes any recording unpacked before; `closeRecording` deletes it when the step is done with it. The disk holds the archive and one recording, about 17 GB. A folder of unpacked recordings (`CFAR_DATA_ROOT`) is read in place, and `cfardet.data.source` says which of the two is there.
- `run_budget`, the last step of the quick run, times one unit of each costly part on the computer it runs on (a training scene, a training step, scoring a map, each detector on a simulated and a measured-size map, forming a range-Doppler map) and multiplies by the counts in the settings to predict the minutes of each full-run step.

## Style and lint

The code passes `mh_style` and `mh_lint` from MISS_HIT with the settings in `miss_hit.cfg` (lines up to 100 characters, camelCase names). The CI workflow runs both, and the unit tests, on every push.
