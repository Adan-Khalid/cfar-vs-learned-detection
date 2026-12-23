function result = e06_train_cnn(mode, family)
%E06_TRAIN_CNN Train the detector networks of config/learned.json and set their thresholds.
%
%   result = e06_train_cnn(mode, family) trains the networks of one family: 'sim' (the
%   simulation-study networks, one look on 64 x 64 maps; needs no recordings) or 'radar'
%   (the measured-format networks, whose noise follows the floor measured by e05). Each
%   network is trained on scenes drawn on the fly (nothing is stored but the seed); then its
%   score threshold is set on target-free calibration maps drawn from a seed of their own,
%   so that the pooled false-alarm rate of the counted cells is calibration.target_pfa.
%   Counted cells: the interior of the map (10 cells from every border) for the
%   simulation-study networks; the cells scored on the recordings (1 to 27.6 m,
%   |v| >= 0.3 m/s) for the measured-format networks.
%   Writes models/<name>.mat (network, threshold, settings; git-ignored) and, per family,
%   reports/e06_train/ ('sim') or reports/e06_train_radar/ ('radar'): <name>_training.csv
%   per network, networks.csv and checks.csv.
%   Training saves its state after every epoch (run/e06/), and a finished network is kept
%   while its settings are unchanged, so a stopped run carries on. Needs the Deep Learning
%   Toolbox; runs on the CPU.
if nargin < 1
    mode = 'full';
end
if nargin < 2
    family = 'sim';
end
learned = cfardet.settings('learned');
nets = learned.networks;
if isstruct(nets)
    nets = num2cell(nets);
end
nets = nets(cellfun(@(c) strcmp(c.sampler, family), nets));
if isempty(nets)
    error('e06:family', 'no network of family ''%s'' in config/learned.json', family);
end
stepName = 'e06_train';
if strcmp(family, 'radar')
    stepName = 'e06_train_radar';
end
out = cfardet.report.outDir(mode, stepName);
modelDir = fullfile(cfardet.repoRoot(), 'models');
runDir = fullfile(cfardet.repoRoot(), 'run', 'e06');
for d = {modelDir, runDir}
    if ~isfolder(d{1})
        mkdir(d{1});
    end
end
floorRel = ones(128, 1);
if strcmp(family, 'radar')
    floorRel = measuredFloor(mode);
end
rows = cell(numel(nets), 11);
checks = cell(numel(nets) + 1, 5);
t0 = tic;
for i = 1:numel(nets)
    cfg = nets{i};
    key = jsonencode(cfg);
    if strcmp(cfg.sampler, 'radar')
        key = [key sprintf('%.6g,', floorRel)]; %#ok<AGROW>
    end
    key = cfardet.report.partKey(key);
    modelFile = fullfile(modelDir, [cfg.name '.mat']);
    S = struct('model', struct('key', ''));
    if isfile(modelFile)
        try
            S = load(modelFile, 'model');
        catch err
            fprintf('e06: cannot read %s (%s); training again\n', modelFile, err.message);
        end
        if strcmp(S.model.key, key)
            fprintf('e06: %s already trained with these settings\n', cfg.name);
            model = S.model;
            rows(i, :) = infoRow(model);
            checks(i, :) = checkRow(model);
            continue
        end
    end
    fprintf('e06: training %s\n', cfg.name);
    sampler = makeSampler(cfg, floorRel);
    % The checkpoint name carries the settings key, so a state saved with other settings
    % (for example a copy restored from an earlier run) is never resumed.
    checkpoint = fullfile(runDir, sprintf('%s_%s_checkpoint.mat', cfg.name, key));
    [net, history] = cfardet.learn.trainDetector(cfg, sampler, checkpoint);
    writetable(history, fullfile(out, [cfg.name '_training.csv']));

    % Threshold from target-free calibration maps, drawn from a seed of their own
    rng(cfg.seed + 2, 'twister');
    shape = cfg.scenes.map_shape;
    cal = calibrationMask(cfg, shape, learned.interior_margin);
    nCal = cfg.calibration.maps;
    chunk = 50;
    if strcmp(cfg.sampler, 'radar')
        chunk = 16;
    end
    scores = cell(ceil(nCal / chunk), 1);
    for j = 1:chunk:nCal
        P = sampler(min(chunk, nCal - j + 1), false, []);
        Z = cfardet.learn.scoreMaps(net, P, cfg.model.input);
        Z = reshape(Z, size(Z, 1), []);
        scores{(j - 1) / chunk + 1} = Z(:, cal(:));
    end
    scores = cat(1, scores{:});
    thr = cfardet.learn.calibrateThreshold(scores, cfg.calibration.target_pfa);

    model = struct();
    model.name = cfg.name;
    model.net = net;
    model.threshold = thr;
    model.config = cfg;
    model.key = key;
    model.parameters = sum(cellfun(@numel, net.Learnables.Value));
    model.receptiveField = 1 + 2 * sum(cfg.model.dilations);
    model.bestEpoch = history.epoch(history.best);
    model.epochsRun = height(history);
    model.trainingMinutes = history.minutes(end);
    model.calibrationCells = numel(scores);
    save(modelFile, 'model');
    cfardet.report.keepCopy(modelFile, fullfile(out, [cfg.name '_training.csv']));
    rows(i, :) = infoRow(model);
    checks(i, :) = checkRow(model);
    fprintf('e06: %s done, threshold %.4f, best epoch %d of %d (%.0f s)\n', cfg.name, thr, ...
            model.bestEpoch, model.epochsRun, toc(t0));
    if isfile(checkpoint)
        delete(checkpoint);
    end
end
T = cell2table(rows, 'VariableNames', {'name', 'seed', 'parameters', 'receptive_field', ...
                                       'best_epoch', 'epochs_run', 'training_minutes', ...
                                       'threshold_logit', 'calibration_maps', ...
                                       'calibration_cells', 'target_pfa'});
writetable(T, fullfile(out, 'networks.csv'));
design = 9457;
checks(end, :) = {'Parameters match the design', all(T.parameters == design), ...
                  T.parameters(1), 'parameters', ...
                  sprintf('%d per network (design/design_calculations.m)', design)};
result = cfardet.report.checkTable(checks, fullfile(out, 'checks.csv'));
end

function r = infoRow(model)
c = model.config;
r = {model.name, c.seed, model.parameters, model.receptiveField, model.bestEpoch, ...
     model.epochsRun, model.trainingMinutes, model.threshold, c.calibration.maps, ...
     model.calibrationCells, c.calibration.target_pfa};
end

function r = checkRow(model)
rule = sprintf('best epoch %d of %d; threshold from %d target-free cells', model.bestEpoch, ...
               model.epochsRun, model.calibrationCells);
r = {sprintf('%s trained and calibrated', model.name), isfinite(model.threshold), ...
     model.threshold, 'logit', rule};
end

function sampler = makeSampler(cfg, floorRel)
if strcmp(cfg.sampler, 'radar')
    sampler = @(batch, withTargets, crop) radarSample(cfg.scenes, batch, withTargets, crop, ...
                                                      floorRel);
else
    sampler = @(batch, withTargets, crop) cfardet.learn.simSampler(cfg.scenes, batch, ...
                                                                   withTargets);
end
end

function [P, labels, mask] = radarSample(scenes, batch, withTargets, crop, floorRel)
% Whole maps, or a crop of size crop = [h w] at one random place shared by the batch.
window = [];
if ~isempty(crop)
    window = [randi([0 128 - crop(1)]), crop(1), randi([0 254]), crop(2)];
end
[P, labels, mask] = cfardet.sim.radarScenes(scenes, batch, withTargets, window, floorRel);
end

function m = calibrationMask(cfg, shape, margin)
% Cells counted for the threshold: the interior (simulation study) or the cells scored on
% the recordings (measured format).
if strcmp(cfg.sampler, 'radar')
    radar = cfardet.data.radarParams();
    rc = cfardet.settings('recordings');
    sc = rc.scoring;
    rr = radar.rangeAxis >= sc.min_range_m & radar.rangeAxis <= sc.max_range_m;
    vv = abs(radar.speedAxis) >= sc.moving_detection_mps;
    m = rr & vv;
else
    m = false(shape);
    m(margin + 1:end - margin, margin + 1:end - margin) = true;
end
end

function f = measuredFloor(mode)
% Noise floor along range from e05 (ones if e05 has not run, as in the tests).
file = fullfile(cfardet.report.outDir(mode, 'e05_noise'), 'noise_floor.csv');
if isfile(file)
    T = readtable(file);
    f = T.floor_rel;
else
    f = ones(128, 1);
end
end
