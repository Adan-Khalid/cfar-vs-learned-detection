function result = e04_clutter_drift(mode)
%E04_CLUTTER_DRIFT False-alarm drift and matched-rate detection in K and Weibull clutter (1-D).
%   result = e04_clutter_drift('full') or e04_clutter_drift('quick')
%   Profiles of 256 cells fully in clutter (CNR 20 dB, noise included), 24 training cells,
%   wrapped windows. For every clutter condition and detector:
%     as designed  the threshold factor from Gaussian theory for the design rate 1e-4,
%                  and the false-alarm rate it gives in this clutter;
%     matched      the threshold factor set on this condition's own target-free cells so
%                  that the measured rate is 1e-4 (knowledge a radar does not have), then
%                  Pd of Swerling 1 targets against SCNR and the SCNR needed for Pd 0.5
%                  and 0.9, at the matched and at the designed factor.
%   Passes when, in Gaussian clutter, every detector holds the design rate (family check,
%   cfardet.eval.familyPass).
%   Writes reports/e04_drift/ (reports/quick/e04_drift/ in quick mode): drift.csv,
%   matched_pd.csv, matched_summary.csv, checks.csv, drift.png and matched_scnr.png.
if nargin < 1
    mode = 'full';
end
cfg = cfardet.settings('clutter');
det = cfardet.settings('detectors');
sz = cfg.sizes.(mode);
out = cfardet.report.outDir(mode, 'e04_drift');
rng(cfg.seed + 1, 'twister');
dets = det.methods;
g = det.one_d.guard;
t = det.one_d.train;
pfa = det.design_pfa;
len = cfg.profile_length;
nProf = ceil(sz.cells_per_condition / len);
n = nProf * len;
chunk = 2000;
keep = floor(4 * pfa * n) + 100;
scnrs = cfg.scnr_db.start:cfg.scnr_db.step:cfg.scnr_db.stop;
tgtCells = (cfg.target_spacing / 2 + 1):cfg.target_spacing:len;   % windows do not overlap
designAlpha = zeros(1, numel(dets));
for m = 1:numel(dets)
    designAlpha(m) = cfardet.theory.alphaFor(dets{m}, pfa, 2 * t);
end
conds = conditions(cfg);
t0 = tic;
drift = {};
kDrift = [];
pdRows = {};
kPd = [];
summary = {};
for j = 1:numel(conds)
    cnd = conds(j);
    spec = cfardet.sim.sceneSpec(len, clutter=cnd.clutter, clutterShape=cnd.shape, ...
                                 cnrDb=cfg.cnr_db, correlation=cnd.texture);
    fa = zeros(1, numel(dets));
    top = cell(1, numel(dets));
    for c0 = 1:chunk:nProf
        b = min(chunk, nProf - c0 + 1);
        P = cfardet.sim.makeScenes(spec, b);
        for m = 1:numel(dets)
            r = cfardet.detect.cfar1d(P, dets{m}, guard=g, train=t, edge='wrap', alpha=1);
            v = r.ratio(:);
            fa(m) = fa(m) + sum(v > designAlpha(m));
            top{m} = maxk([top{m}; maxk(v, keep)], keep);
        end
    end
    matched = zeros(1, numel(dets));
    nAbove = floor(pfa * n);
    for m = 1:numel(dets)
        tv = sort(top{m}, 'descend');
        matched(m) = tv(nAbove + 1);      % exactly nAbove target-free cells lie above it
        drift(end + 1, :) = {cnd.name, cnd.clutter, cnd.shape, cnd.texture, dets{m}, pfa, ...
                             designAlpha(m), matched(m)}; %#ok<AGROW>
        kDrift(end + 1, 1) = fa(m); %#ok<AGROW>
    end
    % Pd at the matched and at the designed threshold factor
    curves = zeros(numel(dets), numel(scnrs));
    curvesDesign = zeros(numel(dets), numel(scnrs));
    nt = sz.target_profiles * numel(tgtCells);
    for i = 1:numel(scnrs)
        tc = repmat(tgtCells, sz.target_profiles, 1);
        P = cfardet.sim.makeScenes(spec, sz.target_profiles, tc, scnrs(i), 1);
        cells = false(size(P));
        cells(:, tgtCells) = true;
        for m = 1:numel(dets)
            r = cfardet.detect.cfar1d(P, dets{m}, guard=g, train=t, edge='wrap', alpha=1, ...
                                      cells=cells);
            ratio = r.ratio(:, tgtCells);
            k = sum(ratio(:) > matched(m));
            curves(m, i) = k / nt;
            curvesDesign(m, i) = sum(ratio(:) > designAlpha(m)) / nt;
            pdRows(end + 1, :) = {cnd.name, dets{m}, scnrs(i), curvesDesign(m, i)}; %#ok<AGROW>
            kPd(end + 1, 1) = k; %#ok<AGROW>
        end
    end
    for m = 1:numel(dets)
        summary(end + 1, :) = {cnd.name, dets{m}, fa(m) / n, fa(m) / n / pfa, ...
                               cfardet.eval.requiredLevel(scnrs, curves(m, :), 0.5), ...
                               cfardet.eval.requiredLevel(scnrs, curves(m, :), 0.9), ...
                               cfardet.eval.requiredLevel(scnrs, curvesDesign(m, :), 0.5), ...
                               cfardet.eval.requiredLevel(scnrs, curvesDesign(m, :), ...
                                                          0.9)}; %#ok<AGROW>
    end
    pairs = [dets; num2cell(fa / n)];
    fprintf('e04: %-28s %s (%.0f s)\n', cnd.name, sprintf('%s %.2e  ', pairs{:}), toc(t0));
end
D = cell2table(drift, 'VariableNames', {'condition', 'clutter', 'shape', 'texture', ...
                                        'method', 'design_pfa', 'design_alpha', 'matched_alpha'});
D = cfardet.eval.rateTable(D, kDrift, n);
writetable(D, fullfile(out, 'drift.csv'));
Pd = cell2table(pdRows, 'VariableNames', {'condition', 'method', 'scnr_db', 'pd_design'});
Pd = cfardet.eval.rateTable(Pd, kPd, sz.target_profiles * numel(tgtCells));
writetable(Pd, fullfile(out, 'matched_pd.csv'));
names = {'condition', 'method', 'measured_pfa_as_designed', 'pfa_ratio_to_design', ...
         'scnr_pd_0_5_matched_db', 'scnr_pd_0_9_matched_db', 'scnr_pd_0_5_as_designed_db', ...
         'scnr_pd_0_9_as_designed_db'};
S = cell2table(summary, 'VariableNames', names);
writetable(S, fullfile(out, 'matched_summary.csv'));

drawDrift(D, dets, cfg, pfa, n, out);
drawMatched(S, dets, conds, out);

gauss = strcmp(D.condition, 'gaussian');
F = cfardet.eval.checkRates(D(gauss, :), D.count(gauss), D.trials(gauss), D.design_pfa(gauss));
[ok, s] = cfardet.eval.familyPass(F);
[worst, w] = max(D.rate / pfa);
checks = {
          'Design Pfa held in Gaussian clutter', ok, s.outside95, 'values outside 95 %', ...
          s.text
          'Largest false-alarm rise in clutter (reported)', true, worst, 'times design', ...
          sprintf('%s in %s', D.method{w}, D.condition{w})
         };
result = cfardet.report.checkTable(checks, fullfile(out, 'checks.csv'));
fprintf('e04: done (%.0f s, seed %d)\n', toc(t0), cfg.seed + 1);
end

% ------------------------------------------------------------------ local functions
function conds = conditions(cfg)
% Gaussian clutter, K clutter for each shape and texture correlation, Weibull for each shape.
conds = struct('name', 'gaussian', 'clutter', 'k', 'shape', Inf, 'texture', 'independent');
for nu = cfg.k_shape
    for i = 1:numel(cfg.k_texture)
        name = sprintf('K nu=%g %s', nu, cfg.k_texture{i});
        conds(end + 1) = struct('name', name, 'clutter', 'k', 'shape', nu, ...
                                'texture', cfg.k_texture{i}); %#ok<AGROW>
    end
end
for c = cfg.weibull_shape
    conds(end + 1) = struct('name', sprintf('Weibull c=%g', c), 'clutter', 'weibull', ...
                            'shape', c, 'texture', 'independent'); %#ok<AGROW>
end
end

function drawDrift(D, dets, cfg, pfa, n, out)
S = cfardet.report.figureStyle();
fig = cfardet.report.newFigure(1000, 420);
tl = tiledlayout(fig, 1, 2, 'TileSpacing', 'compact', 'Padding', 'compact');
axK = nexttile(tl);
axW = nexttile(tl);
hold(axK, 'on');
hold(axW, 'on');
gaussX = 200;    % where the Gaussian case is drawn on the K axis
for m = 1:numel(dets)
    [c, mk, nm] = cfardet.report.detectorStyle(dets{m});
    x = [cfg.k_shape gaussX];
    names = [arrayfun(@(nu) sprintf('K nu=%g independent', nu), cfg.k_shape, ...
                      'UniformOutput', false), {'gaussian'}];
    [y, lo, hi] = pick(D, names, dets{m});
    band(axK, x, lo, hi, c);
    plot(axK, x, y, ['-' mk], 'Color', c, 'MarkerSize', 5, 'DisplayName', nm);
    x = cfg.weibull_shape;
    names = arrayfun(@(cc) sprintf('Weibull c=%g', cc), x, 'UniformOutput', false);
    [y, lo, hi] = pick(D, names, dets{m});
    band(axW, x, lo, hi, c);
    plot(axW, x, y, ['-' mk], 'Color', c, 'MarkerSize', 5, 'DisplayName', nm);
end
for ax = [axK axW]
    yline(ax, pfa, '--', 'Color', S.muted, 'LineWidth', 1, 'HandleVisibility', 'off');
    ax.YScale = 'log';
    ylabel(ax, 'Measured false-alarm rate');
    cfardet.report.styleAxes(ax);
end
axK.XScale = 'log';
axK.XTick = [cfg.k_shape gaussX];
axK.XTickLabel = [arrayfun(@(v) sprintf('%g', v), cfg.k_shape, 'UniformOutput', false), ...
                  {'Gauss.'}];
xlabel(axK, 'K shape \nu (spikier to the left)');
xlabel(axW, 'Weibull shape c (spikier to the left)');
title(axK, 'K-distributed clutter, texture independent per cell');
title(axW, 'Weibull clutter');
legend(axW, 'Location', 'northeast', 'Box', 'off');
txt = sprintf(['Thresholds designed for Pfa %g in Gaussian noise (dashed), 24 training ' ...
               'cells, CNR %g dB, %s cells per condition (shaded: 95 %% interval)'], ...
              pfa, cfg.cnr_db, cfardet.report.thousands(n));
title(tl, txt, 'FontSize', 11);
cfardet.report.saveFigure(fig, fullfile(out, 'drift.png'));
close(fig);
end

function [y, lo, hi] = pick(D, names, method)
y = zeros(1, numel(names));
lo = y;
hi = y;
for i = 1:numel(names)
    r = find(strcmp(D.condition, names{i}) & strcmp(D.method, method), 1);
    y(i) = D.rate(r);
    lo(i) = D.ci95_low(r);
    hi(i) = D.ci95_high(r);
end
end

function band(ax, x, lo, hi, c)
lo = max(lo, 1e-8);
patch(ax, [x fliplr(x)], [lo fliplr(hi)], c, 'FaceAlpha', 0.15, 'EdgeColor', 'none', ...
      'HandleVisibility', 'off');
end

function drawMatched(S, dets, conds, out)
names = {conds.name};
Y = NaN(numel(names), numel(dets));
for i = 1:numel(names)
    for m = 1:numel(dets)
        r = find(strcmp(S.condition, names{i}) & strcmp(S.method, dets{m}), 1);
        Y(i, m) = S.scnr_pd_0_9_matched_db(r);
    end
end
fig = cfardet.report.newFigure(1100, 440);
ax = axes(fig);
b = bar(ax, Y, 'grouped', 'EdgeColor', 'none');
for m = 1:numel(dets)
    [c, ~, nm] = cfardet.report.detectorStyle(dets{m});
    b(m).FaceColor = c;
    b(m).DisplayName = nm;
end
ax.XTick = 1:numel(names);
ax.XTickLabel = names;
ax.XTickLabelRotation = 30;
ax.TickLabelInterpreter = 'none';
ylabel(ax, 'SCNR for Pd 0.9 (dB)');
title(ax, ['Detection at a matched false-alarm rate of 1e-4 (threshold set on each ' ...
           'condition''s own clutter), Swerling 1']);
cfardet.report.styleAxes(ax);
legend(ax, 'Location', 'northoutside', 'Orientation', 'horizontal', 'Box', 'off');
cfardet.report.saveFigure(fig, fullfile(out, 'matched_scnr.png'));
close(fig);
end
