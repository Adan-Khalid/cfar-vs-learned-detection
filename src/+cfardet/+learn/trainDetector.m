function [net, history] = trainDetector(cfg, sampler, checkpointFile)
%TRAINDETECTOR Train the detector network on freshly drawn scenes; resumes after a stop.
%
%   [net, history] = cfardet.learn.trainDetector(cfg, sampler, checkpointFile)
%   cfg       one network of config/learned.json (seed, model, training, calibration)
%   sampler   @(batch, withTargets, crop) returning [P, labels, mask], batch x range x Doppler;
%             crop is [] or [h w]
%   history   table with epoch, train_loss, val_loss, minutes and best (the epoch kept)
%   Adam on the weighted binary cross-entropy of the logits, with the positive cells
%   weighted by positive_weight (targets are rare) and cells with mask 0 left out. A fixed
%   validation set is drawn first from seed + 1. Training runs `epochs` epochs, or stops
%   when the validation loss has not improved for early_stop_patience epochs; there is no
%   time limit, so the result does not depend on the computer. The network of the best
%   validation epoch is returned. After every epoch the state (network, best network, Adam
%   moments, random-number state, log; well under 1 MB) is saved to checkpointFile, and a
%   copy is kept with cfardet.report.keepCopy; a call with the same file continues from
%   there (a file that cannot be read is ignored). The validation set is not saved: it is
%   drawn again from its seed, which gives the same maps.
m = cfg.model;
t = cfg.training;
crop = [];
if isfield(t, 'crop')
    crop = t.crop;
end
st = [];
if isfile(checkpointFile)
    try
        S = load(checkpointFile, 'state');
        st = S.state;
        rng(st.rngState);
        fprintf('  resuming %s after epoch %d\n', cfg.name, st.epoch);
    catch err
        fprintf('  cannot read %s (%s); training from the start\n', checkpointFile, err.message);
        st = [];
    end
end
rng(cfg.seed + 1, 'twister');
[vp, vl, vm] = drawInChunks(sampler, cfg.calibration.validation_maps);
val = struct('P', vp, 'labels', vl, 'mask', vm);
if ~isempty(st)
    rng(st.rngState);
else
    rng(cfg.seed, 'twister');
    st.net = cfardet.learn.detectorNet(m.channels, m.dilations);
    st.avg = [];
    st.avgSq = [];
    st.iteration = 0;
    st.epoch = 0;
    st.best = Inf;
    st.bestNet = st.net;
    st.bestEpoch = 0;
    st.bad = 0;
    st.minutes = 0;
    st.log = table('Size', [0 4], 'VariableTypes', repmat({'double'}, 1, 4), ...
                   'VariableNames', {'epoch', 'train_loss', 'val_loss', 'minutes'});
end
posWeight = t.positive_weight;
nBatches = floor(t.maps_per_epoch / t.batch_size);
lossFcn = @(net, X, Y, W) weightedLoss(net, X, Y, W, posWeight);
while st.epoch < t.epochs && st.bad < t.early_stop_patience
    t0 = tic;
    losses = zeros(nBatches, 1);
    for i = 1:nBatches
        [p, lab, msk] = sampler(t.batch_size, true, crop);
        [X, Y, W] = toDl(p, lab, msk, m.input);
        [loss, grad] = dlfeval(@modelGradients, st.net, X, Y, W, lossFcn);
        st.iteration = st.iteration + 1;
        [st.net, st.avg, st.avgSq] = adamupdate(st.net, grad, st.avg, st.avgSq, ...
                                                st.iteration, t.learning_rate);
        losses(i) = double(extractdata(loss));
    end
    vloss = validationLoss(st.net, val, m.input, lossFcn);
    st.epoch = st.epoch + 1;
    st.minutes = st.minutes + toc(t0) / 60;
    st.log(end + 1, :) = {st.epoch, mean(losses), vloss, round(st.minutes, 2)};
    fprintf('  %s epoch %d: train %.4f, validation %.4f (%.1f min)\n', cfg.name, st.epoch, ...
            mean(losses), vloss, st.minutes);
    if vloss < st.best
        st.best = vloss;
        st.bestNet = st.net;
        st.bestEpoch = st.epoch;
        st.bad = 0;
    else
        st.bad = st.bad + 1;
    end
    st.rngState = rng;
    state = st; %#ok<NASGU>
    save(checkpointFile, 'state');
    cfardet.report.keepCopy(checkpointFile);
end
net = st.bestNet;
history = st.log;
history.best = history.epoch == st.bestEpoch;
end

function [P, L, M] = drawInChunks(sampler, n)
% Validation maps in chunks of 16, so a large set of full-size maps fits in memory.
P = [];
L = [];
M = [];
for i = 1:16:n
    [p, l, m] = sampler(min(16, n - i + 1), true, []);
    P = cat(1, P, p);
    L = cat(1, L, l);
    M = cat(1, M, m);
end
end

function [loss, grad] = modelGradients(net, X, Y, W, lossFcn)
loss = lossFcn(net, X, Y, W);
grad = dlgradient(loss, net.Learnables);
end

function loss = weightedLoss(net, X, Y, W, posWeight)
% Binary cross-entropy with logits z: -(pw y log s(z) + (1 - y) log(1 - s(z))), weighted by
% the mask and divided by the mask sum; log s(z) = -softplus(-z), log(1 - s(z)) = -softplus(z).
z = forward(net, X);
sp = @(u) max(u, 0) + log(1 + exp(-abs(u)));
l = (posWeight * Y .* sp(-z) + (1 - Y) .* sp(z)) .* W;
loss = sum(l, 'all') / sum(W, 'all');
end

function v = validationLoss(net, val, inputMode, lossFcn)
n = size(val.P, 1);
v = 0;
chunks = 0;
for i = 1:50:n
    j = i:min(i + 49, n);
    [X, Y, W] = toDl(val.P(j, :, :), val.labels(j, :, :), val.mask(j, :, :), inputMode);
    v = v + double(extractdata(lossFcn(net, X, Y, W)));
    chunks = chunks + 1;
end
v = v / chunks;
end

function [X, Y, W] = toDl(p, lab, msk, inputMode)
% batch x H x W arrays to H x W x 1 x batch dlarrays ('SSCB').
X = cfardet.learn.networkInput(p, inputMode);
X = dlarray(permute(X, [2 3 4 1]), 'SSCB');
Y = dlarray(single(permute(lab, [2 3 4 1])), 'SSCB');
W = dlarray(single(permute(msk, [2 3 4 1])), 'SSCB');
end
