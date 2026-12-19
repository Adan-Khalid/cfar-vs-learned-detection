function result = e09_recordings_checks(mode)
%E09_RECORDINGS_CHECKS Readings and checks on the scored recordings; measured beside simulated.
%
%   result = e09_recordings_checks(mode) reads the scores of e08_recordings (run/e08/scores.mat)
%   and the recordings themselves:
%     equal stray   test days: each detector's threshold set on the test days themselves so
%                   that every detector runs at the same stray rate (0.5 to 10 per frame);
%                   found (Wilson 95 %), the stray rate reached, and found minus OS-CFAR with
%                   a paired bootstrap interval over recordings. A reading of the curves on
%                   the days scored, not a held-out test: nothing here chooses anything.
%     found rule    test days: in the main scoring a label is found by any detection in its
%                   gate, moving or not, so for slow road users a detection on the zero-speed
%                   ridge can count. The same thresholds (design, matched on the tuning days,
%                   and equal stray) are scored again with a label found only by a moving
%                   detection; stray detections are the same under both rules.
%     maps          60 maps of one tuning recording (every 15th frame) beside 60 simulated
%                   maps in the same format (the scenes of cnn_radar, noise floor from e05):
%                   the zero-Doppler ridge and the tail of the noise away from it
%   Writes reports/e09_recordings_checks/: equal_stray.csv, found_rule_check.csv,
%   found_rule_equal_stray.csv, sim_vs_real.csv, recordings_sim_vs_real.png and checks.csv.
if nargin < 1
    mode = 'full';
end
rc = cfardet.settings('recordings');
sc = rc.scoring;
out = cfardet.report.outDir(mode, 'e09_recordings_checks');
scoresFile = fullfile(cfardet.repoRoot(), 'run', 'e08', 'scores.mat');
if ~isfile(scoresFile)
    error('e09:scores', 'no scores from e08_recordings (%s)', scoresFile);
end
S = load(scoresFile, 'R', 'names', 'edges', 'ti', 'thr', 'design');
D = S.R.test;
names = S.names;
edges = S.edges;
ti = S.ti;
os = find(strcmp(names, 'os'), 1);
rates = rc.scoring.equal_stray_per_frame;
draws = sc.bootstrap_draws;
seed = sc.bootstrap_seed;
t0 = tic;

% Equal stray rates, set on the test days themselves
E = {};
equalThr = zeros(numel(rates), numel(names));
for r = 1:numel(rates)
    for d = 1:numel(names)
        equalThr(r, d) = cfardet.eval.strayThreshold(D, d, ti, rates(r), edges{d});
    end
    kOs = cfardet.eval.foundStray(D, os, ti, equalThr(r, os), edges{os});
    for d = 1:numel(names)
        [k, n, st, fr] = cfardet.eval.foundStray(D, d, ti, equalThr(r, d), edges{d});
        [lo, hi] = cfardet.eval.wilson(k, n);
        [blo, bhi] = cfardet.eval.foundDiffBootstrap(D, d, equalThr(r, d), os, ...
                                                     equalThr(r, os), ti, draws, seed);
        E(end + 1, :) = {rates(r), names{d}, equalThr(r, d), k / n, lo, hi, st / fr, ...
                         (k - kOs) / n, blo, bhi}; %#ok<AGROW>
    end
end
E = cell2table(E, 'VariableNames', {'stray_per_frame_target', 'detector', ...
                                    'threshold_same_days', 'found', 'found_ci95_low', ...
                                    'found_ci95_high', 'stray_per_frame', 'found_minus_os', ...
                                    'diff_ci95_low_by_recording', ...
                                    'diff_ci95_high_by_recording'});
writetable(E, fullfile(out, 'equal_stray.csv'));

% Found rule: any detection in the gate against moving detections only
points = struct('name', {}, 'values', {});
points(end + 1) = struct('name', 'design', 'values', S.design);
for p = 1:numel(S.thr.points)
    points(end + 1) = struct('name', S.thr.points{p}, 'values', S.thr.values(p, :)); %#ok<AGROW>
end
F = {};
for p = 1:numel(points)
    v = points(p).values;
    for d = find(isfinite(v))
        [kAny, n, st, fr] = cfardet.eval.foundStray(D, d, ti, v(d), edges{d}, 'any');
        kMov = cfardet.eval.foundStray(D, d, ti, v(d), edges{d}, 'moving');
        row = {points(p).name, names{d}, v(d), n, st / fr, kAny / n, kMov / n, ...
               (kMov - kAny) / n, NaN, NaN, NaN, NaN, NaN, NaN};
        if isfinite(v(os))
            rules = {'any', 'moving'};
            for q = 1:2
                k = cfardet.eval.foundStray(D, d, ti, v(d), edges{d}, rules{q});
                kOs = cfardet.eval.foundStray(D, os, ti, v(os), edges{os}, rules{q});
                [blo, bhi] = cfardet.eval.foundDiffBootstrap(D, d, v(d), os, v(os), ti, ...
                                                             draws, seed, rules{q});
                row(6 + 3 * q:8 + 3 * q) = {(k - kOs) / n, blo, bhi};
            end
        end
        F(end + 1, :) = row; %#ok<AGROW>
    end
end
F = cell2table(F, 'VariableNames', {'point', 'detector', 'threshold', 'labels', ...
                                    'stray_per_frame', 'found_any_detection', ...
                                    'found_moving_detection_only', 'difference', ...
                                    'minus_os_any', 'minus_os_any_ci95_low', ...
                                    'minus_os_any_ci95_high', 'minus_os_moving_only', ...
                                    'minus_os_moving_only_ci95_low', ...
                                    'minus_os_moving_only_ci95_high'});
writetable(F, fullfile(out, 'found_rule_check.csv'));

G = {};
for r = 1:numel(rates)
    kOs = cfardet.eval.foundStray(D, os, ti, equalThr(r, os), edges{os}, 'moving');
    for d = 1:numel(names)
        [k, n, st, fr] = cfardet.eval.foundStray(D, d, ti, equalThr(r, d), edges{d}, 'moving');
        [lo, hi] = cfardet.eval.wilson(k, n);
        [blo, bhi] = cfardet.eval.foundDiffBootstrap(D, d, equalThr(r, d), os, ...
                                                     equalThr(r, os), ti, draws, seed, ...
                                                     'moving');
        G(end + 1, :) = {rates(r), names{d}, equalThr(r, d), k / n, lo, hi, st / fr, ...
                         (k - kOs) / n, blo, bhi}; %#ok<AGROW>
    end
end
G = cell2table(G, 'VariableNames', {'stray_per_frame_target', 'detector', ...
                                    'threshold_same_days', 'found_moving_detection_only', ...
                                    'found_ci95_low', 'found_ci95_high', 'stray_per_frame', ...
                                    'found_minus_os', 'diff_ci95_low_by_recording', ...
                                    'diff_ci95_high_by_recording'});
writetable(G, fullfile(out, 'found_rule_equal_stray.csv'));

% Measured maps beside simulated maps
[M, rowsSim] = simVsReal(rc, mode, out);

ruleOk = all(F.difference <= 0);
strayOk = all(E.stray_per_frame <= E.stray_per_frame_target + 1e-12);
checks = {
          'A moving-only rule never finds more labels', ruleOk, sum(F.difference > 0), ...
          'rows', sprintf(['found with moving detections only <= found with any detection, ' ...
                           'in all %d rows (a code check: the moving-only best statistic is ' ...
                           'never above the main one)'], height(F))
          'Equal stray rates held on the test days', strayOk, max(E.stray_per_frame), ...
          'stray per frame', sprintf(['every detector at or below each target rate (%s per ' ...
                                      'frame)'], strjoin(arrayfun(@(x) sprintf('%g', x), ...
                                                                  rates, ...
                                                                  'UniformOutput', false), ', '))
          'Measured beside simulated maps (reported)', true, M.ridgeMeasuredDb, ...
          'dB', sprintf(['zero-Doppler ridge one Doppler cell from zero speed: measured ' ...
                         '%.1f dB, simulated %.1f dB above the floor (%d maps each)'], ...
                        M.ridgeMeasuredDb, M.ridgeSimulatedDb, rowsSim)
         };
result = cfardet.report.checkTable(checks, fullfile(out, 'checks.csv'));
fprintf('e09: done (%.0f s)\n', toc(t0));
end

% ------------------------------------------------------------------ local functions
function [M, nMaps] = simVsReal(rc, mode, out)
% Ridge profile and noise tail of 60 measured and 60 simulated maps.
radar = cfardet.data.radarParams();
rangeM = radar.rangeAxis;
speed = radar.speedAxis;
nMaps = 60;
[names, days] = cfardet.data.listRecordings();
name = rc.example_recording;
if ~ismember(name, names)
    tuning = names(ismember(days, rc.split.tuning_days));
    name = tuning{1};
end
rec = cfardet.data.openRecording(name);
files = cfardet.data.framePaths(rec.folder);
files = files(1:15:end);
files = files(1:min(nMaps, numel(files)));
meas = zeros(numel(files), numel(rangeM), numel(speed));
for j = 1:numel(files)
    meas(j, :, :) = cfardet.data.rangeDopplerPower(cfardet.data.loadFrame(files{j}));
end
cfardet.data.closeRecording(rec);
learned = cfardet.settings('learned');
nets = learned.networks;
if isstruct(nets)
    nets = num2cell(nets);
end
cfg = nets{find(cellfun(@(n) strcmp(n.name, 'cnn_radar'), nets), 1)};
floorFile = fullfile(cfardet.report.outDir(mode, 'e05_noise'), 'noise_floor.csv');
floorRel = [];
if isfile(floorFile)
    T = readtable(floorFile);
    floorRel = T.floor_rel;
end
rng(7, 'twister');
sim = double(cfardet.sim.radarScenes(cfg.scenes, nMaps, true, [], floorRel));
quiet = abs(speed) > 4;
sel = rangeM > 3 & rangeM < 25;
c0 = floor(numel(speed) / 2) + 1;               % zero speed, 1-based
offs = 0:7;
xs = linspace(1, 4, 13);
rr = ridge(meas, sel, quiet);
rs = ridge(sim, sel, quiet);
tr = tail(meas, sel, quiet, xs);
ts = tail(sim, sel, quiet, xs);
q = [repmat({'ridge_db'}, numel(offs), 1); repmat({'fraction_above'}, numel(xs), 1)];
T = table(q, [offs xs].', [rr(c0 + offs) tr].', [rs(c0 + offs) ts].', 'VariableNames', ...
          {'quantity', 'x', 'measured', 'simulated'});
writetable(T, fullfile(out, 'sim_vs_real.csv'));
M.ridgeMeasuredDb = rr(c0 + 1);
M.ridgeSimulatedDb = rs(c0 + 1);

% Figure: one map of each, then the ridge and the tail
S = cfardet.report.figureStyle();
fig = cfardet.report.newFigure(1000, 640);
tl = tiledlayout(fig, 2, 2, 'TileSpacing', 'compact', 'Padding', 'compact');
maps = {reshape(meas(min(21, end), :, :), numel(rangeM), []), ...
        reshape(sim(1, :, :), numel(rangeM), [])};
titles = {sprintf('Measured map (tuning day, %s)', name), ...
          'Simulated map in the same format (training data)'};
for i = 1:2
    ax = nexttile(tl);
    m = maps{i};
    db = 10 * log10(m / median(m(:, quiet), 'all'));
    imagesc(ax, speed, rangeM, db, [-5 35]);
    ax.YDir = 'normal';
    colormap(ax, parula(256));
    xlabel(ax, 'Radial speed (m/s)');
    ylabel(ax, 'Range (m)');
    title(ax, titles{i}, 'Interpreter', 'none');
    cb = colorbar(ax);
    cb.Label.String = 'dB above the noise floor';
    cfardet.report.styleAxes(ax, false);
end
ax = nexttile(tl);
hold(ax, 'on');
plot(ax, offs, rr(c0 + offs), '-o', 'Color', S.measured, 'DisplayName', 'Measured');
plot(ax, offs, rs(c0 + offs), '-s', 'Color', S.simulated, 'DisplayName', 'Simulated');
xlabel(ax, 'Doppler cells from zero speed');
ylabel(ax, 'Median power above floor (dB)');
title(ax, 'Zero-Doppler clutter ridge, 3 to 25 m');
legend(ax, 'Box', 'off');
cfardet.report.styleAxes(ax);
ax = nexttile(tl);
hold(ax, 'on');
plot(ax, xs, max(tr, 1e-7), '-o', 'Color', S.measured, ...
     'DisplayName', 'Measured (includes meas movers)');
plot(ax, xs, max(ts, 1e-7), '-s', 'Color', S.simulated, ...
     'DisplayName', 'Simulated (includes simulated targets)');
ax.YScale = 'log';
xlabel(ax, 'Power / median, cells faster than 4 m/s');
ylabel(ax, 'Fraction of cells above');
title(ax, 'Noise tail away from the ridge');
legend(ax, 'Box', 'off');
cfardet.report.styleAxes(ax);
cfardet.report.saveFigure(fig, fullfile(out, 'recordings_sim_vs_real.png'));
close(fig);
end

function r = ridge(maps, sel, quiet)
% Median over maps and ranges of each Doppler column, in dB over the quiet columns.
prof = median(reshape(maps(:, sel, :), [], size(maps, 3)), 1);
r = 10 * log10(prof / median(prof(quiet)));
end

function f = tail(maps, sel, quiet, xs)
% Fraction of quiet cells above x times their range cell's median.
z = maps(:, sel, quiet);
z = z ./ median(z, [1 3]);
f = arrayfun(@(x) mean(z(:) > x), xs);
end
