# 2. Design calculations

`design/design_calculations.m` turns the problem statement into the numbers the detectors, the tests and the network use. It needs base MATLAB only, prints the table and saves it to `reports/design/design_table.csv` (section, quantity, value, unit, rule). The chosen values are stored in `config/detectors.json`, and a test checks that the implementation gives the same threshold factors as this table.

## Problem statement

1. Decide target or no target in every cell at a false-alarm rate of $10^{-4}$ per cell.
2. Detect a Swerling 1 target with probability 0.9 while losing at most 1 dB to the ideal detector in Gaussian noise.
3. Simulated profiles and maps have one look. Measured maps come from a TI AWR1843 radar: 128 samples x 255 chirp loops x 4 receivers x 2 transmitters, periodic Hann windows, power summed over the 8 virtual channels.
4. Keep the main lobe of a target out of its own training cells: leakage into the first training cell below -30 dB of the cell under test.
5. Know every measured rate to $\pm 10\,\%$ (relative) at 95 % confidence.
6. Give the learned detector about the same neighbourhood as the CFAR window.

## How each value follows

| Section | Quantity | Rule |
| --- | --- | --- |
| Ideal detector | threshold for one and for 8 looks; SNR for $P_d = 0.9$ (Swerling 1) | $T = \ln(1/P_{fa})$; $Q(8, T) = P_{fa}$; $1 + \text{SNR} = T / \ln(1/P_d)$ |
| 1-D window | training cells $N$ | CA-CFAR loss for $N$ = 8 to 64 from the closed forms; the smallest $N$ within the 1 dB budget is chosen |
| 1-D window | OS rank, threshold factors and loss of CA, GO, SO, OS | $k = \operatorname{round}(0.75N)$; solve $P_{fa}(\alpha) = 10^{-4}$; loss from $1 + \text{SNR} = \alpha / x$ with $P_{fa}(x) = P_d$ |
| Guard cells | guard per side | leakage of a Hann-windowed tone half a cell off the CUT's centre into the first training cell, for guards 0 to 3; the smallest guard below -30 dB is chosen |
| 2-D window | $N$, GO/SO half size, OS rank, extent in metres and m/s, threshold factors for 1 look (simulated maps) and 8 looks (measured maps) | guard 2 x 2, training 8 range x 4 Doppler cells on each side; halves split along range, with the CUT's own range row in neither half; 8-look factors by numerical integration over the density of the background estimate |
| Radar | range cell, maximum range, wavelength, maximum speed, speed cell | $c f_s / (2 S N_s)$; $\lambda / (4 N_{tx} T_c)$; $2 v_{max} / 255$ |
| Monte Carlo | trials for $\pm 10\,\%$ at $10^{-4}$; expected false alarms and half-width for 5 and 10 million cells; Pd half-width with 20,000 trials | $n = z^2 (1-p) / (r^2 p)$ with $z = 1.96$ |
| Learned detector | receptive field, parameters, multiply-adds per cell, share of the loss from target cells | dilations 1, 2, 4, 2, 1 on 16 channels; positive weight 50 against a mean of 4 targets on a 64 x 64 map |

## Chosen values (config/detectors.json)

| Setting | 1-D profiles | 2-D maps |
| --- | --- | --- |
| Design $P_{fa}$ | $10^{-4}$ | $10^{-4}$ |
| Guard cells per side | 2 | 2 (range) x 2 (Doppler) |
| Training cells per side | 12 ($N = 24$) | 8 (range) x 4 (Doppler) ($N = 248$) |
| OS rank $k$ | 18 | 186 |
| GO/SO halves | 12 + 12 | 120 + 120, split along range |
| Edge handling | truncate | truncate along range, wrap along Doppler |

The values in the table above are settings. The computed values (threshold factors, losses, leakage, sizes) are in `reports/design/design_table.csv` after a run, and the results pages quote them from there.
