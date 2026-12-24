# Learning notes

One section for each part of the project I built: the maths, the design choice, the alternatives I rejected, and three questions with short answers. Every number quoted here comes from a file in `reports/`, named beside it. The equations are written out in full in [01_theory.md](01_theory.md); here they are used to explain the choices.

## 1. Square-law detection and the ideal detector

**Maths.** With noise only, a range-Doppler cell holds a circular complex Gaussian value per look. After the square-law detector, the power of one look is exponential, and the sum of $K$ looks is Gamma($K$, $\sigma^2$). If $\sigma^2$ were known, the best test would be a fixed threshold $T$ with $P_{fa} = Q(K, T/\sigma^2)$, where $Q$ is the regularised upper incomplete gamma function (`gammainc(x, K, 'upper')` in MATLAB). For one look, $T = \sigma^2 \ln(1/P_{fa})$: 9.21 times the noise power for $10^{-4}$, or 9.64 dB above it. For the measured maps, which sum 8 looks, the same false-alarm rate needs only 2.87 times the mean noise power of the sum. For a Swerling 1 target and one look, $1 + \text{SNR} = T / \ln(1/P_d)$, so Pd 0.9 needs 19.37 dB (`reports/design/design_table.csv`).

**Design choice.** All the theory works in units where the noise power per look is 1, so a cell is Gamma($K$, 1). Every detector compares the cell under test with $\alpha Z$, and the ideal detector above is the reference that CFAR loss is measured against.

**Rejected.** A fixed threshold. It needs the noise power, which is not known and changes with range, clutter and interference; a threshold set for one level gives far too many or far too few false alarms at another.

**Questions and short answers.**
1. *Why is the noise power of one look exponential?* The real and imaginary parts are independent zero-mean Gaussians, so $|x|^2$ is a scaled chi-square variable with 2 degrees of freedom, which is the exponential distribution.
2. *What threshold gives a Pfa of 1e-4 for one look with known noise power?* $T = \sigma^2 \ln(10^4) = 9.21\,\sigma^2$, about 9.6 dB above the mean noise power.
3. *Why does summing 8 channels lower the threshold relative to the mean?* The sum of 8 looks has a relative spread of $1/\sqrt{8}$, so its tail falls off much faster relative to its mean than an exponential's: 2.87 times the mean reaches $10^{-4}$, against 9.21 times for one look.

## 2. Cell-averaging CFAR

**Maths.** $Z$ is the mean of $N$ training cells. With one look, $S = NZ \sim$ Gamma($N$, $\sigma^2$), and

$$P_{fa} = E\left[e^{-\alpha Z/\sigma^2}\right] = \left(1 + \frac{\alpha}{N}\right)^{-N},$$

the moment generating function of $S$ evaluated at $-\alpha/(N\sigma^2)$. The noise power cancels, which is the constant false-alarm rate property. Solving for the design rate gives $\alpha = N(P_{fa}^{-1/N} - 1)$, 11.23 for $N = 24$ (`design_table.csv`). A Swerling 1 target makes the cell under test exponential with mean $1 + \text{SNR}$, so Pd is the same formula with $\alpha/(1 + \text{SNR})$ in place of $\alpha$.

**CFAR loss.** $Z$ is only an estimate of the noise power, so on average the threshold has to sit higher than the ideal one. For Pd 0.9 at Pfa $10^{-4}$ (Swerling 1) CA-CFAR loses 2.73 dB with 8 training cells, 1.31 dB with 16, 0.86 dB with 24, 0.64 dB with 32, 0.42 dB with 48 and 0.32 dB with 64 (`design_table.csv`): the loss roughly halves each time $N$ doubles. Measured at the SNR theory gives for Pd 0.9 with 24 cells (20.23 dB), 90,065 of 100,000 Swerling 1 targets were detected (`reports/e01_theory/cfar_loss_mc_check.csv`).

**Design choice.** The window sums come from one cumulative sum per profile (1-D) or one integral image per map (2-D), so a window sum costs the same for any window size. `TestDetect` compares both with a direct loop over every cell.

**Rejected.** A loop over cells (far too slow for the $10^7$ cells per check) and averaging in the log domain, as radar chips often do. The log average changes the statistics and has no closed form here, so it appears only as the chip-style reference on the recordings (`cfardet.detect.chipCaso`).

**Questions and short answers.**
1. *Derive the Pfa of CA-CFAR.* $P_{fa} = E[e^{-\alpha S/N}]$ with $S \sim$ Gamma($N$, 1), which is its moment generating function: $(1 + \alpha/N)^{-N}$.
2. *Why does CA-CFAR lose detection power against a known noise level?* Its threshold uses a random estimate, and averaging Pd over that randomness costs SNR: 0.86 dB with 24 cells.
3. *What breaks CA-CFAR?* Training cells that do not share the background of the cell under test. A second target in the window raises $Z$ (one interferer costs 3.57 dB at Pd 0.5, `reports/e03_edges/masking_summary.csv`), and a clutter edge in the window gives false alarms on the strong side and misses on the weak side.

## 3. Greatest-of and smallest-of CFAR

**Maths.** The training cells are split into two halves of $n$ cells with sums $X$ and $Y$, each Gamma($n$, 1). With $t = \alpha/n$ acting on the sums, expanding the density of the smaller sum gives

$$P_{SO} = 2\sum_{k=0}^{n-1}\binom{n-1+k}{k}(2+t)^{-(n+k)}.$$

Because $e^{-t\max} + e^{-t\min} = e^{-tX} + e^{-tY}$, taking expectations gives $P_{GO} = 2(1+t)^{-n} - P_{SO}$. For 12 + 12 cells, $\alpha$ is 10.01 for GO and 15.33 for SO, and the losses are 1.01 and 1.45 dB (`design_table.csv`).

**Behaviour.** GO takes the louder half, so a clutter edge inside the window raises its threshold: at a 20 dB edge its largest false-alarm rate was $7.1 \times 10^{-4}$, against $9.5 \times 10^{-3}$ for CA and 0.86 for SO (`reports/e03_edges/edge_pfa.csv`). The price is masking: one interfering target costs GO 8.43 dB at Pd 0.5. SO takes the quieter half, so it shrugs off one interferer (0.72 dB) but fails at edges and when interferers sit on both sides (6.37 dB, `masking_summary.csv`).

**Design choice (2-D).** The ring of training cells is split along range. Cells level with the cell under test in range belong to neither half, so both halves have 120 cells and the closed forms hold exactly.

**Rejected.** A four-sided split: it has no simple closed form, and the clutter edges studied here run along one axis at a time.

**Questions and short answers.**
1. *When would you choose GO-CFAR?* When clutter edges are the main problem and targets are sparse, for example at a land and sea border.
2. *Why is SO-CFAR dangerous at a clutter edge?* Near the edge one half lies in the weak region; SO takes it, and the threshold falls far below the clutter at the cell under test. At a 20 dB edge its false-alarm rate reached 0.86.
3. *How do GO and SO cope with one interferer on each side?* Both halves are raised, so SO loses its advantage (6.37 dB at Pd 0.5) and GO never reaches Pd 0.5 within the SNR range tested; OS needs 0.95 dB.

## 4. Ordered-statistic CFAR

**Maths.** $Z$ is the $k$-th smallest training cell. For one look, the $k$-th order statistic of $N$ exponentials is a sum of independent exponentials with rates $N, N-1, \dots$, which gives

$$P_{fa} = \prod_{i=0}^{k-1}\frac{N-i}{N-i+\alpha}.$$

For $K$ looks the order statistic is $F^{-1}(U)$ with $U \sim$ Beta($k$, $N-k+1$), and the rate is a one-dimensional integral. With $N = 24$ and $k = 18$, $\alpha = 9.34$ and the loss is 1.28 dB (`design_table.csv`).

**Behaviour.** Interferers move the order statistic only a little while fewer than $N - k$ cells are occupied: one to four interferers cost 0.45, 0.84, 1.28 and 1.94 dB at Pd 0.5 (`masking_summary.csv`). In spiky clutter OS drifts most of the four: in Weibull clutter of shape 0.6 its false-alarm rate was $8.7 \times 10^{-2}$, against $3.4 \times 10^{-2}$ for CA (`reports/e04_drift/drift.csv`).

**Design choice.** $k = \text{round}(0.75N)$, the value Rohling's analysis suggests (H. Rohling, IEEE Trans. Aerospace and Electronic Systems, 1983). The detector code gathers the training values of every cell into a third array dimension and sorts once. On the recordings OS runs only at the candidate cells, which gives the same decisions there at a fraction of the cost.

**Rejected.** Trimmed-mean and censored CFAR, which sit between CA and OS: four detectors already span the trade-off, and each extra one needs its own closed form and checks. A sweep of the rank is left out.

**Questions and short answers.**
1. *Why k = 3N/4?* It leaves room for $N - k$ interferers (6 of 24) while the loss in noise stays small (1.28 dB against 0.86 dB for CA).
2. *What happens with more than N - k interferers?* The $k$-th smallest cell is then an interferer, the threshold jumps to the interferers' level and the target is masked.
3. *Why does OS drift more than CA in spiky clutter?* A spike in CA's window pulls its mean up, which partly protects it. OS's order statistic ignores the few spikes in its window and stays near the bulk of the distribution, while the cell under test can itself be a spike.

## 5. Swerling targets, Pd and the noncentral chi-square tail

**Maths.** A Swerling 0 target has constant amplitude and random phase. With $K$ looks, $2z_0$ is noncentral chi-square with $2K$ degrees of freedom and noncentrality $2K\,\text{SNR}$. Pd of a CFAR detector is $E_Z[P(z_0 > \alpha Z)]$, the exceedance probability at threshold $\alpha Z$ averaged over the density of $Z$. A Swerling 1 target's power is exponential, so with one look Pd has the closed form of section 2.

**Numbers.** CA-CFAR with 24 cells needs 12.62 dB (Swerling 0) and 20.23 dB (Swerling 1) for Pd 0.9 (`cfar_loss_mc_check.csv`). All 520 measured Pd values (four detectors; both windows with one look and Swerling 0 and 1 targets; the 2-D window with 8 looks and Swerling 0 targets) agree with theory under the family rule of section 7: 17 lie outside their 95 % interval, where up to 43 are allowed, and none outside the family-wise 99.9 % interval (`reports/e01_theory/checks.csv`).

**Design choice.** The noncentral chi-square tail is written as a Poisson mixture of central tails, $P(\chi'^2_{2K}(\lambda) > x) = \sum_j \text{Pois}(j; \lambda/2)\, Q(K + j, x/2)$, using only `gammainc` (`cfardet.theory.ncx2Upper`). `TestTheory` checks that it reduces to the central tail at zero noncentrality.

**Rejected.** `ncx2cdf` and `marcumq`, which need the Statistics and Machine Learning and the Communications toolboxes. The theory, simulation and detector code use base MATLAB only, so the tests run on any installation.

**Questions and short answers.**
1. *Why does a fluctuating target need about 7.6 dB more for Pd 0.9?* Its power is often far below its mean. To be found 90 % of the time the mean must be high enough that even weak draws clear the threshold (20.23 against 12.62 dB for CA with 24 cells).
2. *How is Pd of a CFAR detector computed?* Condition on the background estimate $Z$, take the target's exceedance probability at threshold $\alpha Z$, then average over the density of $Z$.
3. *What is a ROC curve here?* Pd against Pfa as $\alpha$ sweeps at a fixed SNR. e01 measures it at 10, 13 and 16 dB for the 1-D window (`reports/e01_theory/roc.csv`).

## 6. Designing the window from the requirements

**Maths and numbers** (all from `design_table.csv`):
- **Training cells.** Of the sizes checked (8, 16, 24, 32, 48 and 64), the smallest whose CA-CFAR loss stays within the 1 dB budget is 24 (0.86 dB; 16 cells lose 1.31 dB).
- **Guard cells.** A tone half a cell off the centre of the cell under test leaks into its neighbours through the Hann window. The leakage into the first training cell is 0 dB with no guard cell, $-14.0$ dB with one, $-30.9$ dB with two and $-40.4$ dB with three, so two guard cells meet the $-30$ dB requirement.
- **2-D window.** Guard 2 x 2 and training 8 range x 4 Doppler cells on each side give $21 \times 13 - 5 \times 5 = 248$ training cells, 120 in each GO/SO half and OS rank 186. The window reaches 2.23 m and 0.38 m/s each side of the cell under test (range cell 0.223 m, speed cell 0.063 m/s). It is 21 range cells across, the same as the network's receptive field (section 11), so both detectors see about the same neighbourhood. With 248 cells, CA's loss for one look is 0.08 dB, so the window size does not limit detection on the maps.

**Design choice.** Each value is the smallest that meets its requirement, computed by `design/design_calculations.m` and stored in `config/detectors.json`; a check in the design step fails if the two disagree.

**Rejected.** Larger 1-D windows. The loss shrinks slowly (0.64 dB at 32 cells, 0.32 dB at 64), while a wider window more often contains a clutter edge or another target.

**Questions and short answers.**
1. *How did you choose 24 training cells?* It is the smallest of the sizes checked whose CA-CFAR loss is within 1 dB of the ideal detector for Pd 0.9 at $10^{-4}$.
2. *Why two guard cells?* With one, a target half a cell off centre still leaks $-14$ dB into the first training cell and raises its own threshold; with two the leakage is $-30.9$ dB.
3. *Why not simply use a much larger window?* The loss falls slowly past 24 cells, and a large window more often straddles a clutter edge or holds another target, which costs far more than the loss it saves.

## 7. Monte Carlo with intervals, and the family rule

**Maths.** A measured rate $k/n$ is binomial. The Clopper-Pearson interval inverts the binomial tail exactly through Beta quantiles (`betaincinv`), so it never undercovers. Knowing a rate $p$ to $\pm r$ (relative) needs about $z^2(1-p)/(r^2 p)$ trials: 3.84 million at $10^{-4}$ for $\pm 10\,\%$. The checks use 10 million cells per rate, which gives about 1,000 false alarms and $\pm 6.2\,\%$, and 20,000 targets per Pd point, which gives $\pm 0.69$ points at Pd 0.5 (`design_table.csv`).

**Family rule.** Hundreds of rates are compared with theory, and about 5 % of them fall outside a 95 % interval by chance. A family passes when the number outside is at most the 99.9 % point of Binomial($n$, 0.05) and no p-value is below $0.001/n$ (a Bonferroni family-wise interval). The first part catches a bias shared by many values, the second a single value that is far off.

**Overdispersion.** When every cell of a map is counted, neighbouring cells share training cells, so their false alarms are slightly correlated and the count varies more than a binomial count. e01 measures that extra variance between independent maps and divides the trials by it before computing the interval; the measured ratio was between 1.00 and 1.12 (`reports/e01_theory/pfa_checks.csv`).

**Design choice.** Every step sets its seed from its JSON file with `rng(seed, 'twister')`, so every number can be made again.

**Rejected.** Normal-approximation intervals, which undercover and can go below zero at small rates. Requiring every value to lie inside its 95 % interval, which a correct detector fails: 520 values would have about 26 outside. A fixed share such as "at most 10 % outside", which does not adapt to the size of the family.

**Questions and short answers.**
1. *How many trials would it take to check a Pfa of 1e-6 to within 10 %?* About 384 million. That is why very low rates are checked with closed forms and only a few Monte Carlo points.
2. *Why Clopper-Pearson rather than the normal approximation?* Near rates of 0 or 1 the normal interval can include impossible values or be too narrow; the exact interval cannot.
3. *Why not require every Monte Carlo value to be inside its 95 % interval?* One value in twenty falls outside by chance, so a large family of correct values would fail. The rule allows the misses chance explains and no more.

## 8. Detector code: integral images, the ring and the edges of the map

**Maths.** An integral image $I(r, d) = \sum_{r' \le r,\, d' \le d} z(r', d')$ gives the sum over any rectangle from four lookups. The training ring is the outer rectangle minus the guard rectangle, and each GO/SO half is a rectangle too. At the edges of a map the window runs out of cells. Three options were implemented: **wrap** (circular), **reflect** (mirror) and **truncate** (only existing cells, with the threshold factor solved for that cell's own count, `alphaMap`).

**Result.** On noise-only profiles, 2 million profile ends per cell (`reports/e03_edges/array_ends.csv`): wrap and truncate stay at the design rate (at most $1.2 \times 10^{-4}$, and the family check passes), while reflect fails in two ways. At the first cell it reaches $3.6 \times 10^{-4}$ for CA, $7.0 \times 10^{-4}$ for GO and $6.4 \times 10^{-4}$ for OS: the mirrored cells repeat the neighbours of the cell under test, so the estimate has fewer independent cells than $\alpha$ assumes. At cells 3 to 8 the mirror maps one training position back onto the cell under test itself, so a strong cell raises its own threshold and false alarms almost vanish (GO had none in 12 million cells).

**Design choice.** Truncate along range and wrap along Doppler, which is periodic by nature. `localMaxima2d` keeps cells that are the largest of their 3 x 3 neighbourhood, so a target gives one candidate.

**Rejected.** Reflect (wrong false-alarm rate at the edges) and wrap along range (it uses the far end of the range axis as if it were next to the near end).

**Questions and short answers.**
1. *Why is wrap wrong for range?* The far end of the range axis is a different place with a different background, so its cells say nothing about the near end.
2. *Why does mirror padding raise false alarms?* The duplicated cells carry no new information, so the background estimate is noisier than $\alpha$ assumes.
3. *What does truncation cost?* Fewer training cells near the edge, so a larger $\alpha$ and a little more CFAR loss there, but the false-alarm rate stays right.

## 9. K-distributed and Weibull clutter, and drawing them

**K distribution (compound Gaussian).** $x = \sqrt{\tau}\,w$ with speckle $w \sim \mathcal{CN}(0, 1)$ and texture $\tau \sim$ Gamma($\nu$, $1/\nu$). The texture is the local clutter power, which varies slowly (sea swell, ground cover); the speckle varies from cell to cell. Small $\nu$ is spiky, large $\nu$ approaches Gaussian. **Weibull:** amplitude of shape $c$, scaled to unit mean power; $c = 2$ is Rayleigh. Both have closed-form intensity tails ([01_theory.md](01_theory.md#15-clutter-models)).

**A built-in repeat.** For $\nu = 1/2$, $K_{1/2}(x) = \sqrt{\pi/(2x)}\,e^{-x}$ turns the K tail into $P(z > t) = e^{-\sqrt{2t}}$, which is exactly the Weibull tail for $c = 1$. With texture drawn per cell, the two conditions are the same clutter drawn by different code, and their false-alarm rates in e04 agree to within counting error: CA $1.50 \times 10^{-2}$ for both, OS $2.64 \times 10^{-2}$ against $2.63 \times 10^{-2}$ (`drift.csv`).

**Drawing the texture.** `gammaRnd` uses the Marsaglia and Tsang squeeze method, multiplied by $U^{1/\nu}$ for shapes below 1, and $-\ln U$ for shape 1. The generators were checked against the closed-form tails at 36 points (10 million draws each): 4 values lie outside their 95 % interval, where 7 are allowed, and every mean is within 2.4 standard errors of 1 (`reports/e02_clutter/checks.csv`, `means.csv`).

**Texture correlation.** Drawn per cell (the hardest case), constant over blocks of 16 range cells, or one value per range cell shared across Doppler. Weibull clutter is drawn per cell.

**Rejected.** `gamrnd` and `wblrnd` from the Statistics and Machine Learning Toolbox (base MATLAB only, section 5), and a texture for Weibull clutter, which has no speckle and texture split.

**Questions and short answers.**
1. *Why is sea clutter modelled as compound Gaussian?* Many scatterers in a cell give Gaussian speckle, but the number and strength of the scatterers change with the swell, which modulates the local power. That modulation is the texture.
2. *What does the K shape parameter mean physically?* How strongly the local power fluctuates: small $\nu$ means a few strong spikes with long quiet stretches between them.
3. *Why does texture correlation matter for CFAR?* If the texture is constant over the window, the training cells share the local power of the cell under test and the estimate follows it. In K clutter with $\nu = 0.5$, CA's false-alarm rate is $1.5 \times 10^{-2}$ with texture per cell and $2.0 \times 10^{-3}$ with texture per block of 16 cells (`drift.csv`).

## 10. Where the classic detectors break

**False-alarm drift (e04).** Every threshold factor assumes an exponential tail. With 24 training cells, CNR 20 dB and a design rate of $10^{-4}$ (`drift.csv`):
- Gaussian clutter: every detector holds the design rate (the family check passes).
- K clutter, $\nu = 0.5$, texture per cell: $1.2 \times 10^{-2}$ (GO) to $2.6 \times 10^{-2}$ (OS).
- Weibull, $c = 0.6$: $2.8 \times 10^{-2}$ (GO) to $8.7 \times 10^{-2}$ (OS), which is 867 times the design rate.
- Weibull, $c = 2$ (Rayleigh, so Gaussian): all close to $10^{-4}$ again.

With texture constant over 16 cells, CA's rate at $\nu = 0.5$ falls from $1.5 \times 10^{-2}$ to $2.0 \times 10^{-3}$ and GO's from $1.2 \times 10^{-2}$ to $7.0 \times 10^{-4}$, but SO's rises to $5.7 \times 10^{-2}$: at every block border it picks the quieter block.

**Detection at a matched false-alarm rate.** When each threshold factor is reset per condition so that the measured rate is exactly $10^{-4}$, the signal-to-clutter-plus-noise ratio (SCNR) for Pd 0.9 is 20.54 to 20.99 dB in Gaussian clutter, 27.99 to 29.21 dB in K clutter with $\nu = 0.5$ and 36.76 to 37.73 dB in Weibull clutter with $c = 0.6$ (`reports/e04_drift/matched_summary.csv`). In every condition with texture drawn per cell the four detectors stay within 1.7 dB of each other, while the clutter itself costs 7.5 dB (K) and 16.5 dB (Weibull) for CA. Once the false-alarm rate is fixed, choosing between CA, GO, SO and OS matters much less than setting the threshold for the clutter.

**Edges and close targets (e03).** OS is best with close targets, GO at clutter edges, SO is worst at edges and at texture borders, and CA is in between. No single classic detector wins everywhere.

**Questions and short answers.**
1. *Your CA-CFAR gives a hundred times more false alarms than designed over the sea. Why, and what do you do?* The clutter is spiky and the threshold factor assumes an exponential tail. Re-derive $\alpha$ for the clutter model, or estimate the clutter shape and adapt $\alpha$ to it, or sum more independent looks.
2. *Which classic CFAR detector handles both close targets and clutter edges?* None of the four alone: OS handles close targets, GO handles edges. Handling both needs a detector that chooses its estimate from the local scene, which was not built here.
3. *Why compare detectors at a matched false-alarm rate at all?* Otherwise a detector that simply fires more often looks better at detection. In Weibull clutter with $c = 0.6$, OS "needs" only 15.19 dB as designed, because its threshold sits far too low (`matched_summary.csv`).

## 11. The learned detector

**Network.** Five 3 x 3 convolutions with dilations 1, 2, 4, 2, 1, 16 channels and ReLU, then a 1 x 1 convolution to one logit per cell (`cfardet.learn.detectorNet`). That is 9,457 parameters and 9,376 multiply-adds per cell, and the receptive field is $1 + 2(1 + 2 + 4 + 2 + 1) = 21$ cells per axis, the width of the CFAR window in range (`design_table.csv`). The network has no input layer, so one trained on 64 x 64 crops scores whole maps of any size. Its convolutions pad with zeros, which is the map's median level after the input transform below.

**Input.** $\ln z - \text{median}(\ln z)$. The logarithm turns the unknown noise scale into an added constant and subtracting the median removes it, so the input does not change when the whole map is scaled. It does not remove local changes of level: the network has to learn the local adaptation that CFAR does by construction. One variant, `cnn_sim_logcfar`, gets $\ln(z / Z_{CA})$ instead, which builds the CFAR idea into the input.

**Labels and loss.** The peak cell of each target is 1, every other cell 0. The loss is binary cross-entropy with positive cells weighted 50 times. With a mean of 4 targets on a 64 x 64 map, positive cells are 0.1 % of the cells and 4.7 % of the weighted loss (`design_table.csv`). In maps of the radar's format the window spreads a target over its neighbours, so the 3 x 3 neighbours of a labelled cell are left out of the loss.

**Training.** Adam, learning rate $10^{-3}$, scenes drawn on the fly from the network's seed (8,000 maps per epoch for the simulation study, 3,000 crops for the radar format), 15 epochs, stopping after 4 epochs without a better validation loss, and keeping the epoch with the lowest validation loss. The validation maps come from seed + 1 and the calibration maps from seed + 2, so no stored data set is needed. The state is saved after every epoch, so a stopped run continues from the last epoch it finished; `TestLearn` checks that stopping and continuing leaves the earlier epochs unchanged.

**Threshold.** A network gives scores, not a false-alarm rate. Its threshold is the logit that target-free calibration maps, drawn like the training mix, exceed at a pooled rate of $10^{-4}$. Nothing makes that rate hold in a scene unlike the calibration maps: that is the CFAR property a network lacks by construction.

**Networks trained.** `cnn_sim` (one look, K, Weibull and plain noise), `cnn_sim_konly` (no Weibull clutter, to test a clutter family outside training), `cnn_sim_logcfar` (the input variant), `cnn_radar` (8 looks, maps in the format of the recordings) and `cnn_radar_smear` (as `cnn_radar`, with 40 % of targets smeared over 0.5 to 2.5 m/s in Doppler). Settings: `config/learned.json`.

**Rejected.** A larger U-Net: more parameters than the data and the CPU justify, and a receptive field far wider than the CFAR window, which would make the comparison unfair. Training on the recordings: their labels come from a camera and miss objects, and the recordings are the test. A training time limit: it makes the trained network depend on the speed of the computer.

**Questions and short answers.**
1. *Why log power minus the median as input?* It removes the unknown overall scale exactly, so the network cannot learn the absolute noise level of its training data; it still has to learn local adaptation.
2. *How do you set a network detector's threshold for a false-alarm rate?* Score many target-free scenes like those it will meet and take the score exceeded by the wanted share of cells. Then measure the rate on other scenes, because it can drift.
3. *Why does each network train for a fixed number of epochs instead of a time budget?* A time budget makes the result depend on how fast and how busy the computer is, so a rerun elsewhere would stop at another epoch and give another network.

## 12. As designed and matched comparisons on simulated maps

**Three questions.** *As designed* asks what each detector does with its own threshold rule (Gaussian theory for CFAR, the calibration set for a network): that is what a deployed radar gets. *Shared calibration* gives every detector one threshold set on the same maps with clutter in them, so no detector has seen more than another. *Matched* resets every threshold per condition so that all reach exactly $10^{-4}$ on that condition's target-free cells, then asks how much SINR each needs for Pd 0.9. Matched needs the true clutter statistics, which no radar has, but it separates detecting power from false-alarm control.

**Set-up (e07).** Fourteen conditions on one-look 64 x 64 maps (`config/compare_sim.json`): noise, K clutter with five shapes, K clutter with one texture value per range cell, Weibull clutter with five shapes, a clutter edge in range and a clutter band in Doppler. Each condition has 5 million counted cells, only from the interior of the maps (10 cells from every border), and Swerling 1 targets at four fixed cells outside each other's windows, 4,000 per SINR level from 0 to 40 dB. In noise every CFAR detector must hold the design rate and follow the closed-form Pd; everything else is a measurement. The K condition with $\nu = 0.5$ and the Weibull condition with $c = 1$ are the same clutter (section 9), so they repeat each other.

**Why log-t belongs in the comparison.** For a Weibull amplitude of shape $c$, $\ln z = a + \tfrac{2}{c}\ln E$. Subtracting the window's mean removes $a$, dividing by its standard deviation removes $2/c$, so the statistic has one distribution for all shapes. It is the classic answer to exactly the clutter that hurts CA-CFAR most, and leaving it out would compare the network with a weak opponent. Its price is a noisier normalisation (two estimated parameters instead of one).

**Bootstrap interval for an SINR.** The SINR for Pd 0.9 is read off a measured curve, so it has no binomial interval of its own. Maps are drawn again with replacement, the curve is rebuilt and read again, 1,000 times; the middle 95 % of the readings is the interval. Using the same drawn maps for every detector makes the difference of two detectors much less noisy than the two values, because a hard map is hard for both.

**Rejected.** One training run (its false-alarm rate is a single draw), picking the best of several runs (that selects on the test), and comparing only thresholds from theory with calibrated ones (it gives the network information the CFAR detectors did not get).

**Questions and short answers.**
1. *A shared calibration makes CFAR's false alarms drop. What does it cost?* One threshold must cover the spikiest clutter in the mix, so it is higher than needed in plain noise and weak targets there are lost.
2. *Why can't a radar use the matched thresholds?* They come from the true statistics of each scene, which a radar would have to estimate, and estimating them is the problem CFAR solves.
3. *Why count only interior cells?* CFAR truncates or wraps at the border while the network pads with zeros. Counting border cells would mix the edge rules into the comparison of detectors.
4. *Where could a network beat every CFAR detector with this window?* Where the clutter has structure that a fixed rectangular window cannot follow but the network can learn, such as clutter power that changes along range or a band in Doppler. The last two conditions test exactly that.

## 13. Measured range-Doppler maps

**Maths.** Each raw frame (128 samples x 255 chirp loops x 4 receivers x 2 transmitters) gets a periodic Hann window and an FFT along the samples (range) and along the chirps (Doppler). Each FFT is divided by its window sum, zero speed is moved to column 128 with `fftshift`, and $|x|^2$ is summed over the 8 virtual channels, so noise in a cell is Gamma(8). For white noise a periodic Hann window turns the DFT into $Y_k = 0.5X_k - 0.25X_{k-1} - 0.25X_{k+1}$. The variance of $Y_k$ is $0.375$ and the covariance of neighbours is $-0.25$, so neighbouring cells have complex correlation $-2/3$ and power correlation $4/9$. The same identity lets the simulator apply the window directly to the transform cells.

**Radar numbers** (`design_table.csv`): range cell 0.223 m, maximum range 28.55 m, wavelength 3.88 mm, unambiguous speed $\pm 8.08$ m/s, speed cell 0.063 m/s.

**Design choice.** The range-Doppler step is written here from the equations (`cfardet.data.rangeDopplerPower`), and `TestData` checks that a tone at a known range and speed lands in the right cell with the expected power. e05 measures the noise floor against range on the tuning days, and the radar-format simulator scales its noise with it. The archive is unpacked one recording at a time, radar frames and labels only.

**Rejected.** `hann` from the Signal Processing Toolbox (base MATLAB only; the window is one line), and unpacking the whole archive, which closed MATLAB Online when it was tried.

**Questions and short answers.**
1. *Why does a Hann window correlate neighbouring cells?* Multiplying by the window convolves the spectrum with three taps, so each output cell mixes three input cells and neighbours share two of them.
2. *Why is the noise in a measured cell Gamma(8)?* The power of each virtual channel is exponential, and the map sums 8 independent channels.
3. *Why divide each FFT by its window sum?* A tone then gives the same peak value whatever the window, so target and noise powers are in known units and comparable with the simulator.

## 14. Scoring detections against labels on the recordings

**Candidates and statistics.** Every detector decides on the same candidates: 3 x 3 local maxima of the power map from 1 to 27.6 m. Each candidate gets one statistic per detector, scaled so the design point is one number: power over the design threshold for CFAR (detection above 1), logit minus the calibrated threshold for a network (above 0), and the margin in dB for the chip-style detector, which has no design point.

**Labels.** Positions come from a camera-based detector with depth. Each labelled object gets a radial speed from a straight-line fit of its range over 11 frames, kept only when at least 10 of them hold the object and its fitted ground speed is at most 20 m/s. A scored label is a pedestrian, cyclist or car moving at 0.5 m/s or more, from 1 to 27.6 m and within 50 degrees of boresight: one road user in one frame.

**Found and stray.** A scored label is found when a candidate above threshold lies inside its range gate (1.5 m, cars 2.5 m) and within 1.0 m/s of its speed, with the difference folded into the unambiguous interval. A moving candidate (0.3 m/s or more) that matches no label at all, scored or not, is a stray detection. Stray detections are a proxy for false alarms, not a bound: they include real movers without labels, and they miss false alarms inside a label's gate.

**Split and operating points.** Every choice uses the tuning days (2019-04-09 and 2019-04-30, every third frame); the test days (2019-05-09 and 2019-05-29, every frame) are scored with thresholds fixed on the tuning days. An earlier Python version scored them once already, so they are held out from every choice of threshold but not unseen (DECISIONS D15). Because the true false-alarm rate is unknown, detectors are compared at an equal stray rate: OS-CFAR's own stray rate at its design point, and a strict 3 stray detections per frame. Differences in found between detectors get a paired bootstrap interval that resamples whole recordings (2,000 draws, seed 2034).

**The chip-style detector.** Two 1-D passes on log power, as radar chips often do: smallest-of in range (8 training and 4 guard cells per side) and cell averaging in Doppler (4 and 2, wrapping). Its statistic is the smaller of the two margins in dB.

**Rejected.** A split by frame (neighbouring frames show nearly the same scene, so it would leak) and a comparison at each detector's design point only (the network's calibration on simulated maps would then decide the result).

**Questions and short answers.**
1. *Why split by recording day and not by frame?* Neighbouring frames are almost the same scene; a frame split would put the same objects on both sides and inflate the score.
2. *Why is the stray rate not the false-alarm rate?* Unlabelled pedestrians, cyclists or cars give real detections that match no label, and false alarms inside a label's gate are never counted.
3. *Why does the bootstrap resample whole recordings?* Frames of one recording are strongly correlated, so resampling frames would make the interval far too narrow.

## 15. A run that can stop and carry on

**What it does.** `run_all` runs the steps in order and computes a checksum for each: an Adler-32 sum of the step's code, its settings files and the run mode, together with those of every step whose results it uses (`cfardet.report.fingerprint`). A step that passed with the same checksum is skipped, so a stopped run carries on where it ended, and a change upstream reruns only the steps that depend on it. Long steps also save partial results (one recording, one network, one simulated condition) under a key of their settings and of the step's checksum (`partKey`), so results of older code are never mixed into a new run. Finished results are copied to MATLAB Drive, because MATLAB Online deletes the files of a run when it closes. The download checks that the file starts like a zip archive: a link out of quota serves a small web page with HTTP status 200, which is deleted with a clear message instead of being resumed into.

**Rejected.** Timestamps instead of checksums (a fresh unpack gives every file a new time) and one long run with no checkpoints (MATLAB Online closing midway would lose hours).

**Questions and short answers.**
1. *Why a checksum of the content rather than file times?* Unpacking the code again changes every file time but no content, and a step should rerun only when what it computes could have changed.
2. *Why do partial results carry the step's checksum?* So that a partial result saved by older code, for example one restored from MATLAB Drive, is never mixed with results of the new code.
3. *How does the download tell a quota page from the archive?* A zip archive starts with the bytes `PK\x03\x04`. A web page served in its place starts with HTML, and its HTTP status is 200, so only the content shows the difference.
