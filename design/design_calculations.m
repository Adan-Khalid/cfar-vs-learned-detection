function T = design_calculations()
%DESIGN_CALCULATIONS Window, threshold, test and network sizes derived from the problem statement.
%   T = design_calculations() prints the design table and saves it to
%   reports/design/design_table.csv (columns section, quantity, value, unit, rule).
%   Every value follows from the problem statement below and the closed forms in
%   docs/01_theory.md; nothing here is measured. The implementation (+cfardet) is tested
%   against this table, and config/detectors.json holds the values chosen here.
%
%   Problem statement
%     1. Decide target or no target in every cell at a false-alarm rate of 1e-4 per cell.
%     2. Detect a Swerling 1 target with probability 0.9 while losing at most 1 dB to the
%        ideal detector (known noise power) in Gaussian noise.
%     3. Simulated profiles and maps have one look. Measured maps come from a TI AWR1843
%        radar: 128 samples x 255 chirp loops x 4 receivers x 2 transmitters, periodic Hann
%        windows, power summed over the 8 virtual channels (8 looks).
%     4. Keep main-lobe power of a target out of its own training cells (leakage below
%        -30 dB of the peak).
%     5. Every measured rate is to be known to +-10 % (relative) at 95 % confidence.
%     6. The learned detector should see about the same neighbourhood as the CFAR window.

ps = struct('pfa', 1e-4, 'pd', 0.9, 'lossBudgetDb', 1.0, 'leakageDb', -30, ...
            'relHalfWidth', 0.10, 'confidence', 0.95, 'osFraction', 0.75);
radar = struct('f0', 77e9, 'slope', 21e12, 'fs', 4e6, 'nSamples', 128, 'nLoops', 255, ...
               'tChirp', 60e-6, 'nTx', 2, 'nRx', 4);
looksMeasured = radar.nTx * radar.nRx;
rows = cell(0, 5);

% 1. Ideal detector (known noise power)
t1 = -log(ps.pfa);
t8 = gammaincinv(ps.pfa, looksMeasured, 'upper');
snrIdeal = t1 / -log(ps.pd) - 1;  % Swerling 1, one look: Pd = exp(-T / (1 + SNR))
rows = addRow(rows, 'ideal detector', 'threshold, 1 look', t1, 'x noise power', ...
              'T = ln(1/Pfa)');
rows = addRow(rows, 'ideal detector', 'threshold, 1 look', 10 * log10(t1), 'dB over noise', ...
              '10 log10 T');
rows = addRow(rows, 'ideal detector', 'threshold, 8 looks', t8 / looksMeasured, ...
              'x mean noise', 'Q(8, T) = Pfa, divided by the mean 8');
rows = addRow(rows, 'ideal detector', 'SNR for Pd 0.9, Swerling 1', 10 * log10(snrIdeal), ...
              'dB', '1 + SNR = T / ln(1/Pd)');

% 2. 1-D training cells: smallest even N whose CA-CFAR loss meets the budget
candidates = [8 16 24 32 48 64];
chosenN = NaN;
for n = candidates
    loss = lossDb("ca", n, 0, n / 2, ps, snrIdeal);
    rows = addRow(rows, '1-D window', sprintf('CA-CFAR loss, N=%d', n), loss, 'dB', ...
                  'Swerling 1, Pd 0.9, Pfa 1e-4, closed form');
    if isnan(chosenN) && loss <= ps.lossBudgetDb
        chosenN = n;
    end
end
kOs = round(ps.osFraction * chosenN);
rows = addRow(rows, '1-D window', 'training cells N (chosen)', chosenN, 'cells', ...
              sprintf('smallest N with CA loss <= %.1f dB', ps.lossBudgetDb));
rows = addRow(rows, '1-D window', 'training cells per side', chosenN / 2, 'cells', 'N / 2');
rows = addRow(rows, '1-D window', 'OS rank k', kOs, '', 'round(0.75 N)');
for m = ["ca", "go", "so", "os"]
    rows = addRow(rows, '1-D window', sprintf('alpha %s, 1 look', upper(m)), ...
                  alphaFor(m, chosenN, kOs, 1, ps.pfa, chosenN / 2), '', 'solve Pfa(alpha) = 1e-4');
    rows = addRow(rows, '1-D window', sprintf('CFAR loss %s', upper(m)), ...
                  lossDb(m, chosenN, kOs, chosenN / 2, ps, snrIdeal), 'dB', ...
                  'Swerling 1, Pd 0.9, closed form');
end

% 3. Guard cells from the Hann window: smallest guard whose first training cell sees
%    less than -30 dB of a target that sits half a cell off a cell centre
guardChosen = NaN;
for g = 0:3
    leak = hannLeakageDb(radar.nSamples, g);
    rows = addRow(rows, 'guard cells', sprintf('leakage into first training cell, guard %d', g), ...
                  leak, 'dB', 'Hann-windowed tone half a cell off centre');
    if isnan(guardChosen) && leak <= ps.leakageDb
        guardChosen = g;
    end
end
rows = addRow(rows, 'guard cells', 'guard cells per side (chosen)', guardChosen, 'cells', ...
              sprintf('smallest guard with leakage <= %d dB', ps.leakageDb));

% 4. 2-D window on range-Doppler maps (range x Doppler)
guard2 = [guardChosen guardChosen];
train2 = [8 4];
outer = 2 * (guard2 + train2) + 1;
inner = 2 * guard2 + 1;
n2 = prod(outer) - prod(inner);
% Split along range: the CUT's own range row is in neither half.
half2 = (n2 - (outer(2) - inner(2))) / 2;
k2 = round(ps.osFraction * n2);
rangeCell = 299792458 * radar.fs / (2 * radar.slope * radar.nSamples);
lambda = 299792458 / (radar.f0 + 0.5 * radar.slope * radar.nSamples / radar.fs);
vMax = lambda / (4 * radar.nTx * radar.tChirp);
speedCell = 2 * vMax / radar.nLoops;
rows = addRow(rows, '2-D window', 'training cells N', n2, 'cells', ...
              'outer (2(g+t)+1) product minus guard block, g=[2 2], t=[8 4]');
rows = addRow(rows, '2-D window', 'cells per GO/SO half', half2, 'cells', ...
              'split along range, CUT range row in neither half');
rows = addRow(rows, '2-D window', 'OS rank k', k2, '', 'round(0.75 N)');
rows = addRow(rows, '2-D window', 'range extent each side', (guard2(1) + train2(1)) * rangeCell, ...
              'm', '(g + t) x range cell');
rows = addRow(rows, '2-D window', 'Doppler extent each side', ...
              (guard2(2) + train2(2)) * speedCell, ...
              'm/s', '(g + t) x speed cell');
for m = ["ca", "go", "so", "os"]
    rows = addRow(rows, '2-D window', sprintf('alpha %s, 1 look', upper(m)), ...
                  alphaFor(m, n2, k2, 1, ps.pfa, ...
                           half2), '', 'simulated maps; solve Pfa(alpha) = 1e-4');
    rows = addRow(rows, '2-D window', sprintf('alpha %s, 8 looks', upper(m)), ...
                  alphaFor(m, n2, k2, looksMeasured, ps.pfa, half2), '', ...
                  'measured maps; numerical integral');
end
rows = addRow(rows, '2-D window', 'CFAR loss CA, 1 look', lossDb("ca", n2, k2, half2, ps, ...
                                                                 snrIdeal), ...
              'dB', 'Swerling 1, Pd 0.9');

% 5. Measured radar cells
rows = addRow(rows, 'radar', 'range cell', rangeCell, 'm', 'c fs / (2 S Ns)');
rows = addRow(rows, 'radar', 'maximum range', radar.nSamples * rangeCell, 'm', 'Ns x range cell');
rows = addRow(rows, 'radar', 'wavelength at chirp centre', lambda * 1e3, 'mm', ...
              'c / (f0 + S Ns / (2 fs))');
rows = addRow(rows, 'radar', 'maximum unambiguous speed', vMax, 'm/s', 'lambda / (4 Ntx Tc)');
rows = addRow(rows, 'radar', 'speed cell', speedCell, 'm/s', '2 vmax / loops');
rows = addRow(rows, 'radar', 'looks per cell', looksMeasured, '', 'Ntx x Nrx, power summed');

% 6. Monte Carlo sizes
z = sqrt(2) * erfinv(ps.confidence);
nNeeded = z^2 * (1 - ps.pfa) / (ps.relHalfWidth^2 * ps.pfa);
rows = addRow(rows, 'Monte Carlo', 'trials for +-10 % at Pfa 1e-4', nNeeded, 'trials', ...
              'z^2 (1 - p) / (r^2 p)');
for n = [5e6 1e7]
    rows = addRow(rows, 'Monte Carlo', sprintf('expected false alarms in %g million cells', ...
                                               n / 1e6), ...
                  n * ps.pfa, 'counts', 'n p');
    rows = addRow(rows, 'Monte Carlo', sprintf('relative half-width with %g million cells', ...
                                               n / 1e6), ...
                  100 * z * sqrt((1 - ps.pfa) / (n * ps.pfa)), '%', 'z sqrt((1 - p) / (n p))');
end
rows = addRow(rows, 'Monte Carlo', 'half-width of Pd 0.5 with 20,000 trials', ...
              100 * z * sqrt(0.25 / 2e4), 'points', 'z sqrt(p (1 - p) / n)');

% 7. Learned detector size
channels = 16;
dil = [1 2 4 2 1];
params = (9 * 1 * channels + channels) + (numel(dil) - 1) * (9 * channels^2 + channels) + ...
    (channels + 1);
macs = 9 * channels + (numel(dil) - 1) * 9 * channels^2 + channels;
rf = 1 + 2 * sum(dil);
rows = addRow(rows, 'learned detector', 'receptive field', rf, 'cells per axis', ...
              '1 + 2 sum(dilations), dilations 1 2 4 2 1');
rows = addRow(rows, 'learned detector', 'CFAR window it compares with', outer(1), ...
              'range cells', '2 (g + t) + 1');
rows = addRow(rows, 'learned detector', 'parameters', params, '', ...
              '5 layers 3 x 3 with 16 channels, then 1 x 1');
rows = addRow(rows, 'learned detector', 'multiply-adds per cell', macs, '', 'sum over layers');
posPerMap = 4;  % mean of 0 to 8 targets on a 64 x 64 map
cells = 64 * 64;
rows = addRow(rows, 'learned detector', 'positive cells per training map', posPerMap / cells, ...
              'fraction', 'mean 4 targets on 64 x 64');
rows = addRow(rows, 'learned detector', 'share of loss from positives, weight 50', ...
              50 * posPerMap / (50 * posPerMap + cells - posPerMap), 'fraction', ...
              'w p / (w p + (1 - p))');

T = cell2table(rows, 'VariableNames', {'section', 'quantity', 'value', 'unit', 'rule'});
out = fullfile(fileparts(fileparts(mfilename('fullpath'))), 'reports', 'design');
if ~isfolder(out)
    mkdir(out);
end
writetable(T, fullfile(out, 'design_table.csv'));
fprintf('\nDesign table (reports/design/design_table.csv)\n');
for i = 1:height(T)
    fprintf('  %-17s %-48s %12.6g %s\n', T.section{i}, T.quantity{i}, T.value(i), T.unit{i});
end
end

% ------------------------------------------------------------------ local functions
function rows = addRow(rows, section, quantity, value, unit, rule)
rows(end + 1, :) = {section, quantity, value, unit, rule};
end

function a = alphaFor(method, n, k, looks, pfa, half)
% Threshold factor that gives the design Pfa; solved on log Pfa, which falls with alpha.
% half: cells in each GO/SO half.
% The upper end is the first doubling of alpha that brings Pfa below the target, so
% Pfa stays far above the double-precision floor at both ends of the bracket.
f = @(la) log(pfaOf(method, exp(la), n, k, looks, half)) - log(pfa);
hi = 1;
while pfaOf(method, hi, n, k, looks, half) > pfa
    hi = 2 * hi;
end
a = exp(fzero(f, [log(1e-4) log(hi)]));
end

function p = pfaOf(method, a, n, k, looks, h)
% False-alarm rate of a detector in Gamma(looks, 1) noise (docs/01_theory.md, 1.2);
% h is the number of cells in each GO/SO half.
switch method
    case "ca"
        nk = n * looks;
        j = 0:looks - 1;
        t = a / n;
        p = sum(exp(gammaln(nk + j) - gammaln(nk) - gammaln(j + 1) + j * log(t) - ...
                    (nk + j) * log1p(t)));
    case {"go", "so"}
        if looks == 1
            t = a / h;
            kk = 0:h - 1;
            pSo = 2 * sum(exp(gammaln(h + kk) - gammaln(h) - gammaln(kk + 1) - ...
                              (h + kk) * log(2 + t)));
            if method == "so"
                p = pSo;
            else
                p = 2 * (1 + t)^(-h) - pSo;
            end
        else
            % side mean ~ Gamma(h K, 1/h): integrate the density of the larger or smaller side
            shape = h * looks;
            g = @(zz) h * exp((shape - 1) * log(h * zz) - h * zz - gammaln(shape));
            G = @(zz) gammainc(h * zz, shape);
            if method == "go"
                dens = @(zz) 2 * g(zz) .* G(zz);
            else
                dens = @(zz) 2 * g(zz) .* (1 - G(zz));
            end
            lo = gammaincinv(1e-15, shape) / h;
            hi = gammaincinv(1e-15, shape, 'upper') / h;
            p = integral(@(zz) dens(zz) .* gammainc(a * zz, looks, 'upper'), lo, hi, ...
                         'RelTol', 1e-10, 'AbsTol', 0, 'Waypoints', looks);
        end
    case "os"
        if looks == 1
            i = 0:k - 1;
            p = exp(sum(log(n - i) - log(n - i + a)));
        else
            % k-th order statistic = F^-1(U), U ~ Beta(k, n - k + 1)
            b = n - k + 1;
            dens = @(u) exp((k - 1) * log(u) + (b - 1) * log1p(-u) - betaln(k, b));
            lo = betaincinv(1e-15, k, b);
            hi = betaincinv(1e-15, k, b, 'upper');
            p = integral(@(u) dens(u) .* gammainc(a * gammaincinv(u, looks), looks, 'upper'), ...
                         lo, hi, 'RelTol', 1e-10, 'AbsTol', 0, 'Waypoints', (k - 1) / (n - 1));
        end
end
end

function loss = lossDb(method, n, k, half, ps, snrIdeal)
% One look, Swerling 1: Pd = Pfa(alpha / (1 + SNR)), so 1 + SNR = alpha / x with Pfa(x) = Pd.
a = alphaFor(method, n, k, 1, ps.pfa, half);
x = alphaFor(method, n, k, 1, ps.pd, half);
loss = 10 * log10((a / x - 1) / snrIdeal);
end

function leak = hannLeakageDb(n, guard)
% Power in the first training cell (guard + 1 cells from the cell under test) relative to the
% cell under test, for a tone half a cell off the CUT's centre, on the side the tone leans to
% (the worst side, guard + 0.5 cells from the tone).
w = 0.5 - 0.5 * cos(2 * pi * (0:n - 1) / n);  % periodic Hann
c = n / 2;                                     % CUT at 0-based cell c, tone at c + 0.5
x = fft(w .* exp(2i * pi * (c + 0.5) * (0:n - 1) / n));
pw = abs(x).^2;
leak = 10 * log10(pw(c + 1 + guard + 1) / pw(c + 1));
end
