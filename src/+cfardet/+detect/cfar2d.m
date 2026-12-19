function res = cfar2d(power, method, opts)
%CFAR2D CA, GO, SO or OS-CFAR on one range-Doppler power map (rows range, columns Doppler).
%
%   res = cfardet.detect.cfar2d(power, method, Name=Value)
%   Options (defaults are the design in config/detectors.json): guard [2 2], train [8 4]
%   (cells on each side, [range Doppler]), pfa 1e-4, looks 1, rankFraction 0.75, edge
%   {'truncate', 'wrap'} (range, Doppler), splitAxis 1 (GO/SO halves along range; 2 along
%   Doppler), alpha [], cells [].
%   GO and SO leave out the cells level with the CUT on the split axis, so both halves
%   have the same size.
arguments
    power (:, :) double
    method (1, :) char
    opts.guard (1, 2) double = [2 2]
    opts.train (1, 2) double = [8 4]
    opts.pfa (1, 1) double = 1e-4
    opts.looks (1, 1) double = 1
    opts.rankFraction (1, 1) double = 0.75
    opts.edge = {'truncate', 'wrap'}
    opts.splitAxis (1, 1) double {mustBeMember(opts.splitAxis, [1 2])} = 1
    opts.alpha double = []
    opts.cells logical = logical([])
end
method = lower(method);
edge = opts.edge;
if ischar(edge) || isstring(edge)
    edge = {char(edge), char(edge)};
end
P = power;
[nr, nd] = size(P);
g = opts.guard;
t = opts.train;
h = g + t;
ir = cfardet.detect.padIndex(nr, h(1), edge{1});
id = cfardet.detect.padIndex(nd, h(2), edge{2});
okr = ir > 0;
okd = id > 0;
Xp = zeros(nr + 2 * h(1), nd + 2 * h(2));
Xp(okr, okd) = P(ir(okr), id(okd));
truncate = any(strcmpi(edge, 'truncate'));
ntr = cfardet.detect.nTraining2d(g, t);

if any(strcmp(method, {'ca', 'go', 'so'}))
    sums = rectSums(integral2d(Xp), method, nr, nd, g, h, opts.splitAxis);
    if truncate
        O = zeros(size(Xp));
        O(okr, okd) = 1;
        cnts = rectSums(integral2d(O), method, nr, nd, g, h, opts.splitAxis);
    elseif strcmp(method, 'ca')
        cnts = {ntr * ones(nr, nd)};
    else
        nh = cfardet.detect.halves2d(g, t, opts.splitAxis);
        cnts = {nh * ones(nr, nd), nh * ones(nr, nd)};
    end
    if strcmp(method, 'ca')
        bg = sums{1} ./ cnts{1};
    else
        m1 = sums{1} ./ max(cnts{1}, 1);
        m1(cnts{1} == 0) = NaN;
        m2 = sums{2} ./ max(cnts{2}, 1);
        m2(cnts{2} == 0) = NaN;
        if strcmp(method, 'go')
            bg = max(m1, m2);
        else
            bg = min(m1, m2);
        end
    end
    if isempty(opts.alpha)
        if truncate
            if strcmp(method, 'ca')
                a = cfardet.detect.alphaMap('ca', opts.pfa, round(cnts{1}), opts.looks, ...
                                            opts.rankFraction);
            else
                a = cfardet.detect.alphaMap(method, opts.pfa, round(cnts{1} + cnts{2}), ...
                                            opts.looks, ...
                                            opts.rankFraction, round(cnts{1}), round(cnts{2}));
            end
        elseif strcmp(method, 'ca')
            a = cfardet.theory.alphaFor('ca', opts.pfa, ntr, opts.looks);
        else
            a = cfardet.theory.alphaFor(method, opts.pfa, 2 * cnts{1}(1), opts.looks);
        end
    else
        a = opts.alpha;
    end
    res = finish(P, bg, a, opts.cells);
    return
end

% OS: the training cells of each cell under test
[ro, dc] = find(cfardet.detect.ringMask2d(g, t));
ro = ro.' - (h(1) + 1);                       % offsets, 1 x n
dc = dc.' - (h(2) + 1);
n = numel(ro);
if isempty(opts.cells)
    sel = (1:nr * nd).';
else
    sel = find(opts.cells(:));
end
[I, J] = ind2sub([nr nd], sel);
lin = sub2ind(size(Xp), I + h(1) + ro, J + h(2) + dc);
vals = Xp(lin);                               % numel(sel) x n
bg = NaN(nr, nd);
if truncate
    % only the truncated axes lose cells; a wrapped or mirrored axis keeps all of them
    valid = true(size(vals));
    if strcmpi(edge{1}, 'truncate')
        valid = valid & (I + ro >= 1) & (I + ro <= nr);
    end
    if strcmpi(edge{2}, 'truncate')
        valid = valid & (J + dc >= 1) & (J + dc <= nd);
    end
    vals(~valid) = Inf;
    counts = sum(valid, 2);
    ks = max(1, min(counts, round(opts.rankFraction * counts)));
    sorted = sort(vals, 2);
    stat = sorted(sub2ind(size(sorted), (1:numel(sel)).', ks));
    bg(sel) = stat;
    if isempty(opts.alpha)
        a = NaN(nr, nd);
        a(sel) = cfardet.detect.alphaMap('os', opts.pfa, counts, opts.looks, opts.rankFraction);
    else
        a = opts.alpha;
    end
else
    k = cfardet.theory.defaultRank(n, opts.rankFraction);
    sorted = sort(vals, 2);
    bg(sel) = sorted(:, k);
    if isempty(opts.alpha)
        a = cfardet.theory.alphaFor('os', opts.pfa, n, opts.looks, k);
    else
        a = opts.alpha;
    end
end
res = finish(P, bg, a, opts.cells);
end

function C = integral2d(X)
C = zeros(size(X) + 1);
C(2:end, 2:end) = cumsum(cumsum(X, 1), 2);
end

function S = rect(C, nr, nd, h, a0, b0, a1, b1)
%RECT Sum over the rectangle of offsets [a0, b0] x [a1, b1] around every cell under test.
R1 = (1:nr) + h(1) + a0;
R2 = (1:nr) + h(1) + b0 + 1;
D1 = (1:nd) + h(2) + a1;
D2 = (1:nd) + h(2) + b1 + 1;
S = C(R2, D2) - C(R1, D2) - C(R2, D1) + C(R1, D1);
end

function sums = rectSums(C, method, nr, nd, g, h, splitAxis)
if strcmp(method, 'ca')
    sums = {rect(C, nr, nd, h, -h(1), h(1), -h(2), h(2)) - rect(C, nr, nd, h, -g(1), g(1), ...
                                                                -g(2), g(2))};
    return
end
if splitAxis == 1
    s1 = rect(C, nr, nd, h, -h(1), -1, -h(2), h(2)) - rect(C, nr, nd, h, -g(1), -1, -g(2), g(2));
    s2 = rect(C, nr, nd, h, 1, h(1), -h(2), h(2)) - rect(C, nr, nd, h, 1, g(1), -g(2), g(2));
else
    s1 = rect(C, nr, nd, h, -h(1), h(1), -h(2), -1) - rect(C, nr, nd, h, -g(1), g(1), -g(2), -1);
    s2 = rect(C, nr, nd, h, -h(1), h(1), 1, h(2)) - rect(C, nr, nd, h, -g(1), g(1), 1, g(2));
end
sums = {s1, s2};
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
