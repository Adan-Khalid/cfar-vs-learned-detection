function result = e01_theory_checks(mode)
%E01_THEORY_CHECKS CA, GO, SO and OS-CFAR in Gaussian noise against the closed forms.
%   result = e01_theory_checks('full') or e01_theory_checks('quick')
%   For the 1-D window (N = 24) and the 2-D window (N = 248) it measures
%     1. the false-alarm rate on independent cells, 1 and 8 looks, at each design rate;
%     2. the false-alarm rate of the detector code itself (cfardet.detect.cfar1d and
%        cfar2d) on noise-only profiles and maps with wrapped edges;
%     3. Pd against SNR: Swerling 0 and 1 with one look, and Swerling 0 with 8 looks on
%        the 2-D window (the measured maps' channel sum);
%     4. ROC curves of the 1-D window at three SNRs (Swerling 1);
%     5. the CFAR loss from theory, and Pd measured at the SNR theory gives for Pd 0.9.
%   Each family of measured rates passes the rule of cfardet.eval.familyPass: no more values
%   outside their 95 % interval than chance allows, and none outside the family-wise 99.9 %
%   interval (docs/01_theory.md, 1.8).
%   The threshold factors and CFAR losses must also agree with design/design_calculations.m,
%   which computes them with separate code.
%   Writes to reports/e01_theory/ (reports/quick/e01_theory/ in quick mode).
if nargin < 1
    mode = 'full';
end
cfg = cfardet.settings('theory');
det = cfardet.settings('detectors');
sz = cfg.sizes.(mode);
out = cfardet.report.outDir(mode, 'e01_theory');
rng(cfg.seed, 'twister');
dets = det.methods;
win = windows(det);
t0 = tic;

% 1. False-alarm rate on independent cells
rows = {};
k = [];
for w = 1:numel(win)
    for looks = cfg.looks
        r = cfardet.sim.cellRatios(win(w).n, sz.cell_trials, looks=looks, halves=win(w).halves);
        for m = 1:numel(dets)
            for p = sz.pfa_design
                a = alphaOf(dets{m}, p, win(w), looks);
                rows(end + 1, :) = {'cells', win(w).name, looks, dets{m}, p, a, ...
                                    sz.cell_trials, 1}; %#ok<AGROW>
                k(end + 1, 1) = sum(r.(dets{m}) > a); %#ok<AGROW>
            end
        end
        fprintf('e01: independent cells, %s, %d looks (%.0f s)\n', win(w).name, looks, toc(t0));
    end
end

% 2. False-alarm rate of the detector code on noise-only profiles and maps
for w = 1:numel(win)
    if win(w).is2d
        shape = [64 64];
        level = 'maps';
    else
        shape = 256;
        level = 'profiles';
    end
    per = prod(shape);
    nArrays = ceil(sz.map_cells / per);
    for looks = cfg.looks
        counts = zeros(numel(dets), numel(sz.pfa_design));
        squares = zeros(numel(dets), numel(sz.pfa_design));   % sum of per-array counts^2
        alphas = zeros(numel(dets), numel(sz.pfa_design));
        for m = 1:numel(dets)
            for j = 1:numel(sz.pfa_design)
                alphas(m, j) = alphaOf(dets{m}, sz.pfa_design(j), win(w), looks);
            end
        end
        if win(w).is2d
            for i = 1:nArrays
                x = cfardet.clutter.gammaRnd(looks, 1, shape);
                for m = 1:numel(dets)
                    r = cfardet.detect.cfar2d(x, dets{m}, guard=win(w).guard, ...
                                              train=win(w).train, looks=looks, ...
                                              edge={'wrap', 'wrap'}, alpha=1);
                    c = sum(r.ratio(:) > alphas(m, :), 1);
                    counts(m, :) = counts(m, :) + c;
                    squares(m, :) = squares(m, :) + c.^2;
                end
            end
        else
            batch = 400;
            for i0 = 1:batch:nArrays
                b = min(batch, nArrays - i0 + 1);
                x = cfardet.clutter.gammaRnd(looks, 1, [b shape]);
                for m = 1:numel(dets)
                    r = cfardet.detect.cfar1d(x, dets{m}, guard=win(w).guard, ...
                                              train=win(w).train, looks=looks, ...
                                              edge='wrap', alpha=1);
                    c = reshape(sum(r.ratio > reshape(alphas(m, :), 1, 1, []), 2), b, []);
                    counts(m, :) = counts(m, :) + sum(c, 1);
                    squares(m, :) = squares(m, :) + sum(c.^2, 1);
                end
            end
        end
        for m = 1:numel(dets)
            for j = 1:numel(sz.pfa_design)
                % Neighbouring cells share training cells, so their false alarms are
                % slightly correlated and the count varies more than a binomial count.
                % The arrays are independent, so the variance between arrays measures it.
                p0 = sz.pfa_design(j);
                mu = counts(m, j) / nArrays;
                v = (squares(m, j) / nArrays - mu^2) * nArrays / max(nArrays - 1, 1);
                phi = max(1, v / (per * p0 * (1 - p0)));
                rows(end + 1, :) = {level, win(w).name, looks, dets{m}, p0, alphas(m, j), ...
                                    nArrays * per, phi}; %#ok<AGROW>
                k(end + 1, 1) = counts(m, j); %#ok<AGROW>
            end
        end
        fprintf('e01: detector code, %s, %d looks (%.0f s)\n', win(w).name, looks, toc(t0));
    end
end
P = cell2table(rows, 'VariableNames', {'level', 'window', 'looks', 'method', 'design_pfa', ...
                                       'alpha', 'trials', 'overdispersion'});
P.false_alarms = k;
% Intervals use the effective number of independent trials, trials / overdispersion.
P = cfardet.eval.checkRates(P, k ./ P.overdispersion, P.trials ./ P.overdispersion, ...
                            P.design_pfa);
writetable(P, fullfile(out, 'pfa_checks.csv'));

% 3. Pd against SNR
snrs = cfg.pd_snr_db.start:cfg.pd_snr_db.step:cfg.pd_snr_db.stop;
cases = struct('w', {1, 1, 2, 2, 2}, 'looks', {1, 1, 1, 1, 8}, 'sw', {0, 1, 0, 1, 0});
rows = {};
k = [];
p0 = [];
for c = 1:numel(cases)
    w = win(cases(c).w);
    looks = cases(c).looks;
    sw = cases(c).sw;
    for m = 1:numel(dets)
        a = alphaOf(dets{m}, 1e-4, w, looks);
        for s = snrs
            r = cfardet.sim.cellRatios(w.n, sz.pd_trials, methods=dets(m), looks=looks, ...
                                       halves=w.halves, snrDb=s, swerling=sw);
            rows(end + 1, :) = {w.name, looks, sw, dets{m}, 1e-4, s, sz.pd_trials}; %#ok<AGROW>
            k(end + 1, 1) = sum(r.(dets{m}) > a); %#ok<AGROW>
            p0(end + 1, 1) = pdOf(dets{m}, a, s, w, looks, sw); %#ok<AGROW>
        end
    end
    fprintf('e01: Pd, %s, %d looks, Swerling %d (%.0f s)\n', w.name, looks, sw, toc(t0));
end
D = cell2table(rows, 'VariableNames', {'window', 'looks', 'swerling', 'method', ...
                                       'design_pfa', 'snr_db', 'trials'});
D.detections = k;
D.theory = p0;
D = cfardet.eval.checkRates(D, k, D.trials, p0);
writetable(D, fullfile(out, 'pd_curves.csv'));

% 4. ROC of the 1-D window, Swerling 1
w1 = win(1);
pfas = logspace(cfg.roc_pfa.from_exponent, cfg.roc_pfa.to_exponent, cfg.roc_pfa.points);
noise = cfardet.sim.cellRatios(w1.n, 5 * sz.roc_trials);
rows = {};
for s = cfg.roc_snr_db
    tgt = cfardet.sim.cellRatios(w1.n, sz.roc_trials, snrDb=s, swerling=1);
    for m = 1:numel(dets)
        for p = pfas
            a = cfardet.theory.alphaFor(dets{m}, p, w1.n);
            kd = sum(tgt.(dets{m}) > a);
            [lo, hi] = cfardet.eval.clopperPearson(kd, sz.roc_trials);
            rows(end + 1, :) = {s, dets{m}, a, p, mean(noise.(dets{m}) > a), ...
                                5 * sz.roc_trials, cfardet.theory.pd(dets{m}, a, s, w1.n), ...
                                kd / sz.roc_trials, lo, hi, sz.roc_trials}; %#ok<AGROW>
        end
    end
end
names = {'snr_db', 'method', 'alpha', 'theory_pfa', 'measured_pfa', 'noise_trials', ...
         'theory_pd', 'measured_pd', 'pd_ci95_low', 'pd_ci95_high', 'target_trials'};
R = cell2table(rows, 'VariableNames', names);
writetable(R, fullfile(out, 'roc.csv'));
fprintf('e01: ROC (%.0f s)\n', toc(t0));

% 5. CFAR loss from theory, and Pd measured at the SNR that theory says gives 0.9
L = cfg.loss;
rows = {};
for n = [L.n_train 248]
    for m = 1:numel(dets)
        hv = [];
        if n == 248 && any(strcmp(dets{m}, {'go', 'so'}))
            hv = win(2).halves;
        end
        for sw = [0 1]
            rows(end + 1, :) = {n, 1, dets{m}, sw, ...
                                cfardet.theory.cfarLossDb(dets{m}, n, L.pfa, L.pd, 1, [], hv, ...
                                                          sw)}; %#ok<AGROW>
        end
    end
end
for m = 1:numel(dets)
    hv = [];
    if any(strcmp(dets{m}, {'go', 'so'}))
        hv = win(2).halves;
    end
    rows(end + 1, :) = {248, 8, dets{m}, 0, ...
                        cfardet.theory.cfarLossDb(dets{m}, 248, L.pfa, L.pd, 8, [], hv, ...
                                                  0)}; %#ok<AGROW>
end
Lt = cell2table(rows, 'VariableNames', {'n_train', 'looks', 'method', 'swerling', 'loss_db'});
writetable(Lt, fullfile(out, 'cfar_loss.csv'));

rows = {};
k = [];
for m = 1:numel(dets)
    a = cfardet.theory.alphaFor(dets{m}, L.pfa, w1.n);
    for sw = [0 1]
        s = cfardet.theory.requiredSnrDb(@(x) cfardet.theory.pd(dets{m}, a, x, w1.n, 1, [], ...
                                                                [], sw), L.pd);
        r = cfardet.sim.cellRatios(w1.n, sz.loss_check_trials, methods=dets(m), snrDb=s, ...
                                   swerling=sw);
        rows(end + 1, :) = {dets{m}, w1.n, sw, s, sz.loss_check_trials}; %#ok<AGROW>
        k(end + 1, 1) = sum(r.(dets{m}) > a); %#ok<AGROW>
    end
end
Lc = cell2table(rows, 'VariableNames', {'method', 'n_train', 'swerling', 'required_snr_db', ...
                                        'trials'});
Lc.detections = k;
Lc = cfardet.eval.checkRates(Lc, k, Lc.trials, L.pd + zeros(size(k)));
writetable(Lc, fullfile(out, 'cfar_loss_mc_check.csv'));
fprintf('e01: CFAR loss (%.0f s)\n', toc(t0));

% 6. Agreement with the design calculations (separate code for the same closed forms)
X = designAgreement(dets, win, L);
writetable(X, fullfile(out, 'design_agreement.csv'));

% Figures
drawPdCurves(D, dets, w1, out);
drawRoc(R, dets, cfg.roc_snr_db, out);
drawPfaChecks(P, dets, min(sz.pfa_design), out);
drawLoss(dets, cfg.loss_curve_n_train, L, out);

% Checks
fam = {P(strcmp(P.level, 'cells'), :), P(~strcmp(P.level, 'cells'), :), D, Lc};
names = {'Pfa on independent cells', 'Pfa of the detector code', 'Pd against SNR', ...
         'Pd at the SNR theory needs for 0.9'};
checks = cell(numel(fam) + 2, 5);
for i = 1:numel(fam)
    [ok, s] = cfardet.eval.familyPass(fam{i});
    checks(i, :) = {names{i}, ok, s.outside95, 'values outside 95 %', s.text};
end
alphaRows = strcmp(X.quantity_kind, 'alpha');
worstAlpha = max(X.relative_difference(alphaRows));
worstLoss = max(abs(X.difference(~alphaRows)));
rule = sprintf('%d threshold factors, largest relative difference below 1e-6', nnz(alphaRows));
checks(numel(fam) + 1, :) = {'Threshold factors match design', worstAlpha < 1e-6, ...
                             worstAlpha, 'relative', rule};
rule = sprintf('%d losses, largest difference below 0.01 dB', nnz(~alphaRows));
checks(numel(fam) + 2, :) = {'CFAR losses match design', worstLoss < 0.01, worstLoss, 'dB', rule};
result = cfardet.report.checkTable(checks, fullfile(out, 'checks.csv'));
fprintf('e01: done (%.0f s, seed %d)\n', toc(t0), cfg.seed);
end

% ------------------------------------------------------------------ local functions
function win = windows(det)
% The two windows of config/detectors.json, with their GO/SO half sizes.
g2 = det.two_d.guard;
t2 = det.two_d.train;
n2 = cfardet.detect.nTraining2d(g2, t2);
h2 = cfardet.detect.halves2d(g2, t2, 1);
win = struct('name', {'1d_N24', sprintf('2d_N%d', n2)}, ...
             'n', {2 * det.one_d.train, n2}, ...
             'halves', {[det.one_d.train det.one_d.train], [h2 h2]}, ...
             'guard', {det.one_d.guard, g2}, ...
             'train', {det.one_d.train, t2}, ...
             'is2d', {false, true});
win(1).name = sprintf('1d_N%d', win(1).n);
end

function a = alphaOf(method, p, w, looks)
if any(strcmp(method, {'go', 'so'}))
    a = cfardet.theory.alphaFor(method, p, w.n, looks, [], w.halves);
else
    a = cfardet.theory.alphaFor(method, p, w.n, looks);
end
end

function p = pdOf(method, a, snrDb, w, looks, sw)
if any(strcmp(method, {'go', 'so'}))
    p = cfardet.theory.pd(method, a, snrDb, w.n, looks, [], w.halves, sw);
else
    p = cfardet.theory.pd(method, a, snrDb, w.n, looks, [], [], sw);
end
end

function X = designAgreement(dets, win, L)
% Threshold factors and losses from +cfardet beside reports/design/design_table.csv.
file = fullfile(cfardet.repoRoot(), 'reports', 'design', 'design_table.csv');
if ~isfile(file)
    design_calculations();
end
T = readtable(file, 'TextType', 'string', 'Delimiter', ',');
rows = {};
for m = 1:numel(dets)
    up = upper(dets{m});
    rows(end + 1, :) = {'alpha', "1-D window", sprintf('alpha %s, 1 look', up), ...
                        alphaOf(dets{m}, L.pfa, win(1), 1)}; %#ok<AGROW>
    rows(end + 1, :) = {'loss', "1-D window", sprintf('CFAR loss %s', up), ...
                        lossOf(dets{m}, win(1), L)}; %#ok<AGROW>
    for looks = [1 8]
        quantity = sprintf('alpha %s, %d look%s', up, looks, plural(looks));
        rows(end + 1, :) = {'alpha', "2-D window", quantity, ...
                            alphaOf(dets{m}, L.pfa, win(2), looks)}; %#ok<AGROW>
    end
end
rows(end + 1, :) = {'loss', "2-D window", 'CFAR loss CA, 1 look', lossOf('ca', win(2), L)};
X = cell2table(rows, 'VariableNames', {'quantity_kind', 'section', 'quantity', 'package'});
X.design = NaN(height(X), 1);
for i = 1:height(X)
    sel = T.section == X.section(i) & T.quantity == string(X.quantity{i});
    if any(sel)
        X.design(i) = T.value(find(sel, 1));
    end
end
X.difference = X.package - X.design;
X.relative_difference = abs(X.difference) ./ abs(X.design);
end

function s = plural(n)
if n == 1
    s = '';
else
    s = 's';
end
end

function v = lossOf(method, w, L)
% Swerling 1 loss for one look, as in the design table.
if any(strcmp(method, {'go', 'so'}))
    v = cfardet.theory.cfarLossDb(method, w.n, L.pfa, L.pd, 1, [], w.halves, 1);
else
    v = cfardet.theory.cfarLossDb(method, w.n, L.pfa, L.pd, 1, [], [], 1);
end
end

function drawPdCurves(D, dets, w1, out)
S = cfardet.report.figureStyle();
fig = cfardet.report.newFigure(960, 400);
tl = tiledlayout(fig, 1, 2, 'TileSpacing', 'compact', 'Padding', 'compact');
sFine = 0:0.25:25;
for sw = [0 1]
    ax = nexttile(tl);
    hold(ax, 'on');
    plot(ax, sFine, arrayfun(@(x) cfardet.theory.pdIdeal(1e-4, x, 1, sw), sFine), '--', ...
         'Color', S.muted, 'LineWidth', 1.2, 'DisplayName', 'Known noise level');
    for m = 1:numel(dets)
        [c, mk, nm] = cfardet.report.detectorStyle(dets{m});
        a = alphaOf(dets{m}, 1e-4, w1, 1);
        plot(ax, sFine, arrayfun(@(x) pdOf(dets{m}, a, x, w1, 1, sw), sFine), 'Color', c, ...
             'HandleVisibility', 'off');
        sel = strcmp(D.window, w1.name) & D.looks == 1 & D.swerling == sw & ...
            strcmp(D.method, dets{m}) & mod(D.snr_db, 2) == 0;
        plot(ax, D.snr_db(sel), D.measured(sel), mk, 'Color', c, 'LineStyle', 'none', ...
             'MarkerSize', 6, 'DisplayName', nm);
    end
    xlim(ax, [0 25]);
    ylim(ax, [0 1]);
    xlabel(ax, 'SNR (dB)');
    ylabel(ax, 'Probability of detection');
    title(ax, sprintf('Swerling %d target', sw));
    cfardet.report.styleAxes(ax);
    if sw == 1
        legend(ax, 'Location', 'southeast', 'Box', 'off');
    end
end
txt = sprintf(['Gaussian noise, %d training cells, Pfa 1e-4: lines closed form, ' ...
               'markers Monte Carlo (%s trials per point)'], w1.n, ...
              cfardet.report.thousands(D.trials(1)));
title(tl, txt, 'FontSize', 11);
cfardet.report.saveFigure(fig, fullfile(out, 'pd_curves.png'));
close(fig);
end

function drawRoc(R, dets, snrs, out)
fig = cfardet.report.newFigure(1080, 380);
tl = tiledlayout(fig, 1, numel(snrs), 'TileSpacing', 'compact', 'Padding', 'compact');
for i = 1:numel(snrs)
    ax = nexttile(tl);
    hold(ax, 'on');
    for m = 1:numel(dets)
        [c, mk, nm] = cfardet.report.detectorStyle(dets{m});
        sel = R.snr_db == snrs(i) & strcmp(R.method, dets{m});
        x = R.theory_pfa(sel);
        plot(ax, x, R.theory_pd(sel), 'Color', c, 'HandleVisibility', 'off');
        idx = find(sel);
        idx = idx(1:2:end);
        plot(ax, max(R.measured_pfa(idx), 1e-7), R.measured_pd(idx), mk, 'Color', c, ...
             'LineStyle', 'none', 'MarkerSize', 5, 'DisplayName', nm);
    end
    ax.XScale = 'log';
    xlabel(ax, 'Probability of false alarm');
    ylabel(ax, 'Probability of detection');
    title(ax, sprintf('SNR %g dB, Swerling 1', snrs(i)));
    cfardet.report.styleAxes(ax);
    if i == numel(snrs)
        legend(ax, 'Location', 'southeast', 'Box', 'off');
    end
end
txt = sprintf(['ROC, 24 training cells: lines closed form, markers Monte Carlo ' ...
               '(%s noise and %s target trials)'], cfardet.report.thousands(R.noise_trials(1)), ...
              cfardet.report.thousands(R.target_trials(1)));
title(tl, txt, 'FontSize', 11);
cfardet.report.saveFigure(fig, fullfile(out, 'roc.png'));
close(fig);
end

function drawPfaChecks(P, dets, p, out)
S = cfardet.report.figureStyle();
sel = find(P.design_pfa == p);
fig = cfardet.report.newFigure(1080, 420);
ax = axes(fig);
hold(ax, 'on');
labels = cell(numel(sel), 1);
for i = 1:numel(sel)
    r = P(sel(i), :);
    [c, mk] = cfardet.report.detectorStyle(r.method{1});
    y = r.measured / p;
    errorbar(ax, i, y, y - r.ci95_low / p, r.ci95_high / p - y, mk, 'Color', c, ...
             'MarkerSize', 5, 'CapSize', 0, 'LineWidth', 1.2, 'HandleVisibility', 'off');
    labels{i} = sprintf('%s %s K%d', r.level{1}, strrep(r.window{1}, '_', ' '), r.looks);
end
yline(ax, 1, '--', 'Color', S.muted, 'LineWidth', 1, 'HandleVisibility', 'off');
for m = 1:numel(dets)
    [c, mk, nm] = cfardet.report.detectorStyle(dets{m});
    plot(ax, NaN, NaN, mk, 'Color', c, 'LineStyle', 'none', 'DisplayName', nm);
end
ax.XTick = 1:numel(sel);
ax.XTickLabel = labels;
ax.XTickLabelRotation = 90;
ax.TickLabelInterpreter = 'none';
xlim(ax, [0 numel(sel) + 1]);
ylabel(ax, sprintf('Measured over design Pfa (%g)', p));
title(ax, sprintf(['False-alarm rate at design %g with 95 %% intervals: independent cells, ' ...
                   'the detector code on profiles and maps'], p));
cfardet.report.styleAxes(ax);
ax.XGrid = 'off';                  % a grid line at every tick would hide the intervals
legend(ax, 'Location', 'northoutside', 'Orientation', 'horizontal', 'Box', 'off');
cfardet.report.saveFigure(fig, fullfile(out, 'pfa_checks.png'));
close(fig);
end

function drawLoss(dets, ns, L, out)
fig = cfardet.report.newFigure(640, 420);
ax = axes(fig);
hold(ax, 'on');
for m = 1:numel(dets)
    [c, mk, nm] = cfardet.report.detectorStyle(dets{m});
    v = arrayfun(@(n) cfardet.theory.cfarLossDb(dets{m}, n, L.pfa, L.pd, 1, [], [], 1), ns);
    plot(ax, ns, v, ['-' mk], 'Color', c, 'MarkerSize', 5, 'DisplayName', nm);
end
ax.XScale = 'log';
ax.XTick = [8 16 32 64 128 256];
xlabel(ax, 'Training cells N');
ylabel(ax, 'CFAR loss (dB)');
title(ax, sprintf('SNR lost against a known noise level (Pd %g, Pfa %g, Swerling 1)', L.pd, ...
                  L.pfa));
cfardet.report.styleAxes(ax);
legend(ax, 'Location', 'northeast', 'Box', 'off');
cfardet.report.saveFigure(fig, fullfile(out, 'cfar_loss.png'));
close(fig);
end
