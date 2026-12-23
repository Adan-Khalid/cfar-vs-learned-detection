function result = e03_edges_masking(mode)
%E03_EDGES_MASKING Where each CFAR detector breaks in 1-D: clutter edges, close targets, array ends.
%   result = e03_edges_masking('full') or e03_edges_masking('quick')
%   1. Clutter edge: Gaussian clutter (CNR 10 and 20 dB) from one range cell on. The
%      false-alarm rate of the cell under test at offsets -20 to +20 from the edge, and Pd
%      of a Swerling 1 target (SINR 20 dB over its own cell's mean background) there.
%   2. Close targets: 0 to 4 interfering targets of the same SNR in random training
%      cells, and two placed one on each side; Pd against SNR and the extra SNR needed.
%   3. Array ends: noise only; false-alarm rate in the first 16 cells for wrapped,
%      mirrored (reflect) and truncated windows.
%   Passes when (a) the false-alarm rate is the design rate wherever the whole window lies
%   on one side of the clutter edge, (b) Pd far from the edge and Pd without interferers
%   match the closed form, and (c) wrapped and truncated windows hold the design rate at
%   every cell near the array end. Each is a family check (cfardet.eval.familyPass).
%   Writes reports/e03_edges/ (reports/quick/e03_edges/ in quick mode).
if nargin < 1
    mode = 'full';
end
cfg = cfardet.settings('edges');
det = cfardet.settings('detectors');
sz = cfg.sizes.(mode);
out = cfardet.report.outDir(mode, 'e03_edges');
rng(cfg.seed, 'twister');
dets = det.methods;
g = det.one_d.guard;
t = det.one_d.train;
pfa = det.design_pfa;
edge = det.one_d.edge;
alpha = zeros(1, numel(dets));
for m = 1:numel(dets)
    alpha(m) = cfardet.theory.alphaFor(dets{m}, pfa, 2 * t);
end
t0 = tic;

% 1. Clutter edge
ce = cfg.clutter_edge;
offs = ce.offset_min:ce.offset_max;
cols = ce.edge_at + offs;
far = offs <= -(g + t + 1) | offs >= g + t;   % the whole window on one side of the edge
chunk = 5000;
rowsF = {};
kF = [];
rowsD = {};
kD = [];
for cnr = ce.cnr_db
    spec = cfardet.sim.sceneSpec(ce.length, clutter='k', clutterShape=Inf, cnrDb=cnr, ...
                                 region='range_edge', edgeAt=ce.edge_at);
    fa = zeros(numel(dets), numel(offs));
    for c0 = 1:chunk:sz.profiles
        b = min(chunk, sz.profiles - c0 + 1);
        P = cfardet.sim.makeScenes(spec, b);
        cells = false(size(P));
        cells(:, cols) = true;
        for m = 1:numel(dets)
            r = cfardet.detect.cfar1d(P, dets{m}, guard=g, train=t, pfa=pfa, edge=edge, ...
                                      cells=cells);
            fa(m, :) = fa(m, :) + sum(r.mask(:, cols), 1);
        end
    end
    for m = 1:numel(dets)
        for j = 1:numel(offs)
            rowsF(end + 1, :) = {cnr, dets{m}, offs(j), far(j), pfa}; %#ok<AGROW>
            kF(end + 1, 1) = fa(m, j); %#ok<AGROW>
        end
    end
    % A target in the cell under test at each offset, one per profile
    for j = 1:numel(offs)
        P = cfardet.sim.makeScenes(spec, sz.targets, cols(j) * ones(sz.targets, 1), ...
                                   ce.target_sinr_db, 1);
        cells = false(size(P));
        cells(:, cols(j)) = true;
        for m = 1:numel(dets)
            r = cfardet.detect.cfar1d(P, dets{m}, guard=g, train=t, pfa=pfa, edge=edge, ...
                                      cells=cells);
            rowsD(end + 1, :) = {cnr, dets{m}, offs(j), far(j), ce.target_sinr_db, ...
                                 cfardet.theory.pd(dets{m}, alpha(m), ce.target_sinr_db, ...
                                                   2 * t)}; %#ok<AGROW>
            kD(end + 1, 1) = sum(r.mask(:, cols(j))); %#ok<AGROW>
        end
    end
    fprintf('e03: clutter edge, CNR %g dB (%.0f s)\n', cnr, toc(t0));
end
EF = cell2table(rowsF, 'VariableNames', {'cnr_db', 'method', 'offset', ...
                                         'window_on_one_side', 'design_pfa'});
EF = cfardet.eval.rateTable(EF, kF, sz.profiles);
writetable(EF, fullfile(out, 'edge_pfa.csv'));
ED = cell2table(rowsD, 'VariableNames', {'cnr_db', 'method', 'offset', ...
                                         'window_on_one_side', 'sinr_db', 'theory_pd'});
ED = cfardet.eval.rateTable(ED, kD, sz.targets);
writetable(ED, fullfile(out, 'edge_pd.csv'));

% 2. Close targets (masking)
mk = cfg.masking;
cut = mk.cut;
trainOffs = [-(g + t):-(g + 1), (g + 1):(g + t)];
leftOffs = trainOffs(trainOffs < 0);
rightOffs = trainOffs(trainOffs > 0);
snrs = mk.snr_db.start:mk.snr_db.step:mk.snr_db.stop;
nT = sz.masking_trials;
spec = cfardet.sim.sceneSpec(mk.length);
rows = {};
kM = [];
for c = 1:numel(mk.cases)
    name = mk.cases{c};
    split = strcmp(name, '2 split');
    nInt = sscanf(name, '%d');
    for s = snrs
        if nInt == 0
            offsInt = zeros(nT, 0);
        elseif split
            offsInt = [reshape(leftOffs(randi(numel(leftOffs), nT, 1)), nT, 1), ...
                       reshape(rightOffs(randi(numel(rightOffs), nT, 1)), nT, 1)];
        else
            [~, order] = sort(rand(nT, numel(trainOffs)), 2);
            offsInt = reshape(trainOffs(order(:, 1:nInt)), nT, nInt);
        end
        tc = [cut * ones(nT, 1), cut + offsInt];
        P = cfardet.sim.makeScenes(spec, nT, tc, s, 1);
        cells = false(size(P));
        cells(:, cut) = true;
        for m = 1:numel(dets)
            r = cfardet.detect.cfar1d(P, dets{m}, guard=g, train=t, pfa=pfa, edge=edge, ...
                                      cells=cells);
            p0 = NaN;
            if nInt == 0
                p0 = cfardet.theory.pd(dets{m}, alpha(m), s, 2 * t);
            end
            rows(end + 1, :) = {name, dets{m}, s, p0}; %#ok<AGROW>
            kM(end + 1, 1) = sum(r.mask(:, cut)); %#ok<AGROW>
        end
    end
end
M = cell2table(rows, 'VariableNames', {'interferers', 'method', 'snr_db', 'theory_pd'});
M = cfardet.eval.rateTable(M, kM, nT);
writetable(M, fullfile(out, 'masking_pd.csv'));
rows = {};
for c = 1:numel(mk.cases)
    for m = 1:numel(dets)
        sel = strcmp(M.interferers, mk.cases{c}) & strcmp(M.method, dets{m});
        base = strcmp(M.interferers, '0') & strcmp(M.method, dets{m});
        s5 = cfardet.eval.requiredLevel(M.snr_db(sel), M.rate(sel), 0.5);
        s9 = cfardet.eval.requiredLevel(M.snr_db(sel), M.rate(sel), 0.9);
        b5 = cfardet.eval.requiredLevel(M.snr_db(base), M.rate(base), 0.5);
        b9 = cfardet.eval.requiredLevel(M.snr_db(base), M.rate(base), 0.9);
        rows(end + 1, :) = {mk.cases{c}, dets{m}, s5, s9, s5 - b5, s9 - b9}; %#ok<AGROW>
    end
end
MS = cell2table(rows, 'VariableNames', {'interferers', 'method', 'snr_pd_0_5_db', ...
                                        'snr_pd_0_9_db', 'loss_pd_0_5_db', 'loss_pd_0_9_db'});
writetable(MS, fullfile(out, 'masking_summary.csv'));
fprintf('e03: masking (%.0f s)\n', toc(t0));

% 3. Array ends (noise only)
ae = cfg.array_edges;
spec = cfardet.sim.sceneSpec(ae.length);
rows = {};
kA = [];
chunk = 10000;   % OS with truncated windows holds batch x 48 x 24 values
for e = 1:numel(ae.edges)
    fa = zeros(numel(dets), ae.cells);
    for c0 = 1:chunk:sz.profiles
        b = min(chunk, sz.profiles - c0 + 1);
        P = cfardet.sim.makeScenes(spec, b);
        for m = 1:numel(dets)
            r = cfardet.detect.cfar1d(P, dets{m}, guard=g, train=t, pfa=pfa, edge=ae.edges{e});
            % the first cells and the mirrored last cells, pooled
            fa(m, :) = fa(m, :) + sum(r.mask(:, 1:ae.cells), 1) + ...
                sum(r.mask(:, end:-1:end - ae.cells + 1), 1);
        end
    end
    for m = 1:numel(dets)
        for i = 1:ae.cells
            rows(end + 1, :) = {ae.edges{e}, dets{m}, i, pfa}; %#ok<AGROW>
            kA(end + 1, 1) = fa(m, i); %#ok<AGROW>
        end
    end
end
A = cell2table(rows, 'VariableNames', {'edge', 'method', 'cell_from_end', 'design_pfa'});
A = cfardet.eval.rateTable(A, kA, 2 * sz.profiles);
writetable(A, fullfile(out, 'array_ends.csv'));
fprintf('e03: array ends (%.0f s)\n', toc(t0));

% Figures
drawEdge(EF, ED, dets, pfa, max(ce.cnr_db), sz, out);
drawMasking(M, dets, out);
drawArrayEnds(A, dets, pfa, ae.edges, out);

% Checks
sel = EF.window_on_one_side;
F1 = cfardet.eval.checkRates(EF(sel, :), EF.count(sel), EF.trials(sel), EF.design_pfa(sel));
sel = ED.window_on_one_side;
F2 = cfardet.eval.checkRates(ED(sel, :), ED.count(sel), ED.trials(sel), ED.theory_pd(sel));
sel = strcmp(M.interferers, '0');
F3 = cfardet.eval.checkRates(M(sel, :), M.count(sel), M.trials(sel), M.theory_pd(sel));
sel = ~strcmp(A.edge, 'reflect');
F4 = cfardet.eval.checkRates(A(sel, :), A.count(sel), A.trials(sel), A.design_pfa(sel));
fams = {F1, F2, F3, F4};
names = {'Design Pfa away from the clutter edge', 'Pd away from the clutter edge', ...
         'Pd without interferers', 'Design Pfa near the array ends (wrap, truncate)'};
checks = cell(numel(fams), 5);
for i = 1:numel(fams)
    [ok, s] = cfardet.eval.familyPass(fams{i});
    checks(i, :) = {names{i}, ok, s.outside95, 'values outside 95 %', s.text};
end
result = cfardet.report.checkTable(checks, fullfile(out, 'checks.csv'));
fprintf('e03: done (%.0f s, seed %d)\n', toc(t0), cfg.seed);
end

% ------------------------------------------------------------------ figures
function drawEdge(EF, ED, dets, pfa, cnr, sz, out)
S = cfardet.report.figureStyle();
fig = cfardet.report.newFigure(1000, 420);
tl = tiledlayout(fig, 1, 2, 'TileSpacing', 'compact', 'Padding', 'compact');
axF = nexttile(tl);
axD = nexttile(tl);
hold(axF, 'on');
hold(axD, 'on');
floorRate = 0.5 / sz.profiles;
for m = 1:numel(dets)
    [c, mk, nm] = cfardet.report.detectorStyle(dets{m});
    sel = strcmp(EF.method, dets{m}) & EF.cnr_db == cnr;
    plot(axF, EF.offset(sel), max(EF.rate(sel), floorRate), ['-' mk], 'Color', c, ...
         'MarkerSize', 4, 'DisplayName', nm);
    sel = strcmp(ED.method, dets{m}) & ED.cnr_db == cnr;
    plot(axD, ED.offset(sel), ED.rate(sel), ['-' mk], 'Color', c, 'MarkerSize', 4, ...
         'DisplayName', nm);
end
yline(axF, pfa, '--', 'Color', S.muted, 'LineWidth', 1, 'HandleVisibility', 'off');
axF.YScale = 'log';
ylim(axF, [floorRate / 2, 1]);
ylabel(axF, 'False-alarm rate (bottom line: none observed)');
title(axF, sprintf('False alarms across a +%g dB clutter edge', cnr));
ylabel(axD, 'Probability of detection');
ylim(axD, [0 1]);
title(axD, sprintf('Swerling 1 target at SINR %g dB near the edge', ED.sinr_db(1)));
for ax = [axF axD]
    xline(ax, 0, '-', 'Color', S.muted, 'LineWidth', 0.8, 'HandleVisibility', 'off');
    xlabel(ax, 'Cell under test, cells from the edge (clutter at 0 and above)');
    cfardet.report.styleAxes(ax);
end
legend(axD, 'Location', 'east', 'Box', 'off');
txt = sprintf(['1-D profiles, 24 training cells, design Pfa %g (dashed): %s profiles ' ...
               'for false alarms, %s per offset for detection'], pfa, ...
              cfardet.report.thousands(sz.profiles), cfardet.report.thousands(sz.targets));
title(tl, txt, 'FontSize', 11);
cfardet.report.saveFigure(fig, fullfile(out, 'clutter_edge.png'));
close(fig);
end

function drawMasking(M, dets, out)
fig = cfardet.report.newFigure(1000, 400);
tl = tiledlayout(fig, 1, 2, 'TileSpacing', 'compact', 'Padding', 'compact');
cases = {'1', '2 split'};
titles = {'One interferer in the window', 'Two interferers, one on each side'};
for i = 1:2
    ax = nexttile(tl);
    hold(ax, 'on');
    for m = 1:numel(dets)
        [c, mk, nm] = cfardet.report.detectorStyle(dets{m});
        base = strcmp(M.interferers, '0') & strcmp(M.method, dets{m});
        plot(ax, M.snr_db(base), M.rate(base), ':', 'Color', c, 'HandleVisibility', 'off');
        sel = strcmp(M.interferers, cases{i}) & strcmp(M.method, dets{m});
        plot(ax, M.snr_db(sel), M.rate(sel), ['-' mk], 'Color', c, 'MarkerSize', 4, ...
             'DisplayName', nm);
    end
    ylim(ax, [0 1]);
    xlabel(ax, 'SNR of every target (dB)');
    ylabel(ax, 'Probability of detection');
    title(ax, titles{i});
    cfardet.report.styleAxes(ax);
end
legend(ax, 'Location', 'southeast', 'Box', 'off');
txt = sprintf('Masking by close targets (dotted: no interferer), %s trials per point', ...
              cfardet.report.thousands(M.trials(1)));
title(tl, txt, 'FontSize', 11);
cfardet.report.saveFigure(fig, fullfile(out, 'masking.png'));
close(fig);
end

function drawArrayEnds(A, dets, pfa, edges, out)
S = cfardet.report.figureStyle();
fig = cfardet.report.newFigure(1080, 380);
tl = tiledlayout(fig, 1, numel(edges), 'TileSpacing', 'compact', 'Padding', 'compact');
floorRate = 0.5 / A.trials(1);
for e = 1:numel(edges)
    ax = nexttile(tl);
    hold(ax, 'on');
    for m = 1:numel(dets)
        [c, mk, nm] = cfardet.report.detectorStyle(dets{m});
        sel = strcmp(A.edge, edges{e}) & strcmp(A.method, dets{m});
        plot(ax, A.cell_from_end(sel), max(A.rate(sel), floorRate), ['-' mk], 'Color', c, ...
             'MarkerSize', 4, 'DisplayName', nm);
    end
    yline(ax, pfa, '--', 'Color', S.muted, 'LineWidth', 1, 'HandleVisibility', 'off');
    ax.YScale = 'log';
    ylim(ax, [floorRate / 2, 1]);
    title(ax, sprintf('%s window', edges{e}));
    xlabel(ax, 'Cell from the end of the array');
    ylabel(ax, 'False-alarm rate (noise only)');
    cfardet.report.styleAxes(ax);
end
legend(ax, 'Location', 'northeast', 'Box', 'off');
txt = sprintf(['Array ends, noise only, design Pfa %g (dashed), %s cells per point; ' ...
               'bottom line: none observed'], pfa, cfardet.report.thousands(A.trials(1)));
title(tl, txt, 'FontSize', 11);
cfardet.report.saveFigure(fig, fullfile(out, 'array_ends.png'));
close(fig);
end
