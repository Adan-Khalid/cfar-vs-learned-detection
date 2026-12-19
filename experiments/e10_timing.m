function result = e10_timing(mode)
%E10_TIMING Processing time of each detector on maps of the recordings, one CPU thread.
%
%   result = e10_timing(mode) computes the maps of 200 frames of the example recording
%   first, then times every detector on them, interleaved frame by frame so that any
%   background load on the computer affects all of them alike:
%     candidates  local maxima from 1 to 27.6 m (shared by every detector)
%     ca, go, so  2-D CFAR over the whole map (8 looks, range edges truncated, Doppler wraps)
%     os          OS-CFAR at the candidate cells only, as in e08_recordings
%     chip        the radar-chip style detector (two 1-D passes on log power)
%     networks    each measured-format network on the whole map (CPU)
%   MATLAB runs on one computational thread while timing (maxNumCompThreads(1), restored
%   after). The relative times are the comparison; absolute times depend on the computer.
%   Writes reports/e10_timing/detectors.csv (median, mean and 90 % point in ms per map,
%   frames, release, platform) and checks.csv.
if nargin < 1
    mode = 'full';
end
rc = cfardet.settings('recordings');
sc = rc.scoring;
det = cfardet.settings('detectors');
radar = cfardet.data.radarParams();
out = cfardet.report.outDir(mode, 'e10_timing');
nFrames = 200;

% Maps first
[names, days] = cfardet.data.listRecordings();
name = rc.example_recording;
if ~ismember(name, names)
    tuning = names(ismember(days, rc.split.tuning_days));
    name = tuning{1};
end
rec = cfardet.data.openRecording(name);
files = cfardet.data.framePaths(rec.folder);
files = files(1:min(nFrames, numel(files)));
maps = cell(numel(files), 1);
for j = 1:numel(files)
    maps{j} = cfardet.data.rangeDopplerPower(cfardet.data.loadFrame(files{j}));
end
cfardet.data.closeRecording(rec);
inRange = radar.rangeAxis >= sc.min_range_m & radar.rangeAxis <= sc.max_range_m;
split = 1;
if strcmp(det.two_d.go_so_split, 'doppler')
    split = 2;
end
cfar = @(power, m, cells) cfardet.detect.cfar2d(power, m, guard=det.two_d.guard, ...
                                                train=det.two_d.train, pfa=det.design_pfa, ...
                                                looks=radar.looks, edge={'truncate', 'wrap'}, ...
                                                splitAxis=split, ...
                                                rankFraction=det.two_d.os_rank_fraction, ...
                                                cells=cells);
nets = radarNetworks();
items = [{'candidates', 'ca', 'go', 'so', 'os', 'chip'}, ...
         cellfun(@(m) m.name, nets, 'UniformOutput', false)];
ms = NaN(numel(maps), numel(items));

threads = maxNumCompThreads(1);
restore = onCleanup(@() maxNumCompThreads(threads));
for j = 0:numel(maps)                  % frame 0: one warm-up pass, not kept
    power = maps{max(j, 1)};
    secs = zeros(1, numel(items));
    t = tic;
    cand = cfardet.detect.localMaxima2d(power) & inRange;
    secs(1) = toc(t);
    whole = {'ca', 'go', 'so'};
    for m = 1:3
        t = tic;
        cfar(power, whole{m}, logical([]));
        secs(1 + m) = toc(t);
    end
    t = tic;
    cfar(power, 'os', cand);
    secs(5) = toc(t);
    t = tic;
    cfardet.detect.chipCaso(power);
    secs(6) = toc(t);
    for n = 1:numel(nets)
        t = tic;
        cfardet.learn.scoreMaps(nets{n}.net, reshape(power, [1 size(power)]), ...
                                nets{n}.config.model.input);
        secs(6 + n) = toc(t);
    end
    if j > 0
        ms(j, :) = 1000 * secs;
    end
end
clear restore;

T = table(items.', median(ms, 1).', mean(ms, 1).', prctile90(ms).', ...
          repmat(size(ms, 1), numel(items), 1), ...
          repmat({version('-release')}, numel(items), 1), ...
          repmat({computer('arch')}, numel(items), 1), ...
          'VariableNames', {'detector', 'median_ms', 'mean_ms', 'p90_ms', 'frames', ...
                            'matlab_release', 'platform'});
writetable(T, fullfile(out, 'detectors.csv'));
disp(T(:, 1:4));
os = T.median_ms(strcmp(T.detector, 'os'));
ok = all(isfinite(T.median_ms)) && numel(nets) >= 1;
detail = sprintf('%d detectors on %d maps of %s, one thread', numel(items), size(ms, 1), name);
if numel(nets) >= 1
    detail = sprintf('%s; %s takes %.1f times the median time of OS-CFAR', detail, ...
                     nets{1}.name, T.median_ms(strcmp(T.detector, nets{1}.name)) / os);
end
checks = {'Every detector timed', ok, os, 'ms per map (OS-CFAR, median)', detail};
result = cfardet.report.checkTable(checks, fullfile(out, 'checks.csv'));
end

function p = prctile90(x)
% 90 % point of each column (linear interpolation between order statistics).
x = sort(x, 1);
n = size(x, 1);
h = 1 + (n - 1) * 0.9;
lo = floor(h);
hi = min(lo + 1, n);
p = x(lo, :) + (h - lo) * (x(hi, :) - x(lo, :));
end

function nets = radarNetworks()
% The measured-format networks that e06 trained.
learned = cfardet.settings('learned');
list = learned.networks;
if isstruct(list)
    list = num2cell(list);
end
nets = {};
for i = 1:numel(list)
    file = fullfile(cfardet.repoRoot(), 'models', [list{i}.name '.mat']);
    if strcmp(list{i}.sampler, 'radar') && isfile(file)
        S = load(file, 'model');
        nets{end + 1} = S.model; %#ok<AGROW>
    end
end
end
