function [P, labels, mask] = radarScenes(cfg, batch, withTargets, window, floorRel)
%RADARSCENES Simulated range-Doppler maps in the format of the measured radar.
%
%   [P, labels, mask] = cfardet.sim.radarScenes(cfg, batch, withTargets, window, floorRel)
%   Maps of 128 range x 255 Doppler cells with 8 virtual channels summed in power and
%   periodic Hann windows in range and Doppler, built directly in the range-Doppler domain:
%     noise    complex Gaussian per channel, scaled by the measured noise floor along range
%              (floorRel, relative power per range cell; ones if empty), then the Hann
%              window, which for a periodic Hann window is a circular convolution of the
%              DFT cells with [-1/4, 1/2, -1/4] along each axis (docs/01_theory.md, 1.7)
%     ridge    static clutter at zero speed: complex Gaussian per range cell and channel
%              with K texture along range, stronger at near range, plus a weak spread
%              into the two neighbouring Doppler columns
%     targets  point scatterers at fractional range and Doppler positions with the exact
%              Hann-windowed response, a random direction (phase step across the 8
%              channels) and Swerling 1 power per scatterer; some targets are extended
%              (2 to 4 scatterers) or smeared in Doppler (5 to 15 scatterers)
%   cfg     settings of the scenes (config/learned.json, radar sampler): snr_db, targets
%           (min, max), ridge (cnr_db, k_shape), extended_target_probability,
%           smeared_target_probability; a range is a struct with min and max
%   window  [] for whole maps, or [r0 h d0 w] (0-based first cell, size) to build only
%           that part of every map, with a one-cell margin so the convolution is exact
%   P       batch x h x w power, labels the same size (1 at the cell nearest each
%           scatterer), mask 0 on the 3 x 3 neighbours of a labelled cell (the window
%           spreads a target there, so those cells are left out of the training loss)
nR = 128;
nD = 255;
nCh = 8;
c0 = floor(nD / 2);                      % zero speed, 0-based column
radar = cfardet.data.radarParams();
if nargin < 3 || isempty(withTargets)
    withTargets = true;
end
if nargin < 4 || isempty(window)
    window = [0 nR 0 nD];
    margin = 0;
else
    margin = 1;
end
if nargin < 5 || isempty(floorRel)
    floorRel = ones(nR, 1);
end
floorRel = floorRel(:);
r0 = window(1);
h = window(2);
d0 = window(3);
w = window(4);
if margin
    rIdx = min(max((r0 - 1:r0 + h) + 1, 1), nR);   % 1-based, clipped
    dIdx = mod(d0 - 1:d0 + w, nD) + 1;             % 1-based, circular
else
    rIdx = 1:nR;
    dIdx = 1:nD;
end
H = numel(rIdx);
W = numel(dIdx);
x = single(cfardet.clutter.complexGaussian([batch H W nCh]));
x = x .* reshape(sqrt(floorRel(rIdx)), 1, H, 1, 1);

% Static clutter ridge at zero speed, before the Hann windows
rc = cfg.ridge;
rangeM = max(radar.rangeAxis, 1);
for b = 1:batch
    cnr = 10^(draw(rc.cnr_db) / 10);
    tau = cfardet.clutter.kTexture(draw(rc.k_shape), [nR 1]);
    slope = 2 * rand();                                % stronger ridge at near range
    prof = cnr * tau .* (rangeM / 5).^(-slope) .* floorRel;
    prof = prof(rIdx);
    ridge = cfardet.clutter.complexGaussian([H nCh]) .* sqrt(prof);
    spread = cfardet.clutter.complexGaussian([H nCh 2]) .* sqrt(0.01 * prof);
    for k = -1:1
        cols = find(dIdx - 1 == mod(c0 + k, nD));
        for col = cols
            if k == 0
                add = ridge;
            else
                add = spread(:, :, (k + 3) / 2);
            end
            x(b, :, col, :) = x(b, :, col, :) + reshape(add, 1, H, 1, nCh);
        end
    end
end
x = hannCells(hannCells(x, 2), 3);
if margin
    x = x(:, 2:end - 1, 2:end - 1, :);
end

labels = zeros(batch, h, w, 'single');
if withTargets
    for b = 1:batch
        nt = randi([cfg.targets.min cfg.targets.max]);
        if margin
            nt = ceil(nt * h * w / (nR * nD));
        end
        rs = [];
        ds = [];
        amp = [];
        steer = zeros(0, nCh);
        for t = 1:nt
            [r1, d1, a1, s1] = scatterers(cfg, window, radar, floorRel, nR, nD, nCh, c0);
            rs = [rs; r1]; %#ok<AGROW>
            ds = [ds; d1]; %#ok<AGROW>
            amp = [amp; a1]; %#ok<AGROW>
            steer = [steer; s1]; %#ok<AGROW>
        end
        if isempty(rs)
            continue
        end
        n = numel(rs);
        rr = windowedTone(rs, nR);                         % n x nR
        rr = rr(:, r0 + 1:r0 + h);
        dd = fftshift(windowedTone(ds - c0, nD), 2);       % n x nD
        dd = dd(:, mod(d0:d0 + w - 1, nD) + 1);
        dsCh = reshape(amp .* dd, n, w, 1) .* reshape(steer, n, 1, nCh);
        x(b, :, :, :) = x(b, :, :, :) + reshape(rr.' * reshape(dsCh, n, w * nCh), 1, h, w, nCh);
        ri = round(rs) - r0;
        di = mod(round(ds) - d0, nD);
        ok = ri >= 0 & ri < h & di >= 0 & di < w;
        labels(sub2ind([batch h w], b * ones(nnz(ok), 1), ri(ok) + 1, di(ok) + 1)) = 1;
    end
end
P = single(sum(abs(x).^2, 4));
near = false(size(labels));
for dr = -1:1
    for dc = -1:1
        near = near | circshift(labels > 0, [0 dr dc]);
    end
end
mask = ones(size(labels), 'single');
mask(near & labels == 0) = 0;
end

function y = hannCells(x, dim)
% Periodic Hann window applied in the DFT domain: [-1/4, 1/2, -1/4], circular.
y = 0.5 * x - 0.25 * circshift(x, 1, dim) - 0.25 * circshift(x, -1, dim);
end

function R = windowedTone(pos, n)
% DFT (divided by the window sum) of Hann-windowed tones at fractional 0-based bins pos.
w = 0.5 - 0.5 * cos(2 * pi * (0:n - 1) / n);
t = 0:n - 1;
R = fft(w .* exp(2i * pi * pos(:) * t / n), [], 2) / sum(w);
end

function v = draw(d)
% A number, or a uniform draw from a struct with fields min and max.
if isstruct(d)
    v = d.min + (d.max - d.min) * rand();
else
    v = d;
end
end

function [rs, ds, amp, steer] = scatterers(cfg, window, radar, floorRel, nR, nD, nCh, c0)
% Range and Doppler positions (0-based, fractional), complex amplitudes and steering
% vectors of one target's scatterers; empty when the window holds no allowed speed.
rs = [];
ds = [];
amp = [];
steer = zeros(0, nCh);
lo = max(5, window(1));
hi = min(122, window(1) + window(2) - 1);
rc = lo + (hi - lo) * rand();
cols = mod(window(3):window(3) + window(4) - 1, nD);
speeds = (cols - c0) * 2 * radar.vMax / nD;
allowed = cols(abs(speeds) >= 0.4 & abs(speeds) <= 7.9);
if isempty(allowed)
    return
end
dc = allowed(randi(numel(allowed))) + rand() - 0.5;
if rand() < getOr(cfg, 'smeared_target_probability', 0)
    % Doppler-smeared target (limbs, wheels, acceleration): 5 to 15 scatterers at one
    % range spread over 8 to 40 Doppler cells (0.5 to 2.5 m/s)
    n = randi([5 15]);
    width = 8 + 32 * rand();
    rs = min(max(rc + rand(n, 1) - 0.5, 2), nR - 3);
    ds = dc + (rand(n, 1) - 0.5) * width;
else
    n = 1;
    if rand() < getOr(cfg, 'extended_target_probability', 0)
        n = randi([2 4]);
    end
    rs = min(max(rc + (3 * rand(n, 1) - 1.5) * (n > 1), 2), nR - 3);
    ds = dc + (16 * rand(n, 1) - 8) * (n > 1);
end
snr = 10^(draw(cfg.snr_db) / 10);
% SNR is the peak-cell target power over the windowed noise power there (0.375 x floor)
pEach = snr * 0.375 * floorRel(round(rs) + 1) / n;
pEach = pEach .* -log(rand(n, 1));                  % Swerling 1 per scatterer
amp = sqrt(pEach) .* exp(2i * pi * rand(n, 1));
theta = (100 * rand() - 50) * pi / 180;
steer = repmat(exp(1i * pi * (0:nCh - 1) * sin(theta)), n, 1);
end

function v = getOr(s, name, default)
if isfield(s, name)
    v = s.(name);
else
    v = default;
end
end
