function result = run_budget(mode)
%RUN_BUDGET Time the costly parts on this computer and predict how long the full run takes.
%
%   result = run_budget('quick') times one unit of every costly part of the full run:
%   drawing a training scene, one training step of the network, scoring maps with it, each
%   CFAR detector on a simulated map and on a map of the recordings' size, and turning a
%   raw frame into a range-Doppler map. Each unit cost is multiplied by the counts in the
%   settings to predict the minutes of each step of run_all('full'). The steps e01 to e04
%   are predicted from their own seconds in this quick run (progress_log.csv) times the
%   largest ratio of full to quick trial counts in their settings, which is an upper
%   bound. Training is predicted for every epoch; early stopping can only shorten it.
%   Network timings need the Deep Learning Toolbox; without it those rows stay empty.
%   Writes reports/quick/budget/: unit_costs.csv (seconds per unit; threads and candidates
%   are counts), predicted_full_run.csv and checks.csv.
if nargin < 1
    mode = 'quick';
end
out = cfardet.report.outDir(mode, 'budget');
learned = cfardet.settings('learned');
nets = learned.networks;
if isstruct(nets)
    nets = num2cell(nets);
end
names = cellfun(@(c) c.name, nets, 'UniformOutput', false);
simCfg = nets{find(strcmp(names, 'cnn_sim'), 1)};
radCfg = nets{find(strcmp(names, 'cnn_radar'), 1)};
deep = ~isempty(which('dlnetwork'));
rng(1, 'twister');

% ---------------------------------------------------------------- unit costs (seconds)
u = struct();
u.threads = maxNumCompThreads;
[P, L, M] = cfardet.learn.simSampler(simCfg.scenes, 32, true);
u.sim_scene = timeIt(@() cfardet.learn.simSampler(simCfg.scenes, 32, true)) / 32;
u.input_log_median = timeIt(@() cfardet.learn.networkInput(P, 'log_median')) / 32;
u.input_log_cfar = timeIt(@() cfardet.learn.networkInput(P, 'log_cfar')) / 32;
crop = radCfg.training.crop;
window = [0 crop(1) 0 crop(2)];
flat = ones(128, 1);
[Pc, Lc, Mc] = cfardet.sim.radarScenes(radCfg.scenes, 16, true, window, flat);
u.radar_crop = timeIt(@() cfardet.sim.radarScenes(radCfg.scenes, 16, true, window, flat)) / 16;
Pf = cfardet.sim.radarScenes(radCfg.scenes, 4, true, [], flat);
u.radar_map = timeIt(@() cfardet.sim.radarScenes(radCfg.scenes, 4, true, [], flat)) / 4;

methods = {'ca', 'go', 'so', 'os'};
m0 = learned.interior_margin;
inner = false(64, 64);
inner(m0 + 1:end - m0, m0 + 1:end - m0) = true;
x = double(reshape(P(1, :, :), 64, 64));
u.cfar_sim_ca_doppler = timeIt(@() cfardet.detect.cfar1d(x, 'ca', edge='wrap', alpha=1));
u.cfar_sim_logt = timeIt(@() cfardet.detect.logt2d(x));
rec = double(reshape(Pf(1, :, :), 128, 255));
% On the recordings every detector decides on the local maxima only (OS works on those
% cells alone; CA, GO and SO cost a whole map).
cand = cfardet.detect.localMaxima2d(rec);
u.candidates = sum(cand(:));
for i = 1:numel(methods)
    m = methods{i};
    u.(['cfar_sim_' m]) = timeIt(@() cfardet.detect.cfar2d(x, m, edge={'wrap', 'wrap'}, ...
                                                           alpha=1, cells=inner));
    u.(['cfar_rec_' m]) = timeIt(@() cfardet.detect.cfar2d(rec, m, looks=8, alpha=1, ...
                                                           cells=cand));
end
u.chip_rec = timeIt(@() cfardet.detect.chipCaso(rec));
four = false(64, 64);
four(sub2ind([64 64], [17 17 49 49], [17 49 17 49])) = true;
u.cfar_sim_4cells = timeIt(@() cfardet.detect.cfar2d(x, 'os', edge={'wrap', 'wrap'}, ...
                                                     alpha=1, cells=four));
adcData = complex(randn(128, 255, 4, 2, 'single'), randn(128, 255, 4, 2, 'single'));
frameFile = [tempname() '.mat'];
save(frameFile, 'adcData');
cleanFrame = onCleanup(@() delete(frameFile));
u.frame_load = timeIt(@() cfardet.data.loadFrame(frameFile));
u.frame_map = timeIt(@() cfardet.data.rangeDopplerPower(adcData));

[u.train_step_sim, u.train_step_radar, u.score_sim, u.score_rec] = deal(NaN);
if deep
    try
        net = cfardet.learn.detectorNet(simCfg.model.channels, simCfg.model.dilations);
        u.train_step_sim = timeIt(@() trainStep(net, P, L, M, 'log_median', ...
                                                simCfg.training.positive_weight));
        u.train_step_radar = timeIt(@() trainStep(net, Pc, Lc, Mc, 'log_median', ...
                                                  radCfg.training.positive_weight));
        u.score_sim = timeIt(@() cfardet.learn.scoreMaps(net, P, 'log_median')) / 32;
        u.score_rec = timeIt(@() cfardet.learn.scoreMaps(net, Pf, 'log_median')) / 4;
    catch err
        % The CPU timings above stay; the network steps are then not predicted.
        fprintf('budget: network timing failed: %s\n', err.message);
    end
end
f = fieldnames(u);
U = table(f, cellfun(@(k) u.(k), f), 'VariableNames', {'item', 'value'});
writetable(U, fullfile(out, 'unit_costs.csv'));

% ---------------------------------------------------------------- predicted minutes
rows = {};
quickSecs = quickSeconds();
scaled = {'design', '', {}
          'tests', '', {}
          'e01_theory', 'theory', {}
          'e02_clutter', 'clutter', {'tail_samples'}
          'e03_edges', 'edges', {}
          'e04_drift', 'clutter', {'cells_per_condition', 'target_profiles'}};
for i = 1:size(scaled, 1)
    r = trialRatio(scaled{i, 2}, scaled{i, 3});
    s = NaN;
    if isKey(quickSecs, scaled{i, 1})
        s = quickSecs(scaled{i, 1});
    end
    rows(end + 1, :) = {scaled{i, 1}, s * r / 60, ...
                        sprintf('quick-run seconds x %g (largest full/quick trial ratio)', ...
                                r)}; %#ok<AGROW>
end
rows(end + 1, :) = {'fetch_data', NaN, ['download of 15.8 GB, not timed here (run_all ' ...
                                        'logs it as fetch_data); each step then unpacks ' ...
                                        'the recordings it reads, one at a time']};

pth = cfardet.paths();
frames = pth.recordings.radar_frames;
tuningShare = 12 / 22;
noiseFrames = frames * tuningShare / 30;
rows(end + 1, :) = {'e05_noise', noiseFrames * (u.frame_load + u.frame_map) / 60, ...
                    sprintf('%.0f frames x (load + map)', noiseFrames)};

total6 = struct('sim', 0, 'radar', 0);
for i = 1:numel(nets)
    c = nets{i};
    t = c.training;
    nb = floor(t.maps_per_epoch / t.batch_size);
    if strcmp(c.sampler, 'radar')
        draw = u.radar_crop;
        stepCost = u.train_step_radar * t.batch_size / size(Pc, 1);
        valDraw = u.radar_map;
        score = u.score_rec;
    else
        draw = u.sim_scene;
        stepCost = u.train_step_sim * t.batch_size / size(P, 1);
        valDraw = u.sim_scene;
        score = u.score_sim;
        if strcmp(c.model.input, 'log_cfar')
            stepCost = stepCost + t.batch_size * (u.input_log_cfar - u.input_log_median);
            score = score + u.input_log_cfar - u.input_log_median;
        end
    end
    perEpoch = nb * (t.batch_size * draw + stepCost) + c.calibration.validation_maps * score;
    once = c.calibration.validation_maps * valDraw + c.calibration.maps * (valDraw + score);
    secs = t.epochs * perEpoch + once;
    total6.(c.sampler) = total6.(c.sampler) + secs;
    stepName = 'e06_train';
    if strcmp(c.sampler, 'radar')
        stepName = 'e06_train_radar';
    end
    rows(end + 1, :) = {[stepName ': ' c.name], secs / 60, ...
                        sprintf('%d epochs x %d steps of %d maps, every epoch run', ...
                                t.epochs, nb, t.batch_size)}; %#ok<AGROW>
end
rows(end + 1, :) = {'e06_train', total6.sim / 60, 'sum of the simulation-study networks'};

cs = cfardet.settings('compare_sim');
nNets = numel(cs.networks) + numel(cs.repeat_networks);
nPfaMaps = ceil(cs.cells_per_condition / sum(inner(:)));
nLevels = numel(cs.sinr_db.start:cs.sinr_db.step:cs.sinr_db.stop);
nPdMaps = cs.targets_per_level * nLevels / size(cs.target_cells, 1);
cfarSim = sum(cellfun(@(m) u.(['cfar_sim_' m]), [methods {'ca_doppler', 'logt'}]));
% With targets, OS works on the target cells only; CA, GO and SO cost a whole map anyway.
cfarTargets = cfarSim - u.cfar_sim_os + u.cfar_sim_4cells;
perCondition = nPfaMaps * (u.sim_scene + cfarSim + nNets * u.score_sim) + ...
    nPdMaps * (u.sim_scene + cfarTargets + nNets * u.score_sim);
nCalMaps = simCfg.calibration.maps;        % shared calibration, and log-t in noise
thresholds = nCalMaps * (u.sim_scene + cfarSim + u.score_sim) + ...
    cs.logt_design_maps * (u.sim_scene + u.cfar_sim_logt);
rows(end + 1, :) = {'e07_compare_sim', ...
                    (numel(cs.conditions) * perCondition + thresholds) / 60, ...
                    sprintf(['%d conditions x (%d target-free maps + %d maps with targets) ' ...
                             '+ %d maps for thresholds'], numel(cs.conditions), nPfaMaps, ...
                            nPdMaps, nCalMaps + cs.logt_design_maps)};

rc = cfardet.settings('recordings');
sp = rc.split;
recFrames = frames * (tuningShare / sp.tuning_frame_step + ...
                      (1 - tuningShare) / sp.test_frame_step);
radarNets = sum(strcmp(cellfun(@(c) c.sampler, nets, 'UniformOutput', false), 'radar'));
cfarRec = sum(cellfun(@(m) u.(['cfar_rec_' m]), methods));
perFrame = u.frame_load + u.frame_map + cfarRec + u.chip_rec + radarNets * u.score_rec;
rows(end + 1, :) = {'e06_train_radar', total6.radar / 60, ...
                    'sum of the measured-format networks'};
rows(end + 1, :) = {'e08_recordings', recFrames * perFrame / 60, ...
                    sprintf(['%.0f frames x (load, map, 4 CFAR, chip-style, %d networks); ' ...
                             'unpacking each recording comes on top'], recFrames, radarNets)};
for s = {'e09_recordings_checks', 'e10_timing', 'e11_visuals', 'e11_visuals_recordings'}
    rows(end + 1, :) = {s{1}, NaN, 'not timed here (reads earlier results)'}; %#ok<AGROW>
end
T = cell2table(rows, 'VariableNames', {'step', 'predicted_minutes', 'basis'});
writetable(T, fullfile(out, 'predicted_full_run.csv'));
known = T.predicted_minutes(~contains(T.step, ':'));
fprintf('\nPredicted full run on this computer (%d threads):\n', u.threads);
disp(T(:, 1:2));
fprintf('Total of the timed steps: %.0f minutes\n', sum(known, 'omitnan'));

needed = ~ismember(T.step, {'fetch_data', 'e09_recordings_checks', 'e10_timing', ...
                            'e11_visuals', 'e11_visuals_recordings'});
if ~deep
    needed = needed & ~startsWith(T.step, {'e06', 'e07', 'e08'});
end
ok = all(isfinite(T.predicted_minutes(needed)));
detail = 'sum of the timed steps; upper bound for e01 to e04 and for training';
if ~ok
    detail = ['no prediction for ' strjoin(T.step(needed & ~isfinite(T.predicted_minutes)), ...
                                           ', ') ' (a quick step that did not pass, or ' ...
              'a network timing that failed)'];
end
checks = {'Full-run time predicted', ok, sum(known, 'omitnan'), 'minutes', detail};
result = cfardet.report.checkTable(checks, fullfile(out, 'checks.csv'));
end

function t = timeIt(f, reps)
% Median seconds of reps calls after one warm-up call.
if nargin < 2
    reps = 3;
end
f();
s = zeros(reps, 1);
for i = 1:reps
    t0 = tic;
    f();
    s(i) = toc(t0);
end
t = median(s);
end

function trainStep(net, P, L, M, inputMode, posWeight)
% One gradient and Adam step on a batch, as in cfardet.learn.trainDetector.
X = dlarray(permute(cfardet.learn.networkInput(P, inputMode), [2 3 4 1]), 'SSCB');
Y = dlarray(single(permute(L, [2 3 4 1])), 'SSCB');
W = dlarray(single(permute(M, [2 3 4 1])), 'SSCB');
[~, grad] = dlfeval(@lossAndGradient, net, X, Y, W, posWeight);
adamupdate(net, grad, [], [], 1, 1e-3);
end

function [loss, grad] = lossAndGradient(net, X, Y, W, posWeight)
z = forward(net, X);
sp = @(v) max(v, 0) + log(1 + exp(-abs(v)));
loss = sum((posWeight * Y .* sp(-z) + (1 - Y) .* sp(z)) .* W, 'all') / sum(W, 'all');
grad = dlgradient(loss, net.Learnables);
end

function r = trialRatio(name, fields)
% Largest ratio of full to quick counts among the given fields (all if empty).
r = 1;
if isempty(name)
    return
end
cfg = cfardet.settings(name);
sz = cfg.sizes;
if isempty(fields)
    fields = intersect(fieldnames(sz.full), fieldnames(sz.quick));
end
for i = 1:numel(fields)
    a = sz.full.(fields{i});
    b = sz.quick.(fields{i});
    if isnumeric(a) && isscalar(a) && isscalar(b) && b > 0
        r = max(r, a / b);
    end
end
end

function m = quickSeconds()
% Seconds of the last real (not cached) run of each step in reports/quick/progress_log.csv.
m = containers.Map();
file = fullfile(cfardet.report.outDir('quick'), 'progress_log.csv');
if ~isfile(file)
    return
end
T = readtable(file, 'TextType', 'char', 'Delimiter', ',');
T = T(strcmp(T.status, 'PASS'), :);
for i = 1:height(T)
    m(T.step{i}) = T.seconds(i);
end
end
