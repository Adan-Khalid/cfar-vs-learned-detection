function result = e07_compare_sim(mode)
%E07_COMPARE_SIM CFAR detectors against the detector networks on simulated 2-D maps.
%
%   result = e07_compare_sim(mode) runs every condition of config/compare_sim.json (noise,
%   K and Weibull clutter of several shapes, texture shared along range, a clutter edge in
%   range and a clutter band in Doppler) on one-look 64 x 64 maps, with the 2-D window of
%   config/detectors.json and the networks named in compare_sim.json (trained by e06).
%   For each condition and detector:
%     false alarms  target-free maps, interior cells only (interior_margin cells from every
%                   border, so map edges do not enter): the rate with the threshold as
%                   designed (CFAR: design Pfa in Gaussian noise; network: its calibrated
%                   threshold), and the matched threshold that gives exactly the design Pfa
%                   on this condition's own clutter
%     detection     Swerling 1 targets at fixed cells outside each other's windows, at each
%                   SINR, scored with the matched threshold and with the designed one
%   Pass checks (known truth): in noise, every CFAR detector holds the design Pfa and
%   follows the closed-form Pd at every SINR (cfardet.eval.familyPass). The rest is
%   reported: these are the results the comparison measures.
%   The input-variant rule of config/compare_sim.json (docs/DECISIONS.md, D13) is applied to
%   the summary: input_variant_rule.csv per condition, input_variant_decision.csv.
%   Writes reports/e07_compare_sim/: compare_pfa.csv, compare_pd.csv, compare_summary.csv,
%   compare_edge_profile.csv, the two rule tables, three figures and checks.csv. Each
%   finished condition is kept in run/e07/ (and copied with cfardet.report.keepCopy), so a
%   stopped run continues.
if nargin < 1
    mode = 'full';
end
cs = cfardet.settings('compare_sim');
det = cfardet.settings('detectors');
out = cfardet.report.outDir(mode, 'e07_compare_sim');
runDir = fullfile(cfardet.repoRoot(), 'run', 'e07');
if ~isfolder(runDir)
    mkdir(runDir);
end
t0 = tic;

% Detectors: the CFAR family with its designed factors, then the networks
w = window2d(det);
methods = det.methods;
nets = loadNetworks(cs.networks);
names = [methods, cellfun(@(m) m.name, nets, 'UniformOutput', false)];
nDet = numel(names);
design = zeros(1, nDet);
for m = 1:numel(methods)
    design(m) = alphaOf(methods{m}, det.design_pfa, w);
end
for j = 1:numel(nets)
    design(numel(methods) + j) = nets{j}.threshold;
end
pfa = det.design_pfa;
shape = cs.map_shape;
interior = false(shape);
mg = cs.interior_margin;
interior(mg + 1:end - mg, mg + 1:end - mg) = true;
nInt = sum(interior(:));
[rowOfCell, ~] = find(interior);
nMaps = ceil(cs.cells_per_condition / nInt);
levels = cs.sinr_db.start:cs.sinr_db.step:cs.sinr_db.stop;
conds = cs.conditions;
if isstruct(conds)
    conds = num2cell(conds);
end

R = cell(numel(conds), 1);
for k = 1:numel(conds)
    c = conds{k};
    key = cfardet.report.partKey([jsonencode(c) jsonencode(cs) sprintf('%.10g,', design) ...
                                  strjoin(cellfun(@(m) m.key, nets, 'UniformOutput', false), ...
                                          ',')]);
    file = fullfile(runDir, sprintf('condition_%02d_%s.mat', k, key));
    if isfile(file)
        S = load(file, 'r');
        R{k} = S.r;
        fprintf('e07: %s already done\n', c.name);
        continue
    end
    rng(cs.seed + k, 'twister');
    spec = specFor(c, cs.defaults, shape);
    keep = ceil(4 * pfa * nMaps * nInt) + 100;
    top = -Inf(keep, nDet);
    r = struct('name', c.name, 'fa', zeros(1, nDet), 'faSq', zeros(1, nDet), ...
               'rowFa', zeros(shape(1), nDet), 'trials', nMaps * nInt, 'maps', nMaps);

    % False alarms on target-free maps
    for b0 = 1:50:nMaps
        b = min(50, nMaps - b0 + 1);
        P = cfardet.sim.makeScenes(spec, b);
        V = statistics(P, interior, methods, w, nets);       % (b * nInt) x nDet
        above = V > design;
        perMap = reshape(sum(reshape(above, nInt, b, nDet), 1), b, nDet);
        r.fa = r.fa + sum(perMap, 1);
        r.faSq = r.faSq + sum(perMap.^2, 1);
        rows = repmat(rowOfCell, b, 1);
        for d = 1:nDet
            r.rowFa(:, d) = r.rowFa(:, d) + accumarray(rows(above(:, d)), 1, [shape(1) 1]);
        end
        top = maxk([top; V], keep, 1);
    end
    nAbove = floor(pfa * r.trials);
    r.matched = top(nAbove + 1, :);          % exactly nAbove values lie above it

    % Detection against SINR
    tc = cs.target_cells;
    if isfield(c, 'target_cells')
        tc = c.target_cells;
    end
    nTgtMaps = floor(cs.targets_per_level / size(tc, 1));
    tmask = false(shape);
    tmask(sub2ind(shape, tc(:, 1), tc(:, 2))) = true;
    cells = repmat(reshape(tc, 1, [], 2), nTgtMaps, 1, 1);
    r.pdTrials = nTgtMaps * size(tc, 1);
    r.pdMatched = zeros(numel(levels), nDet);
    r.pdDesign = zeros(numel(levels), nDet);
    for i = 1:numel(levels)
        P = cfardet.sim.makeScenes(spec, nTgtMaps, cells, levels(i), cs.swerling);
        V = statistics(P, tmask, methods, w, nets);
        r.pdMatched(i, :) = sum(V > r.matched, 1);
        r.pdDesign(i, :) = sum(V > design, 1);
    end
    save(file, 'r');
    cfardet.report.keepCopy(file);
    R{k} = r;
    fprintf('e07: %s (%.0f s): %s\n', c.name, toc(t0), ...
            strjoin(arrayfun(@(d) sprintf('%s %.1e', names{d}, r.fa(d) / r.trials), 1:nDet, ...
                             'UniformOutput', false), '  '));
end

% Tables
[Tpfa, Tpd, Tsum, Tedge] = tables(R, conds, names, design, pfa, levels, shape, interior, ...
                                  rowOfCell);
writetable(Tpfa, fullfile(out, 'compare_pfa.csv'));
writetable(Tpd, fullfile(out, 'compare_pd.csv'));
writetable(Tsum, fullfile(out, 'compare_summary.csv'));
writetable(Tedge, fullfile(out, 'compare_edge_profile.csv'));

% The input-variant rule, fixed before this step first ran (docs/DECISIONS.md, D13)
[Tvar, Dvar] = variantRule(Tsum, cs.input_variant_rule);
writetable(Tvar, fullfile(out, 'input_variant_rule.csv'));
writetable(Dvar, fullfile(out, 'input_variant_decision.csv'));
fprintf('e07: %s\n', Dvar.text{1});

% Known-truth checks in noise
noise = find(cellfun(@(c) strcmp(c.clutter, 'none'), conds), 1);
rn = R{noise};
idx = 1:numel(methods);
phi = overdispersion(rn, idx, pfa, nInt);
F1 = table(names(idx).', 'VariableNames', {'detector'});
F1.overdispersion = phi.';
F1 = cfardet.eval.checkRates(F1, rn.fa(idx).' ./ phi.', rn.trials ./ phi.', pfa);
[ok1, s1] = cfardet.eval.familyPass(F1);
writetable(F1, fullfile(out, 'noise_pfa_check.csv'));
rows = {};
k = [];
p0 = [];
for m = idx
    for i = 1:numel(levels)
        rows(end + 1, :) = {names{m}, levels(i)}; %#ok<AGROW>
        k(end + 1, 1) = rn.pdDesign(i, m); %#ok<AGROW>
        p0(end + 1, 1) = pdOf(methods{m}, design(m), levels(i), w); %#ok<AGROW>
    end
end
F2 = cell2table(rows, 'VariableNames', {'detector', 'sinr_db'});
F2.theory_pd = p0;
F2 = cfardet.eval.checkRates(F2, k, rn.pdTrials + zeros(size(k)), p0);
[ok2, s2] = cfardet.eval.familyPass(F2);
writetable(F2, fullfile(out, 'noise_pd_check.csv'));

drawDrift(Tsum, conds, names, out);
drawMatched(Tsum, conds, names, levels(end), out);
drawEdge(Tedge, names, pfa, out);

checks = {
          'CFAR Pfa in noise equals the design', ok1, s1.outside95, 'values outside 95 %', ...
          s1.text
          'CFAR Pd in noise follows theory', ok2, s2.outside95, 'values outside 95 %', s2.text
          'Networks compared', numel(nets) == numel(cs.networks), numel(nets), 'networks', ...
          sprintf('of %d named in config/compare_sim.json (trained by e06)', ...
                  numel(cs.networks))
          'Input-variant rule applied', height(Tvar) == numel(conds), ...
          Dvar.variant_needs_less(1), 'conditions', Dvar.text{1}
         };
result = cfardet.report.checkTable(checks, fullfile(out, 'checks.csv'));
fprintf('e07: done (%.0f s, seed %d)\n', toc(t0), cs.seed);
end

% ------------------------------------------------------------------ local functions
function [T, D] = variantRule(S, rule)
% The variant is kept only if it needs less SINR for Pd 0.9 at a matched false-alarm rate
% than the reference in more than half of the conditions, and its worst false-alarm rate
% as designed is no higher. Pd 0.9 not reached by the top SINR counts as needing more.
conds = unique(S.condition, 'stable');
n = numel(conds);
sinr = zeros(n, 2);
pfa = zeros(n, 2);
names = {rule.reference, rule.variant};
for i = 1:n
    for j = 1:2
        r = find(strcmp(S.condition, conds{i}) & strcmp(S.detector, names{j}));
        if numel(r) ~= 1
            error('e07:rule', 'no single row for %s in %s', names{j}, conds{i});
        end
        sinr(i, j) = S.sinr_pd90_matched_db(r);
        pfa(i, j) = S.pfa_as_designed(r);
    end
end
reach = sinr;
reach(isnan(reach)) = Inf;
less = reach(:, 2) < reach(:, 1);
T = table(conds, sinr(:, 1), sinr(:, 2), less, pfa(:, 1), pfa(:, 2), 'VariableNames', ...
          {'condition', 'reference_sinr_pd90_matched_db', 'variant_sinr_pd90_matched_db', ...
           'variant_needs_less', 'reference_pfa_as_designed', 'variant_pfa_as_designed'});
worst = max(pfa, [], 1);
kept = sum(less) > n / 2 && worst(2) <= worst(1);
network = rule.reference;
verdict = 'not kept';
if kept
    network = rule.variant;
    verdict = 'kept';
end
txt = sprintf(['%s %s: less SINR in %d of %d conditions (more than %d needed), worst ' ...
               'false-alarm rate as designed %.3g against %.3g for %s'], rule.variant, ...
              verdict, sum(less), n, floor(n / 2), worst(2), worst(1), rule.reference);
D = table({rule.reference}, {rule.variant}, n, sum(less), worst(1), worst(2), kept, ...
          {network}, {txt}, 'VariableNames', {'reference', 'variant', 'conditions', ...
                                              'variant_needs_less', ...
                                              'reference_worst_pfa_as_designed', ...
                                              'variant_worst_pfa_as_designed', 'kept', ...
                                              'network', 'text'});
end

function w = window2d(det)
w.guard = det.two_d.guard;
w.train = det.two_d.train;
w.split = 1;
if strcmp(det.two_d.go_so_split, 'doppler')
    w.split = 2;
end
w.n = cfardet.detect.nTraining2d(w.guard, w.train);
h = cfardet.detect.halves2d(w.guard, w.train, w.split);
w.halves = [h h];
w.rankFraction = det.two_d.os_rank_fraction;
end

function a = alphaOf(method, p, w)
if any(strcmp(method, {'go', 'so'}))
    a = cfardet.theory.alphaFor(method, p, w.n, 1, [], w.halves);
elseif strcmp(method, 'os')
    a = cfardet.theory.alphaFor(method, p, w.n, 1, ...
                                cfardet.theory.defaultRank(w.n, w.rankFraction));
else
    a = cfardet.theory.alphaFor(method, p, w.n, 1);
end
end

function p = pdOf(method, a, snrDb, w)
% Closed-form Pd of one Swerling 1 target in noise (one look).
if any(strcmp(method, {'go', 'so'}))
    p = cfardet.theory.pd(method, a, snrDb, w.n, 1, [], w.halves, 1);
elseif strcmp(method, 'os')
    p = cfardet.theory.pd(method, a, snrDb, w.n, 1, ...
                          cfardet.theory.defaultRank(w.n, w.rankFraction), [], 1);
else
    p = cfardet.theory.pd(method, a, snrDb, w.n, 1, [], [], 1);
end
end

function nets = loadNetworks(list)
% The trained networks named in the settings (models/<name>.mat, written by e06).
nets = {};
for i = 1:numel(list)
    file = fullfile(cfardet.repoRoot(), 'models', [list{i} '.mat']);
    if isfile(file)
        S = load(file, 'model');
        nets{end + 1} = S.model; %#ok<AGROW>
    else
        fprintf('e07: %s not trained, left out\n', list{i});
    end
end
end

function spec = specFor(c, defaults, shape)
% Scene settings of one condition, the defaults filled in.
f = fieldnames(defaults);
for i = 1:numel(f)
    if ~isfield(c, f{i})
        c.(f{i}) = defaults.(f{i});
    end
end
sh = Inf;
if isfield(c, 'shape')
    sh = c.shape;
    if ischar(sh) || isstring(sh)
        sh = str2double(sh);
    end
end
edgeAt = 1;
if isfield(c, 'edge_at')
    edgeAt = c.edge_at;
end
band = [1 0];
if isfield(c, 'band')
    band = c.band;
end
spec = cfardet.sim.sceneSpec(shape, clutter=c.clutter, clutterShape=sh, cnrDb=c.cnr_db, ...
                             correlation=c.correlation, region=c.region, edgeAt=edgeAt, ...
                             band=band);
end

function V = statistics(P, cells, methods, w, nets)
% Statistic of every detector at the chosen cells of every map: CFAR ratio of power to the
% background estimate (alpha 1), or the network's logit. One row per (cell, map), maps
% stacked one after the other; one column per detector.
b = size(P, 1);
nc = sum(cells(:));
V = zeros(nc * b, numel(methods) + numel(nets));
for i = 1:b
    x = double(reshape(P(i, :, :), size(P, 2), size(P, 3)));
    rows = (i - 1) * nc + (1:nc);
    for m = 1:numel(methods)
        r = cfardet.detect.cfar2d(x, methods{m}, guard=w.guard, train=w.train, ...
                                  edge={'wrap', 'wrap'}, splitAxis=w.split, alpha=1, ...
                                  rankFraction=w.rankFraction, cells=cells);
        V(rows, m) = r.ratio(cells);
    end
end
for j = 1:numel(nets)
    Z = cfardet.learn.scoreMaps(nets{j}.net, P, nets{j}.config.model.input);
    Z = reshape(Z, b, []);
    Z = Z(:, cells(:)).';
    V(:, numel(methods) + j) = double(Z(:));
end
end

function phi = overdispersion(r, idx, p0, nInt)
% Variance of the per-map counts over the binomial variance (at least 1): neighbouring
% cells share training cells, so their false alarms are slightly correlated.
mu = r.fa(idx) / r.maps;
v = (r.faSq(idx) / r.maps - mu.^2) * r.maps / max(r.maps - 1, 1);
phi = max(1, v / (nInt * p0 * (1 - p0)));
end

function [Tpfa, Tpd, Tsum, Tedge] = tables(R, conds, names, design, pfa, levels, shape, ...
                                           interior, rowOfCell)
nDet = numel(names);
a = {};
ka = [];
na = [];
b = {};
kb = [];
nb = [];
s = {};
e = {};
ke = [];
ne = [];
for k = 1:numel(R)
    r = R{k};
    c = conds{k};
    for d = 1:nDet
        a(end + 1, :) = {c.name, names{d}, design(d), r.matched(d), pfa}; %#ok<AGROW>
        ka(end + 1, 1) = r.fa(d); %#ok<AGROW>
        na(end + 1, 1) = r.trials; %#ok<AGROW>
        for i = 1:numel(levels)
            b(end + 1, :) = {c.name, names{d}, levels(i), ...
                             r.pdDesign(i, d) / r.pdTrials}; %#ok<AGROW>
            kb(end + 1, 1) = r.pdMatched(i, d); %#ok<AGROW>
            nb(end + 1, 1) = r.pdTrials; %#ok<AGROW>
        end
        curve = r.pdMatched(:, d) / r.pdTrials;
        curveD = r.pdDesign(:, d) / r.pdTrials;
        s(end + 1, :) = {c.name, names{d}, r.fa(d) / r.trials, r.fa(d) / r.trials / pfa, ...
                         cfardet.eval.requiredLevel(levels, curve, 0.5), ...
                         cfardet.eval.requiredLevel(levels, curve, 0.9), ...
                         cfardet.eval.requiredLevel(levels, curveD, 0.9)}; %#ok<AGROW>
        if isfield(c, 'region') && strcmp(c.region, 'range_edge')
            perRow = accumarray(rowOfCell, 1, [shape(1) 1]);
            for row = find(perRow > 0).'
                e(end + 1, :) = {c.name, names{d}, row, row - c.edge_at}; %#ok<AGROW>
                ke(end + 1, 1) = r.rowFa(row, d); %#ok<AGROW>
                ne(end + 1, 1) = r.maps * perRow(row); %#ok<AGROW>
            end
        end
    end
end
Tpfa = cell2table(a, 'VariableNames', {'condition', 'detector', 'design_threshold', ...
                                       'matched_threshold', 'design_pfa'});
Tpfa = cfardet.eval.rateTable(Tpfa, ka, na);
Tpd = cell2table(b, 'VariableNames', {'condition', 'detector', 'sinr_db', 'pd_as_designed'});
Tpd = cfardet.eval.rateTable(Tpd, kb, nb);
Tsum = cell2table(s, 'VariableNames', {'condition', 'detector', 'pfa_as_designed', ...
                                       'pfa_ratio', 'sinr_pd50_matched_db', ...
                                       'sinr_pd90_matched_db', 'sinr_pd90_as_designed_db'});
if isempty(e)
    e = cell(0, 4);
end
Tedge = cell2table(e, 'VariableNames', {'condition', 'detector', 'range_cell', ...
                                        'offset_from_edge'});
Tedge = cfardet.eval.rateTable(Tedge, ke, ne);
if ~any(interior(:))
    error('e07:interior', 'no interior cells');
end
end

function drawDrift(T, conds, names, out)
% False-alarm rate with the designed thresholds against the clutter shape.
S = cfardet.report.figureStyle();
fig = cfardet.report.newFigure(1000, 420);
tl = tiledlayout(fig, 1, 2, 'TileSpacing', 'compact', 'Padding', 'compact');
kinds = {'k', 'weibull'};
titles = {'K-distributed clutter, texture independent per cell', 'Weibull clutter'};
xl = {'K shape \nu (spikier to the left)', 'Weibull shape c (spikier to the left)'};
for p = 1:2
    ax = nexttile(tl);
    hold(ax, 'on');
    sel = cellfun(@(c) strcmp(c.clutter, kinds{p}) && isnumeric(c.shape) && ...
                  ~isfield(c, 'region') && ~isfield(c, 'correlation'), conds);
    cs = conds(sel);
    x = cellfun(@(c) c.shape, cs);
    [x, order] = sort(x);
    cs = cs(order);
    for d = 1:numel(names)
        [col, mk, nm] = cfardet.report.detectorStyle(names{d});
        y = arrayfun(@(i) T.pfa_ratio(strcmp(T.condition, cs{i}.name) & ...
                                      strcmp(T.detector, names{d})), 1:numel(cs));
        plot(ax, x, max(y, 1e-3), ['-' mk], 'Color', col, 'MarkerSize', 5, 'DisplayName', nm);
    end
    yline(ax, 1, '--', 'Color', S.muted, 'LineWidth', 1, 'HandleVisibility', 'off');
    ax.YScale = 'log';
    if p == 1
        ax.XScale = 'log';
    end
    xlabel(ax, xl{p});
    ylabel(ax, 'False-alarm rate / design rate (bottom line: none observed)');
    title(ax, titles{p});
    cfardet.report.styleAxes(ax);
end
legend(ax, 'Location', 'northeast', 'Box', 'off');
title(tl, ['One-look 64 x 64 maps, thresholds as designed (CFAR: Pfa 1e-4 in Gaussian ' ...
           'noise; networks: calibrated threshold), CNR 20 dB'], 'FontSize', 11);
cfardet.report.saveFigure(fig, fullfile(out, 'compare_pfa_drift.png'));
close(fig);
end

function drawMatched(T, conds, names, top, out)
% SINR each detector needs for Pd 0.9 when every threshold gives the same false-alarm rate.
cn = cellfun(@(c) c.name, conds, 'UniformOutput', false);
Y = NaN(numel(cn), numel(names));
for i = 1:numel(cn)
    for d = 1:numel(names)
        Y(i, d) = T.sinr_pd90_matched_db(strcmp(T.condition, cn{i}) & ...
                                         strcmp(T.detector, names{d}));
    end
end
fig = cfardet.report.newFigure(1200, 460);
ax = axes(fig);
bh = bar(ax, Y, 'grouped', 'EdgeColor', 'none');
for d = 1:numel(names)
    [col, ~, nm] = cfardet.report.detectorStyle(names{d});
    bh(d).FaceColor = col;
    bh(d).DisplayName = nm;
end
ax.XTick = 1:numel(cn);
ax.XTickLabel = cn;
ax.XTickLabelRotation = 30;
ax.TickLabelInterpreter = 'none';
ylabel(ax, 'SINR for Pd 0.9 (dB)');
title(ax, sprintf(['Detection at a matched false-alarm rate of 1e-4 (threshold set on ' ...
                   'each condition''s own clutter), Swerling 1; no bar: Pd 0.9 not ' ...
                   'reached by %g dB'], top));
cfardet.report.styleAxes(ax);
legend(ax, 'Location', 'northoutside', 'Orientation', 'horizontal', 'Box', 'off');
cfardet.report.saveFigure(fig, fullfile(out, 'compare_matched_sinr.png'));
close(fig);
end

function drawEdge(T, names, pfa, out)
% False-alarm rate per range cell across the clutter edge.
if isempty(T)
    return
end
S = cfardet.report.figureStyle();
fig = cfardet.report.newFigure(900, 420);
ax = axes(fig);
hold(ax, 'on');
for d = 1:numel(names)
    sel = strcmp(T.detector, names{d});
    [col, mk, nm] = cfardet.report.detectorStyle(names{d});
    plot(ax, T.offset_from_edge(sel), max(T.rate(sel), 1e-7), ['-' mk], 'Color', col, ...
         'MarkerSize', 4, 'DisplayName', nm);
end
yline(ax, pfa, '--', 'Color', S.muted, 'LineWidth', 1, 'HandleVisibility', 'off');
xline(ax, 0, ':', 'Color', S.muted, 'HandleVisibility', 'off');
ax.YScale = 'log';
xlabel(ax, 'Range cells from the clutter edge (clutter at 0 and beyond)');
ylabel(ax, 'False-alarm rate as designed (bottom line: none observed)');
title(ax, 'Clutter edge in range: Gaussian clutter 20 dB above noise');
cfardet.report.styleAxes(ax);
legend(ax, 'Location', 'northwest', 'Box', 'off');
cfardet.report.saveFigure(fig, fullfile(out, 'compare_edge_profile.png'));
close(fig);
end
