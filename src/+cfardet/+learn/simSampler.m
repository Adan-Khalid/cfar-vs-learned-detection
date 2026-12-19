function [P, labels, mask] = simSampler(cfg, batch, withTargets)
%SIMSAMPLER Random one-look training scenes for the simulation-study network.
%   [P, labels, mask] = cfardet.learn.simSampler(cfg, batch, withTargets), with cfg the
%   scenes section of a network in config/learned.json. Each map draws its own background:
%   noise only, K clutter or Weibull clutter in the proportions of clutter_mix, with shape
%   and CNR drawn from their ranges; K texture is independent or shared along range with
%   equal chance, and with probability edge_probability the clutter covers only part of
%   the map (a range edge or a Doppler band). Then 0 to targets.max targets at random cells
%   with SINR drawn from snr_db and Swerling 0 or 1 with equal chance. P, labels (1 at each
%   target cell) and mask (all ones) are batch x range x Doppler.
if nargin < 3
    withTargets = true;
end
shape = cfg.map_shape;
P = zeros([batch shape], 'single');
labels = zeros([batch shape], 'single');
mix = cfg.clutter_mix;
kinds = fieldnames(mix);
probs = cellfun(@(k) mix.(k), kinds);
cdf = cumsum(probs(:)) / sum(probs);
for b = 1:batch
    kind = kinds{find(rand() <= cdf, 1)};
    spec = randomSpec(cfg, kind, shape);
    nt = 0;
    if withTargets
        nt = randi([cfg.targets.min cfg.targets.max]);
    end
    if nt > 0
        cells = [randi(shape(1), nt, 1), randi(shape(2), nt, 1)];
        sinr = cfg.snr_db.min + (cfg.snr_db.max - cfg.snr_db.min) * rand(1, nt);
        sw = randi([0 1]);
        P(b, :, :) = cfardet.sim.makeScenes(spec, 1, reshape(cells, 1, nt, 2), sinr, sw);
        labels(sub2ind([batch shape], b * ones(nt, 1), cells(:, 1), cells(:, 2))) = 1;
    else
        P(b, :, :) = cfardet.sim.makeScenes(spec, 1);
    end
end
mask = ones(size(labels), 'single');
end

function spec = randomSpec(cfg, kind, shape)
looks = 1;
if isfield(cfg, 'looks')
    looks = cfg.looks;
end
if strcmp(kind, 'none')
    spec = cfardet.sim.sceneSpec(shape, looks=looks);
    return
end
if strcmp(kind, 'k')
    clutterShape = draw(cfg.k_shape);
else
    clutterShape = draw(cfg.weibull_shape);
end
correlation = 'independent';
if strcmp(kind, 'k') && rand() < 0.5
    correlation = 'range';
end
region = 'full';
edgeAt = 1;
band = [1 0];
if rand() < cfg.edge_probability
    if rand() < 0.5
        region = 'range_edge';
        edgeAt = randi([9 shape(1) - 8]);
    else
        region = 'doppler_band';
        band = [randi(shape(2)), randi([2 11])];
    end
end
spec = cfardet.sim.sceneSpec(shape, looks=looks, clutter=kind, clutterShape=clutterShape, ...
                             cnrDb=draw(cfg.cnr_db), correlation=correlation, ...
                             region=region, edgeAt=edgeAt, band=band);
end

function v = draw(d)
% A number, or a draw from a struct with min and max (log-uniform if log_uniform is true).
if ~isstruct(d)
    v = d;
elseif isfield(d, 'log_uniform') && d.log_uniform
    v = exp(log(d.min) + (log(d.max) - log(d.min)) * rand());
else
    v = d.min + (d.max - d.min) * rand();
end
end
