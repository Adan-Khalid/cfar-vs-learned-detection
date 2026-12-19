function res = cfar1d(power, method, opts)
%CFAR1D CA, GO, SO or OS-CFAR along each row of a matrix of power profiles.
%
%   res = cfardet.detect.cfar1d(power, method, Name=Value)
%   power   (batch x cells) power profiles, one per row (a row vector is one profile)
%   method  'ca', 'go', 'so' or 'os'
%   Options (defaults are the design in config/detectors.json): guard 2, train 12, pfa
%   1e-4, looks 1, rankFraction 0.75, edge 'truncate' ('wrap', 'reflect' or 'truncate'),
%   alpha [] (design-Pfa factor), cells [] (logical, same size as power: compute only there).
%   res has fields mask, threshold (Inf where not computed), background (NaN where not
%   computed) and ratio (power ./ background).
arguments
    power double
    method (1, :) char
    opts.guard (1, 1) double = 2
    opts.train (1, 1) double = 12
    opts.pfa (1, 1) double = 1e-4
    opts.looks (1, 1) double = 1
    opts.rankFraction (1, 1) double = 0.75
    opts.edge (1, :) char = 'truncate'
    opts.alpha double = []
    opts.cells logical = logical([])
end
method = lower(method);
P = power;
[B, n] = size(P);
g = opts.guard;
t = opts.train;
h = g + t;
idx = cfardet.detect.padIndex(n, h, opts.edge);
ok = idx > 0;
Xp = zeros(B, n + 2 * h);
Xp(:, ok) = P(:, idx(ok));
truncate = strcmpi(opts.edge, 'truncate');

if any(strcmp(method, {'ca', 'go', 'so'}))
    C = [zeros(B, 1), cumsum(Xp, 2)];
    s1 = sumOffsets(C, n, h, -h, -g - 1);
    s2 = sumOffsets(C, n, h, g + 1, h);
    if truncate
        Co = [0, cumsum(double(ok))];
        n1 = repmat(sumOffsets(Co, n, h, -h, -g - 1), B, 1);
        n2 = repmat(sumOffsets(Co, n, h, g + 1, h), B, 1);
    else
        n1 = t * ones(B, n);
        n2 = n1;
    end
    if strcmp(method, 'ca')
        bg = (s1 + s2) ./ (n1 + n2);
    else
        m1 = s1 ./ max(n1, 1);
        m1(n1 == 0) = NaN;
        m2 = s2 ./ max(n2, 1);
        m2(n2 == 0) = NaN;
        if strcmp(method, 'go')
            bg = max(m1, m2);          % max and min skip a NaN (missing) half
        else
            bg = min(m1, m2);
        end
    end
    if isempty(opts.alpha)
        if truncate
            a = cfardet.detect.alphaMap(method, opts.pfa, round(n1 + n2), opts.looks, ...
                                        opts.rankFraction, n1, n2);
        else
            a = cfardet.theory.alphaFor(method, opts.pfa, 2 * t, opts.looks);
        end
    else
        a = opts.alpha;
    end
    res = finish(P, bg, a, opts.cells);
    return
end

% OS: gather the training cells of every cell under test
offs = [-h:-g - 1, g + 1:h];
nr = numel(offs);
cols = 1:n;
if ~isempty(opts.cells)
    cols = find(any(opts.cells, 1));
end
pos = cols(:) + h + offs;                    % padded positions, numel(cols) x nr
vals = reshape(Xp(:, pos(:)), B, numel(cols), nr);
bg = NaN(B, n);
if truncate
    src = cols(:) + offs;                    % original positions
    valid = src >= 1 & src <= n;
    validB = repmat(reshape(valid, 1, numel(cols), nr), B, 1, 1);
    vals(~validB) = Inf;
    counts = repmat(sum(valid, 2).', B, 1);
    ks = max(1, min(counts, round(opts.rankFraction * counts)));
    sorted = sort(vals, 3);
    [bi, ci] = ndgrid(1:B, 1:numel(cols));
    stat = sorted(sub2ind(size(sorted), bi, ci, ks));
    bg(:, cols) = stat;
    if isempty(opts.alpha)
        aCols = cfardet.detect.alphaMap('os', opts.pfa, counts, opts.looks, opts.rankFraction);
        a = NaN(B, n);
        a(:, cols) = aCols;
    else
        a = opts.alpha;
    end
else
    k = cfardet.theory.defaultRank(nr, opts.rankFraction);
    sorted = sort(vals, 3);
    bg(:, cols) = sorted(:, :, k);
    if isempty(opts.alpha)
        a = cfardet.theory.alphaFor('os', opts.pfa, nr, opts.looks, k);
    else
        a = opts.alpha;
    end
end
res = finish(P, bg, a, opts.cells);
end

function s = sumOffsets(C, n, h, a, b)
%SUMOFFSETS Sum over offsets a..b around every cell, from the padded cumulative sum C.
s = C(:, (1:n) + h + b + 1) - C(:, (1:n) + h + a);
end

function res = finish(P, bg, a, cells)
th = a .* bg;
if ~isempty(cells)
    th(~cells) = Inf;
    bg(~cells) = NaN;
end
res.mask = P > th;
res.threshold = th;
res.background = bg;
res.ratio = P ./ bg;
end
