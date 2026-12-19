function P = makeScenes(spec, batch, targetCells, sinrDb, swerling)
%MAKESCENES Power of simulated scenes with known truth.
%
%   P = cfardet.sim.makeScenes(spec, batch)                     background only
%   P = cfardet.sim.makeScenes(spec, batch, cells, sinrDb, swerling)
%   P            batch x n (1-D) or batch x nRange x nDoppler (2-D)
%   targetCells  batch x nTargets x ndims, 1-based cells
%   sinrDb       scalar or batch x nTargets: target power over the mean noise-plus-clutter
%                power of its own cell, per look
%   swerling     0 (constant amplitude) or 1 (exponential power, one draw per target
%                shared by its looks); the phase is random per look.
if nargin < 3
    targetCells = [];
end
if nargin < 4
    sinrDb = 0;
end
if nargin < 5
    swerling = 1;
end
K = spec.looks;
twoD = ~isscalar(spec.shape);
if twoD
    sz = [batch spec.shape(1) spec.shape(2)];
else
    sz = [batch spec.shape];
end
V = cfardet.clutter.complexGaussian([sz K]);
if ~strcmpi(spec.clutter, 'none')
    region = cfardet.sim.clutterRegion(spec);
    C = cfardet.clutter.clutterComplex(spec.clutter, spec.clutterShape, sz, K, spec.correlation);
    if twoD
        regionB = reshape(double(region), [1 spec.shape(1) spec.shape(2)]);
    else
        regionB = reshape(double(region), [1 spec.shape]);
    end
    V = V + sqrt(10^(spec.cnrDb / 10)) * C .* regionB;
end
if ~isempty(targetCells)
    % Each target adds one complex amplitude per look to its cell. Targets are added one
    % column j at a time, so two targets in the same cell (different j) both count.
    bg = cfardet.sim.meanBackground(spec);
    nt = size(targetCells, 2);
    s = sinrDb + zeros(batch, nt);
    rows = repmat((1:batch).', 1, nt);
    if twoD
        r = targetCells(:, :, 1);
        d = targetCells(:, :, 2);
        cellBg = bg(sub2ind(size(bg), r, d));
        lin = sub2ind(sz, rows, r, d);
    else
        r = targetCells(:, :, 1);
        cellBg = reshape(bg(r), batch, nt);
        lin = sub2ind(sz, rows, r);
    end
    p = 10.^(s / 10) .* cellBg;
    if swerling == 1
        p = p .* -log(rand(batch, nt));   % one exponential draw per target, shared by its looks
    end
    plane = prod(sz);
    for look = 1:K
        amp = sqrt(p) .* exp(1i * 2 * pi * rand(batch, nt));
        for j = 1:nt
            idx = lin(:, j) + (look - 1) * plane;
            V(idx) = V(idx) + amp(:, j);
        end
    end
end
P = sum(abs(V).^2, numel(sz) + 1);
end
