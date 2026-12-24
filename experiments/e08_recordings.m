function result = e08_recordings(mode)
%E08_RECORDINGS Every detector on the measured recordings, scored against the labels.
%
%   result = e08_recordings(mode) runs the CFAR family (2-D window of
%   config/detectors.json, 8 looks, range edges truncated, Doppler wrapping), the radar-chip
%   style detector (cfardet.detect.chipCaso) and the measured-format networks of
%   config/learned.json on the tuning recordings (every tuning_frame_step-th frame) and the
%   test recordings (every frame), then scores them.
%   Per frame: the 8-channel power map; candidate cells are the local maxima from 1 to
%   27.6 m, and every detector decides on the same candidates. Each candidate gets one
%   statistic per detector, scaled so that the design operating point is one number:
%     CFAR     power over the threshold at the design Pfa (detection when above 1)
%     network  logit minus the calibrated threshold (detection when above 0)
%     chip     margin in dB over both background passes (no design point)
%   A scored label (moving road user, known speed, in range and azimuth) is found at a
%   threshold when a candidate within its range gate and speed tolerance has a statistic
%   above it; the best such statistic is kept per label (any candidate, and moving
%   candidates only, for the check in e09). A moving candidate that matches no label, scored
%   or not, is a stray detection; stray statistics are kept as fine histograms per
%   recording.
%   Scoring (per split, in reports/e08_recordings/<split>/):
%     design.csv            found (Wilson 95 %) and stray per frame at the design points
%     operating_curves.csv  found against stray per frame as each threshold is swept
%     tolerance.csv         (tuning) found and stray at the design points per tolerance
%     matched_thresholds.csv (tuning) each detector's threshold at OS-CFAR's design stray
%                           rate and at strict_stray_per_frame, set on the tuning days only
%     matched.csv           every detector at those thresholds, with found minus OS-CFAR
%                           and a paired bootstrap interval over recordings
%     per_class.csv         found per class at the design and matched points
%   network_choice.csv (above the splits) the measured-format networks on the tuning days, and the one
%                           the README tables show (docs/DECISIONS.md, D14)
%   Thresholds read from the histograms are exact to one bin: 0.3 % for the CFAR ratio,
%   0.01 for the logit and 0.01 dB for the chip margin. Each recording is unpacked from the
%   archive only while it is processed (cfardet.data.openRecording), and its results are
%   kept in run/e08/ (and copied with cfardet.report.keepCopy), so a stopped run continues.
if nargin < 1
    mode = 'full';
end
rc = cfardet.settings('recordings');
sc = rc.scoring;
det = cfardet.settings('detectors');
radar = cfardet.data.radarParams();
out = cfardet.report.outDir(mode, 'e08_recordings');
runDir = fullfile(cfardet.repoRoot(), 'run', 'e08');
if ~isfolder(runDir)
    mkdir(runDir);
end
t0 = tic;
nets = radarNetworks();
methods = det.methods;
names = [methods, {'chip'}, cellfun(@(m) m.name, nets, 'UniformOutput', false)];
edges = binEdges(names);
tols = sc.speed_tolerances_checked_mps;
ti = find(abs(tols - sc.speed_tolerance_mps) < 1e-9, 1);
netKeys = strjoin(cellfun(@(m) m.key, nets, 'UniformOutput', false), ',');
key = cfardet.report.partKey([jsonencode(rc) jsonencode(det) netKeys]);
[recs, days] = cfardet.data.listRecordings();
splits = struct('name', {'tuning', 'test'}, 'days', {rc.split.tuning_days, ...
                                                     rc.split.test_days}, ...
                'step', {rc.split.tuning_frame_step, rc.split.test_frame_step});

R = struct();
for s = 1:numel(splits)
    sp = splits(s);
    list = recs(ismember(days, sp.days));
    R.(sp.name) = cell(numel(list), 1);
    for i = 1:numel(list)
        file = fullfile(runDir, sprintf('%s_%s_%s.mat', sp.name, list{i}, key));
        if isfile(file)
            S = load(file, 'r');
            R.(sp.name){i} = S.r;
            continue
        end
        rec = cfardet.data.openRecording(list{i});
        r = runRecording(rec.folder, sp.step, methods, nets, det, rc, radar, edges, tols);
        cfardet.data.closeRecording(rec);
        r.name = list{i};
        r.unpackSeconds = rec.seconds;
        save(file, 'r');
        cfardet.report.keepCopy(file);
        R.(sp.name){i} = r;
        fprintf('e08: %s %s, %d frames, %d scored labels (%.0f s)\n', sp.name, list{i}, ...
                r.frames, numel(r.labFrame), toc(t0));
    end
end

% Scoring: tuning first (it fixes the matched thresholds), then test
design = designPoints(names, numel(methods));
thr = struct();
for s = 1:numel(splits)
    name = splits(s).name;
    D = R.(name);
    o = fullfile(out, name);
    if ~isfolder(o)
        mkdir(o);
    end
    rows = {};
    for d = find(isfinite(design))
        [k, n, st, fr] = cfardet.eval.foundStray(D, d, ti, design(d), edges{d}, 'any');
        [lo, hi] = cfardet.eval.wilson(k, n);
        rows(end + 1, :) = {names{d}, design(d), k / n, lo, hi, n, st / fr, fr}; %#ok<AGROW>
    end
    writetable(cell2table(rows, 'VariableNames', {'detector', 'threshold', 'found', ...
                                                  'found_ci95_low', 'found_ci95_high', ...
                                                  'labels', 'stray_per_frame', 'frames'}), ...
               fullfile(o, 'design.csv'));
    curves = operatingCurves(D, names, ti, edges);
    writetable(curves, fullfile(o, 'operating_curves.csv'));
    if strcmp(name, 'tuning')
        rows = {};
        for t = 1:numel(tols)
            for d = find(isfinite(design))
                [k, n, st, fr] = cfardet.eval.foundStray(D, d, t, design(d), edges{d}, 'any');
                rows(end + 1, :) = {tols(t), names{d}, k / n, st / fr}; %#ok<AGROW>
            end
        end
        writetable(cell2table(rows, 'VariableNames', {'speed_tolerance_mps', 'detector', ...
                                                      'found', 'stray_per_frame'}), ...
                   fullfile(o, 'tolerance.csv'));
        os = find(strcmp(names, 'os'), 1);
        [~, ~, st, fr] = cfardet.eval.foundStray(D, os, ti, design(os), edges{os}, 'any');
        thr.points = {'os_design', 'strict'};
        thr.rates = [st / fr, sc.strict_stray_per_frame];
        thr.values = zeros(numel(thr.points), numel(names));
        rows = {};
        for p = 1:numel(thr.points)
            for d = 1:numel(names)
                thr.values(p, d) = cfardet.eval.strayThreshold(D, d, ti, thr.rates(p), edges{d});
                rows(end + 1, :) = {thr.points{p}, names{d}, thr.values(p, d), ...
                                    thr.rates(p)}; %#ok<AGROW>
            end
        end
        writetable(cell2table(rows, 'VariableNames', {'point', 'detector', 'threshold', ...
                                                      'reference_stray_per_frame'}), ...
                   fullfile(o, 'matched_thresholds.csv'));
    end
    M = matchedTable(D, names, thr, ti, edges, sc);
    writetable(M, fullfile(o, 'matched.csv'));
    if strcmp(name, 'tuning')                % before any test-day table exists (D14)
        choice = chooseNetwork(M, cellfun(@(n) n.name, nets, 'UniformOutput', false));
        writetable(choice, fullfile(out, 'network_choice.csv'));
    end
    writetable(perClass(D, names, design, thr, ti, rc), fullfile(o, 'per_class.csv'));
    drawCurves(curves, readtable(fullfile(o, 'design.csv'), 'TextType', 'char'), ...
               readtable(fullfile(o, 'matched.csv'), 'TextType', 'char'), names, name, ...
               fullfile(o, sprintf('recordings_operating_%s.png', name)));
end
% Everything e09 and e11 read, under a fixed name
scores = fullfile(runDir, 'scores.mat');
save(scores, 'R', 'names', 'edges', 'tols', 'ti', 'thr', 'design', 'nets');
cfardet.report.keepCopy(scores);

nRec = numel(R.tuning) + numel(R.test);
pth = cfardet.paths();
checks = {
          'Recordings processed', nRec == pth.recordings.recordings, nRec, ...
          'recordings', sprintf('%d tuning and %d test recordings', numel(R.tuning), ...
                                numel(R.test))
          'Matched thresholds found', all(isfinite(thr.values(:))), numel(thr.values), ...
          'thresholds', 'every detector at both matched points, from the tuning days only'
          'Network chosen on the tuning days', sum(choice.chosen) == 1, height(choice), ...
          'networks', sprintf('%s: most labels found at OS-CFAR''s stray rate (D14)', ...
                              choice.network{choice.chosen})
         };
result = cfardet.report.checkTable(checks, fullfile(out, 'checks.csv'));
fprintf('e08: done (%.0f s)\n', toc(t0));
end

% ------------------------------------------------------------------ one recording
function r = runRecording(recDir, step, methods, nets, det, rc, radar, edges, tols)
sc = rc.scoring;
[files, ids] = cfardet.data.framePaths(recDir);
labels = cell(numel(ids), 1);
for j = 1:numel(ids)
    labels{j} = cfardet.data.loadLabels(fullfile(recDir, 'text_labels', ...
                                                 sprintf('%010d.csv', ids(j))));
end
speeds = cfardet.data.labelRadialSpeeds(labels, ids, radar.frame_rate_hz, ...
                                        sc.label_speed_half_window, sc.max_ground_speed_mps);
inRange = radar.rangeAxis >= sc.min_range_m & radar.rangeAxis <= sc.max_range_m;
split = 1;
if strcmp(det.two_d.go_so_split, 'doppler')
    split = 2;
end
nDet = numel(methods) + 1 + numel(nets);
nT = numel(tols);
use = 1:step:numel(files);
hist = cellfun(@(e) zeros(numel(e) - 1, nT), edges, 'UniformOutput', false);
lab = {};
best = {};
bestMoving = {};
for j = use
    power = cfardet.data.rangeDopplerPower(cfardet.data.loadFrame(files{j}));
    cand = cfardet.detect.localMaxima2d(power) & inRange;
    S = zeros(sum(cand(:)), nDet);
    for m = 1:numel(methods)
        cells = logical([]);
        if strcmp(methods{m}, 'os')
            cells = cand;
        end
        res = cfardet.detect.cfar2d(power, methods{m}, guard=det.two_d.guard, ...
                                    train=det.two_d.train, pfa=det.design_pfa, ...
                                    looks=radar.looks, ...
                                    edge={'truncate', 'wrap'}, splitAxis=split, ...
                                    rankFraction=det.two_d.os_rank_fraction, cells=cells);
        S(:, m) = power(cand) ./ res.threshold(cand);
    end
    chip = cfardet.detect.chipCaso(power);
    S(:, numel(methods) + 1) = chip(cand);
    for n = 1:numel(nets)
        Z = cfardet.learn.scoreMaps(nets{n}.net, reshape(power, [1 size(power)]), ...
                                    nets{n}.config.model.input);
        Z = reshape(Z, size(power));
        S(:, numel(methods) + 1 + n) = double(Z(cand)) - nets{n}.threshold;
    end
    [ri, di] = find(cand);
    detR = radar.rangeAxis(ri);
    detV = radar.speedAxis(di).';
    moving = abs(detV) >= sc.moving_detection_mps;
    % Stray: a moving candidate that matches no label at all (scored or not; a label
    % without a speed matches on range alone). Found: scored labels only.
    A = cfardet.data.labelTable(labels{j}, speeds, ids(j), rc);
    T = A(A.scored, :);
    b = -Inf(height(T), nDet, nT);
    bm = b;
    for t = 1:nT
        M = cfardet.eval.matchDetections(detR, detV, A.range, A.speed, A.gate, tols(t), ...
                                         radar.vMax);
        stray = moving & ~any(M, 2);
        M = M(:, A.scored);
        for d = 1:nDet
            v = min(max(S(stray, d), edges{d}(1)), edges{d}(end) - eps(edges{d}(end)));
            hist{d}(:, t) = hist{d}(:, t) + histcounts(v, edges{d}).';
        end
        for q = 1:height(T)
            hit = M(:, q);
            if any(hit)
                b(q, :, t) = max(S(hit, :), [], 1);
            end
            if any(hit & moving)
                bm(q, :, t) = max(S(hit & moving, :), [], 1);
            end
        end
    end
    lab(end + 1, :) = {ids(j) * ones(height(T), 1), T.uid, T.cls, T.range, T.speed}; %#ok<AGROW>
    best{end + 1, 1} = b; %#ok<AGROW>
    bestMoving{end + 1, 1} = bm; %#ok<AGROW>
end
r.frames = numel(use);
r.labFrame = vertcat(lab{:, 1});
r.labUid = vertcat(lab{:, 2});
r.labCls = vertcat(lab{:, 3});
r.labRange = vertcat(lab{:, 4});
r.labSpeed = vertcat(lab{:, 5});
r.best = single(cat(1, best{:}));
r.bestMoving = single(cat(1, bestMoving{:}));
if isempty(r.best)
    r.best = -Inf(0, nDet, nT, 'single');
    r.bestMoving = r.best;
end
r.hist = cellfun(@int32, hist, 'UniformOutput', false);
end

% ------------------------------------------------------------------ scoring helpers
function nets = radarNetworks()
% The measured-format networks of config/learned.json that e06 trained.
learned = cfardet.settings('learned');
list = learned.networks;
if isstruct(list)
    list = num2cell(list);
end
nets = {};
for i = 1:numel(list)
    if ~strcmp(list{i}.sampler, 'radar')
        continue
    end
    file = fullfile(cfardet.repoRoot(), 'models', [list{i}.name '.mat']);
    if isfile(file)
        S = load(file, 'model');
        nets{end + 1} = S.model; %#ok<AGROW>
    end
end
end

function e = binEdges(names)
% Histogram edges of each detector's statistic: the CFAR ratio on a log grid that holds 1
% exactly, the logit and the chip margin on grids of 0.01 that hold 0.
e = cell(1, numel(names));
for d = 1:numel(names)
    switch names{d}
        case {'ca', 'go', 'so', 'os'}
            e{d} = exp((-231:3843) * log(1.003));
        case 'chip'
            e{d} = (0:8000) / 100;
        otherwise
            e{d} = (-1000:6000) / 100;
    end
end
end

function v = designPoints(names, nCfar)
% Design operating point of each statistic (NaN: none).
v = NaN(1, numel(names));
v(1:nCfar) = 1;
v(nCfar + 2:end) = 0;
end

function C = operatingCurves(D, names, t, edges)
rows = {};
for d = 1:numel(names)
    e = edges{d};
    grid = e(round(linspace(1, numel(e) - 1, 90)));
    for g = grid
        [k, n, st, fr] = cfardet.eval.foundStray(D, d, t, g, e, 'any');
        rows(end + 1, :) = {names{d}, g, k / n, st / fr}; %#ok<AGROW>
    end
end
C = cell2table(rows, 'VariableNames', {'detector', 'threshold', 'found', 'stray_per_frame'});
end

function T = chooseNetwork(M, netNames)
% The network of the summary tables (docs/DECISIONS.md, D14): the one that finds more scored
% labels on the tuning days at OS-CFAR's own stray rate; the first listed on a tie.
r = M(strcmp(M.point, 'os_design') & ismember(M.detector, netNames), :);
[~, i] = max(r.found);
T = table(r.detector, r.found, r.stray_per_frame, (1:height(r)).' == i, 'VariableNames', ...
          {'network', 'found_on_tuning_days', 'stray_per_frame', 'chosen'});
end

function M = matchedTable(D, names, thr, t, edges, sc)
os = find(strcmp(names, 'os'), 1);
rows = {};
for p = 1:numel(thr.points)
    kOs = cfardet.eval.foundStray(D, os, t, thr.values(p, os), edges{os}, 'any');
    for d = 1:numel(names)
        [k, n, st, fr] = cfardet.eval.foundStray(D, d, t, thr.values(p, d), edges{d}, 'any');
        [lo, hi] = cfardet.eval.wilson(k, n);
        [blo, bhi] = cfardet.eval.foundDiffBootstrap(D, d, thr.values(p, d), os, ...
                                                     thr.values(p, os), t, ...
                                                     sc.bootstrap_draws, sc.bootstrap_seed);
        rows(end + 1, :) = {thr.points{p}, names{d}, thr.values(p, d), k / n, lo, hi, ...
                            st / fr, (k - kOs) / n, blo, bhi}; %#ok<AGROW>
    end
end
M = cell2table(rows, 'VariableNames', {'point', 'detector', 'threshold_from_tuning', ...
                                       'found', 'found_ci95_low', 'found_ci95_high', ...
                                       'stray_per_frame', 'found_minus_os', ...
                                       'diff_ci95_low_by_recording', ...
                                       'diff_ci95_high_by_recording'});
end

function P = perClass(D, names, design, thr, t, rc)
classes = rc.classes;
rows = {};
for c = 1:numel(classes)
    if ~classes(c).scored
        continue
    end
    for d = 1:numel(names)
        pts = {};
        if isfinite(design(d))
            pts(end + 1, :) = {'design', design(d)}; %#ok<AGROW>
        end
        for p = 1:numel(thr.points)
            pts(end + 1, :) = {['matched_' thr.points{p}], thr.values(p, d)}; %#ok<AGROW>
        end
        for p = 1:size(pts, 1)
            k = 0;
            n = 0;
            for i = 1:numel(D)
                sel = D{i}.labCls == classes(c).id;
                k = k + sum(D{i}.best(sel, d, t) > pts{p, 2});
                n = n + sum(sel);
            end
            if n > 0
                [lo, hi] = cfardet.eval.wilson(k, n);
                rows(end + 1, :) = {classes(c).name, names{d}, pts{p, 1}, k / n, lo, hi, ...
                                    n}; %#ok<AGROW>
            end
        end
    end
end
P = cell2table(rows, 'VariableNames', {'class', 'detector', 'point', 'found', 'ci95_low', ...
                                       'ci95_high', 'labels'});
end

function drawCurves(C, Dsn, M, names, split, file)
% Found against stray detections per frame, with the design and matched points.
S = cfardet.report.figureStyle();
fig = cfardet.report.newFigure(900, 520);
ax = axes(fig);
hold(ax, 'on');
for d = 1:numel(names)
    [col, mk, nm] = cfardet.report.detectorStyle(names{d});
    sel = strcmp(C.detector, names{d}) & C.stray_per_frame > 0;
    plot(ax, C.stray_per_frame(sel), C.found(sel), '-', 'Color', col, 'LineWidth', 1.4, ...
         'DisplayName', nm);
    r = find(strcmp(Dsn.detector, names{d}), 1);
    if ~isempty(r)
        plot(ax, Dsn.stray_per_frame(r), Dsn.found(r), mk, 'Color', col, ...
             'MarkerFaceColor', col, 'HandleVisibility', 'off');
    end
    r = find(strcmp(M.detector, names{d}) & strcmp(M.point, 'os_design'), 1);
    if ~isempty(r)
        plot(ax, M.stray_per_frame(r), M.found(r), mk, 'Color', col, 'MarkerSize', 9, ...
             'HandleVisibility', 'off');
    end
end
ax.XScale = 'log';
xlabel(ax, 'Stray detections per frame (moving, matching no label)');
ylabel(ax, 'Scored labels found');
title(ax, sprintf(['Measured recordings, %s days: filled markers at the design points, ' ...
                   'open markers at OS-CFAR''s design stray rate'], split));
grid(ax, 'on');
ax.GridColor = S.muted;
cfardet.report.styleAxes(ax);
legend(ax, 'Location', 'southeast', 'Box', 'off');
cfardet.report.saveFigure(fig, file);
close(fig);
end
