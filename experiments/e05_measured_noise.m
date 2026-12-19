function result = e05_measured_noise(mode)
%E05_MEASURED_NOISE Noise and clutter facts of the measured maps, from the tuning days only.
%
%   result = e05_measured_noise(mode) reads every 30th frame of the tuning-day recordings
%   (config/recordings.json) and writes reports/e05_noise/:
%     noise_floor.csv      median power per range cell of the cells away from the
%                          zero-Doppler ridge (|v| > 4 m/s), relative to the overall median;
%                          the radar-format simulator scales its noise with it
%     noise_quantiles.csv  quantiles of those cells over 5 to 25 m, each divided by its range
%                          cell's floor and by the overall median, against Gamma(8) with the
%                          same median
%     ridge_profile.csv    median power over 3 to 25 m against Doppler offset from zero speed
%     correlation.csv      power correlation of neighbouring cells in range and in Doppler
%                          (pairs with both cells below the Gamma(8) 99th percentile), in the
%                          recordings and in simulated radar-format noise
%     recordings_noise.png and checks.csv
%   The maps of each recording are kept in run/e05/, so a stopped run reads each recording
%   once. The test days are not read here.
if nargin < 1
    mode = 'full';
end
cfg = cfardet.settings('recordings');
radar = cfardet.data.radarParams();
out = cfardet.report.outDir(mode, 'e05_noise');
cacheDir = fullfile(cfardet.repoRoot(), 'run', 'e05');
if ~isfolder(cacheDir)
    mkdir(cacheDir);
end
step = 30;
key = cfardet.report.partKey([jsonencode(cfg) jsonencode(radar) sprintf('%d', step)]);
[recs, days] = cfardet.data.listRecordings();
recs = recs(ismember(days, cfg.split.tuning_days));
if isempty(recs)
    error('e05:data', 'no tuning-day recordings (data/README.md)');
end
t0 = tic;
maps = cell(numel(recs), 1);
for i = 1:numel(recs)
    cache = fullfile(cacheDir, sprintf('%s_%s.mat', recs{i}, key));
    if isfile(cache)
        S = load(cache, 'M');
        maps{i} = S.M;
        continue
    end
    rec = cfardet.data.openRecording(recs{i});
    files = cfardet.data.framePaths(rec.folder);
    files = files(1:step:end);
    M = zeros(numel(files), radar.adc_samples, radar.loops, 'single');
    for j = 1:numel(files)
        M(j, :, :) = cfardet.data.rangeDopplerPower(cfardet.data.loadFrame(files{j}));
    end
    cfardet.data.closeRecording(rec);
    save(cache, 'M', '-v7.3');
    maps{i} = M;
    fprintf('e05: %s, %d frames (%.0f s)\n', recs{i}, numel(files), toc(t0));
end
maps = double(cat(1, maps{:}));
nFrames = size(maps, 1);
rangeM = radar.rangeAxis;
speed = radar.speedAxis;

% Noise floor along range, from the cells away from the ridge
quiet = abs(speed) > 4;
Q = maps(:, :, quiet);
floorAbs = median(reshape(permute(Q, [2 1 3]), numel(rangeM), []), 2);
ref = median(floorAbs);
floorRel = floorAbs / ref;
writetable(table((0:numel(rangeM) - 1).', rangeM, floorRel, 10 * log10(floorRel), ...
                 'VariableNames', {'range_cell', 'range_m', 'floor_rel', 'floor_rel_db'}), ...
           fullfile(out, 'noise_floor.csv'));

% Cell statistics against Gamma(8)
mid = rangeM > 5 & rangeM < 25;
Z = Q(:, mid, :) ./ reshape(floorAbs(mid), 1, [], 1);
Z = Z / median(Z(:));
g8 = gammaincinv(0.5, radar.looks);             % median of Gamma(8, 1)
qs = [0.01 0.1 0.25 0.5 0.75 0.9 0.99 0.999].';
measured = quantileLinear(Z(:), qs);
gamma8 = gammaincinv(qs, radar.looks) / g8;
writetable(table(qs, measured, gamma8, numel(Z) * ones(size(qs)), nFrames * ones(size(qs)), ...
                 'VariableNames', {'quantile', 'measured', 'gamma8', 'cells', 'frames'}), ...
           fullfile(out, 'noise_quantiles.csv'));

% Zero-Doppler ridge
sel = rangeM > 3 & rangeM < 25;
prof = median(reshape(maps(:, sel, :), [], numel(speed)), 1);
qf = median(prof(quiet));
c0 = floor(numel(speed) / 2) + 1;               % zero speed, 1-based
offs = (0:32).';
ridgeDb = 10 * log10(prof(c0 + offs) / qf).';
writetable(table(offs, speed(c0 + offs).', ridgeDb, 'VariableNames', ...
                 {'doppler_offset', 'speed_mps', 'power_above_floor_db'}), ...
           fullfile(out, 'ridge_profile.csv'));

% Neighbour correlation, measured and simulated
cap = gammaincinv(0.99, radar.looks) / g8;
[cr, cdop] = neighbourCorr(Z, cap);
learned = cfardet.settings('learned');
radarNet = networkNamed(learned, 'cnn_radar');
rng(1, 'twister');
sim = zeros(0, radar.adc_samples, radar.loops);
for i = 1:4
    sim = cat(1, sim, double(cfardet.sim.radarScenes(radarNet.scenes, 15, false, [], floorRel)));
end
Zs = sim(:, mid, quiet) ./ reshape(floorAbs(mid), 1, [], 1);
Zs = Zs / median(Zs(:));
[sr, sdop] = neighbourCorr(Zs, cap);
writetable(table({'range'; 'doppler'}, [cr; cdop], [sr; sdop], [cap; cap], 'VariableNames', ...
                 {'axis', 'measured', 'simulated', 'cap_over_median'}), ...
           fullfile(out, 'correlation.csv'));
fprintf(['e05: %d recordings, %d frames; correlation range %.3f (simulated %.3f), ' ...
         'Doppler %.3f (simulated %.3f)\n'], numel(recs), nFrames, cr, sr, cdop, sdop);

drawNoise(rangeM, floorRel, offs, ridgeDb, Z, g8, radar.looks, out);
checks = {
          'Tuning-day frames read', nFrames > 0, nFrames, 'frames', ...
          sprintf('every %dth frame of %d recordings', step, numel(recs))
          'Cell power at the 99th percentile (reported)', true, measured(qs == 0.99), ...
          'x median', sprintf('Gamma(8) gives %.3f', gamma8(qs == 0.99))
          'Range correlation, simulated minus measured (reported)', true, sr - cr, '', ...
          sprintf('measured %.3f, simulated %.3f', cr, sr)
         };
result = cfardet.report.checkTable(checks, fullfile(out, 'checks.csv'));
end

function q = quantileLinear(x, p)
% Quantiles with linear interpolation between order statistics (index 1 + (n - 1) p).
x = sort(x(:));
n = numel(x);
h = 1 + (n - 1) * p(:);
lo = floor(h);
hi = min(lo + 1, n);
q = x(lo) + (h - lo) .* (x(hi) - x(lo));
end

function [cr, cdop] = neighbourCorr(Z, cap)
% Power correlation of neighbouring cells along range and along Doppler, using only pairs
% with both cells below cap (this leaves targets and clutter spikes out).
a = Z(:, 1:end - 1, :);
b = Z(:, 2:end, :);
cr = pairCorr(a(:), b(:), cap);
a = Z(:, :, 1:end - 1);
b = Z(:, :, 2:end);
cdop = pairCorr(a(:), b(:), cap);
end

function c = pairCorr(a, b, cap)
keep = a < cap & b < cap;
R = corrcoef(a(keep), b(keep));
c = R(1, 2);
end

function net = networkNamed(learned, name)
nets = learned.networks;
if isstruct(nets)
    nets = num2cell(nets);
end
net = nets{cellfun(@(n) strcmp(n.name, name), nets)};
end

function drawNoise(rangeM, floorRel, offs, ridgeDb, Z, g8, looks, out)
st = cfardet.report.figureStyle();
fig = cfardet.report.newFigure(980, 330);
tl = tiledlayout(fig, 1, 3, 'TileSpacing', 'compact', 'Padding', 'compact');
ax = nexttile(tl);
plot(ax, rangeM, 10 * log10(floorRel), 'Color', st.measured, 'LineWidth', 1.4);
xlabel(ax, 'Range (m)');
ylabel(ax, 'Noise floor (dB, relative)');
title(ax, 'Noise floor against range');
cfardet.report.styleAxes(ax);
ax = nexttile(tl);
plot(ax, offs, ridgeDb, '-o', 'Color', st.measured, 'MarkerSize', 3, 'LineWidth', 1.4);
xlabel(ax, 'Doppler cells from zero speed');
ylabel(ax, 'Median power above floor (dB)');
title(ax, 'Zero-Doppler clutter ridge');
cfardet.report.styleAxes(ax);
ax = nexttile(tl);
z = sort(Z(:), 'descend');
n = numel(z);
k = 1:max(1, floor(0.2 * n));
semilogy(ax, z(k), k / n, 'Color', st.measured, 'LineWidth', 1.4, 'DisplayName', 'Measured');
hold(ax, 'on');
xs = linspace(0.2, 4, 200);
semilogy(ax, xs, gammainc(xs * g8, looks, 'upper'), '--', 'Color', st.muted, ...
         'LineWidth', 1.2, 'DisplayName', 'Gamma(8)');
xlim(ax, [0.5 4]);
ylim(ax, [1e-5 1]);
xlabel(ax, 'Power / median');
ylabel(ax, 'Fraction of cells above');
title(ax, 'Cells away from the ridge');
legend(ax, 'Location', 'southwest', 'Box', 'off');
cfardet.report.styleAxes(ax);
cfardet.report.saveFigure(fig, fullfile(out, 'recordings_noise.png'));
close(fig);
end
