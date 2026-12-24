# 1. Theory

The project asks one question: when the background of a radar cell is not plain noise, how do the four classic CFAR detectors and a small learned detector compare, first in simulated clutter where the truth is known, then on measured 77 GHz car radar maps. This page gives the equations the design and the code rest on, and what each one means. Every number on this page follows from a formula; the numbers that need a computer are in `design/design_calculations.m`.

## 1.1 Signal model and the ideal detector

A range-Doppler cell holds one complex value per look (a look is one receive channel or one independent measurement). With noise only, each value is circular complex Gaussian with power $\sigma^2$, so after the square-law detector the power of one look is exponential. Summing $K$ looks gives

$$z = \sum_{l=1}^{K} |x_l|^2 \sim \text{Gamma}(K, \sigma^2).$$

The measured radar sums 8 virtual channels, so $K = 8$ there; the simulated studies use $K = 1$. All formulas below use $\sigma^2 = 1$.

If the noise power were known, the best test would be a fixed threshold $T$:

$$P_{fa} = Q(K, T) = \frac{\Gamma(K, T)}{\Gamma(K)}, \qquad K = 1:\; T = \ln\frac{1}{P_{fa}}.$$

For $P_{fa} = 10^{-4}$ and one look, $T = 9.21$, about 9.6 dB above the mean noise power. This **ideal detector** cannot be built, because the noise power is unknown and changes with range, clutter and interference, but it is the reference against which every CFAR detector's loss is measured.

## 1.2 CFAR detectors

A CFAR detector estimates the background from **training cells** around the **cell under test** (CUT), leaves **guard cells** between them so a target does not leak into its own estimate, and declares a detection when

$$z_0 > \alpha Z,$$

where $Z$ is the background estimate and $\alpha$ the threshold factor. Because $Z$ scales with $\sigma^2$, the false-alarm rate does not depend on the noise level: that is the constant false-alarm rate property.

| Detector | Background estimate $Z$ | What it is for |
| --- | --- | --- |
| CA (cell averaging) | mean of the $N$ training cells | best in uniform noise |
| GO (greatest of) | larger of the two half-window means | clutter edges |
| SO (smallest of) | smaller of the two half-window means | one close interferer |
| OS (ordered statistic) | $k$-th smallest training cell | several close targets |

**CA.** $NZ$ is a sum of $NK$ unit exponentials, so $NZ \sim \text{Gamma}(NK, 1)$ and

$$P_{fa}^{CA} = \sum_{j=0}^{K-1} \binom{NK+j-1}{j} \left(\frac{\alpha}{N}\right)^{j} \left(1+\frac{\alpha}{N}\right)^{-(NK+j)}, \qquad K = 1:\; P_{fa}^{CA} = \left(1+\frac{\alpha}{N}\right)^{-N}.$$

For one look, $\alpha = N\,(P_{fa}^{-1/N} - 1)$.

**GO and SO.** The window is split into two halves of $n$ cells with side means $Z_1, Z_2$. For one look, with $t = \alpha/n$ acting on the side sums,

$$P_{fa}^{SO} = 2\sum_{k=0}^{n-1} \binom{n-1+k}{k}(2+t)^{-(n+k)}, \qquad P_{fa}^{GO} = 2(1+t)^{-n} - P_{fa}^{SO}.$$

The second identity holds because $e^{-t\max} + e^{-t\min} = e^{-tZ_1} + e^{-tZ_2}$. In two dimensions the window is split along one axis, and cells level with the CUT on that axis belong to neither half, so both halves have the same size and these forms hold.

**OS.** $Z$ is the $k$-th smallest training cell, with $k = \operatorname{round}(0.75N)$. For one look the order statistics of exponentials give

$$P_{fa}^{OS} = \prod_{i=0}^{k-1} \frac{N-i}{N-i+\alpha}.$$

For $K$ looks the order statistic is $F^{-1}(U)$ with $U \sim \text{Beta}(k, N-k+1)$ and $F$ the Gamma($K$) distribution function, so $P_{fa}^{OS} = \int_0^1 \text{Beta}(u)\, Q(K, \alpha F^{-1}(u))\, du$.

For every detector and any $K$, $P_{fa} = E_Z[\,Q(K, \alpha Z)\,]$; where no closed form exists the expectation is integrated numerically over the density of $Z$, and the closed forms above test that integrator. $\alpha$ is found by solving $P_{fa}(\alpha) = P_{fa}^{design}$.

**Log-t CFAR** (G. B. Goldstein, 1973) replaces the ratio of powers by a normalised logarithm. With $m$ and $s$ the mean and the standard deviation of $\ln z$ over the training cells,

$$t = \frac{\ln z_0 - m}{s} > T.$$

If the amplitude is Weibull with shape $c$, its power is a constant times $E^{2/c}$ with $E$ unit exponential, so $\ln z = a + \tfrac{2}{c} \ln E$. The level $a$ cancels in $\ln z_0 - m$ and the factor $2/c$ cancels in the division by $s$. The distribution of $t$ is therefore the same for every level and every shape, and one threshold holds the false-alarm rate in all pure Weibull clutter, Gaussian noise ($c = 2$) included. Receiver noise added to the clutter breaks the argument, because a sum of noise and Weibull clutter is not Weibull, and so does K clutter. $T$ has no simple closed form here and is set by Monte Carlo in noise.

## 1.3 Detection probability and CFAR loss

**Swerling 1 target** (power drawn once per scan from an exponential distribution and shared by all looks of that scan; a new draw per look would be Swerling 2). With one look the CUT is exponential with mean $1 + \text{SNR}$, so

$$P_d(\alpha) = P_{fa}\!\left(\frac{\alpha}{1 + \text{SNR}}\right)$$

with the same formula as the detector's false-alarm rate.

**Swerling 0 target** (constant amplitude): $2z_0$ is noncentral chi-square with $2K$ degrees of freedom and noncentrality $2K\,\text{SNR}$, and $P_d = E_Z[\,P(\chi'^2_{2K}(2K\,\text{SNR}) > 2\alpha Z)\,]$.

**CFAR loss** is the extra SNR a CFAR detector needs over the ideal detector for the same $P_d$ and $P_{fa}$:

$$L = \text{SNR}_{CFAR}(P_d, P_{fa}) - \text{SNR}_{ideal}(P_d, P_{fa}) \quad [\text{dB}].$$

It comes from estimating $\sigma^2$ from a finite number of cells and shrinks roughly as $1/N$. The design calculations print it for the chosen windows.

## 1.4 Where CFAR detectors break

**Masking.** A second target inside the training window raises $Z$. CA and GO are hurt by one interferer, SO only when interferers sit on both sides, OS only when more than $N - k$ cells are occupied.

**Clutter edges.** When the window straddles a step in background power, the estimate is wrong on both sides: too low on the strong side (false alarms, worst for SO), too high on the weak side (missed targets). GO protects against false alarms at edges.

**Edges of the array.** At the first and last cells the window runs out of cells. Three options: **wrap** (circular, right for the periodic Doppler axis), **reflect** (mirror; the mirrored cells repeat the CUT's own neighbours, so the estimate has fewer independent cells than $\alpha$ assumes and false alarms rise), **truncate** (use only existing cells and recompute $\alpha$ for that cell's $N$, which keeps $P_{fa}$ exact). The design uses truncate along range and wrap along Doppler.

**Spiky clutter.** Every $\alpha$ above assumes an exponential (Gaussian-noise) tail. Clutter with a heavier tail exceeds $\alpha Z$ far more often than designed. This false-alarm drift is the main reason to look beyond the four classic detectors.

## 1.5 Clutter models

**K distribution** (compound Gaussian). Each cell is $x = \sqrt{\tau}\,w$ with speckle $w \sim \mathcal{CN}(0,1)$ and texture $\tau \sim \text{Gamma}(\nu, 1/\nu)$, so the mean power is 1. The texture is the slowly varying local clutter power (sea swell, ground cover); the speckle changes from cell to cell. The single-look intensity tail is

$$P(z > t) = \frac{2(\nu t)^{\nu/2} K_\nu\!\left(2\sqrt{\nu t}\right)}{\Gamma(\nu)},$$

with $K_\nu$ the modified Bessel function of the second kind. Small $\nu$ (0.5) is spiky; $\nu \to \infty$ is Gaussian.

**Weibull.** Amplitude $a \sim \text{Weibull}(c)$, intensity $z = a^2$ scaled to mean 1:

$$P(z > t) = \exp\!\left(-\left(t\,\Gamma(1 + 2/c)\right)^{c/2}\right).$$

$c = 2$ is the Rayleigh amplitude (exponential intensity); smaller $c$ is spikier.

**Clutter-to-noise ratio** (CNR) is the mean clutter power over the noise power. **Texture correlation** decides whether the training cells can predict the CUT: texture drawn per cell (the hardest case), constant over blocks of cells, or one value per range cell shared across Doppler. Weibull clutter is drawn independently per cell.

## 1.6 Why a learned detector can help

A CFAR detector uses one fixed rule (mean, larger mean, smaller mean, order statistic) over one fixed window. A small convolutional network sees about the same neighbourhood but can learn a rule from examples: how power changes along a band, what a clutter edge looks like, how heavy the tail of a clutter family is. The network here maps

$$\text{input} = \ln z - \operatorname{median}(\ln z)$$

to one score (logit) per cell. Taking the logarithm turns the unknown noise scale into an added constant and subtracting the map's median removes it, so the input does not change when the whole map is scaled. Five $3 \times 3$ convolution layers with dilations 1, 2, 4, 2, 1 and a $1 \times 1$ output give a receptive field of $1 + 2(1+2+4+2+1) = 21$ cells per axis, close to the CFAR window.

The price is the CFAR guarantee. A network gives scores, not a false-alarm rate. Its threshold is the score that target-free **calibration** scenes exceed at the design rate, and that rate holds only in scenes that resemble the calibration data. A CFAR detector's rate in Gaussian noise holds by the equations above. Three comparisons follow from this:

- **As designed:** each detector uses its own threshold rule, which is what a deployed radar gets.
- **Shared calibration:** every detector, CFAR included, gets one threshold set on the same calibration maps. This separates what the detector does from what calibration on clutter does. The threshold must cover the spikiest clutter in the mix, so a detector whose statistic moves with the clutter pays with detection in plain noise.
- **Matched:** every threshold is reset per scene type so all reach exactly the design rate on that scene's target-free cells, then detection power is compared. A radar cannot do this (it needs the true clutter statistics), but it separates detecting power from false-alarm control.

## 1.7 Measured range-Doppler maps

Each raw frame (128 samples x 255 chirp loops x 4 receivers x 2 transmitters) gets a periodic Hann window and an FFT along the samples (range) and along the chirps (Doppler); zero speed is moved to the centre and $|x|^2$ is summed over the 8 virtual channels, so noise in a cell is Gamma(8). For white noise a periodic Hann window turns the DFT into $0.5X_k - 0.25X_{k-1} - 0.25X_{k+1}$, so neighbouring cells have complex correlation $-0.25/0.375 = -2/3$ and power correlation $4/9$. The same identity lets a simulator apply the window directly in the range-Doppler domain.

The recordings have camera-based labels of road users. A labelled moving road user is **found** when a detection lies inside its range gate and speed tolerance; a moving detection that matches no label is a **stray** detection. Stray detections are a proxy for false alarms: they include real but unlabelled movers and miss false alarms inside a label's gate.

## 1.8 Measuring a rate

A measured rate $\hat p = k/n$ is binomial. The Clopper-Pearson interval inverts the binomial tail exactly (Beta quantiles) and never undercovers. For a relative half-width $r$ at confidence $1 - \delta$, about

$$n \approx \frac{z_{1-\delta/2}^2\,(1-p)}{r^2\,p}$$

trials are needed. When many rates are compared with theory at 95 %, about 5 % fall outside by chance: with $n$ correct comparisons the number outside is Binomial($n$, 0.05). A family of rates therefore passes when two things hold. The number outside the 95 % interval is no larger than the 99.9 % point of that binomial distribution (2 of 4, 5 of 20, 13 of 100). And no rate lies outside a family-wise 99.9 % interval, the Clopper-Pearson interval at confidence $1 - 0.001/n$ (Bonferroni), which a correct family breaks with probability below 0.001 however its rates are correlated. The first part catches a bias shared by many rates, the second a single rate that is far off.
