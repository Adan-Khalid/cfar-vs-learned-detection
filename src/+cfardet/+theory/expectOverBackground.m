function v = expectOverBackground(g, method, nTrain, looks, rank, halves)
%EXPECTOVERBACKGROUND E_Z[g(Z)] for the background estimate Z of a detector in Gamma(K) noise.
%
%   Units: noise power 1 per look, so a cell is Gamma(K, 1). g must work element-wise.
%   CA: Z is the mean of N cells; GO/SO: the larger/smaller of two side means (halves =
%   [n1 n2]); OS: the k-th smallest cell, integrated over u with Z = F^-1(u) and
%   u ~ Beta(k, N - k + 1).
%   Base MATLAB only: densities from cfardet.theory.gammaPdf and cfardet.theory.betaPdf, the Gamma
%   distribution function and its inverse from gammainc and gammaincinv.
if nargin < 4 || isempty(looks)
    looks = 1;
end
if nargin < 5
    rank = [];
end
if nargin < 6
    halves = [];
end
opts = {'RelTol', 1e-10, 'AbsTol', 1e-15};
switch lower(method)
    case 'os'
        if isempty(rank)
            rank = cfardet.theory.defaultRank(nTrain);
        end
        a = rank;
        b = nTrain - rank + 1;
        if a + b > 2
            md = (a - 1) / (a + b - 2);
        else
            md = 0.5;
        end
        f = @(u) cfardet.theory.betaPdf(u, a, b) .* g(gammaincinv(u, looks));
        if md > 0 && md < 1
            v = integral(f, 0, 1, 'Waypoints', md, opts{:});
        else
            v = integral(f, 0, 1, opts{:});
        end
        return
    case 'ca'
        ns = nTrain;
        pdf = @(z) cfardet.theory.gammaPdf(z, nTrain * looks, 1 / nTrain);
    case {'go', 'so'}
        if isempty(halves)
            halves = [nTrain / 2, nTrain / 2];
        end
        n1 = halves(1);
        n2 = halves(2);
        ns = [n1 n2];
        f1 = @(z) cfardet.theory.gammaPdf(z, n1 * looks, 1 / n1);
        f2 = @(z) cfardet.theory.gammaPdf(z, n2 * looks, 1 / n2);
        F1 = @(z) gammainc(z * n1, n1 * looks);
        F2 = @(z) gammainc(z * n2, n2 * looks);
        if strcmpi(method, 'go')
            pdf = @(z) f1(z) .* F2(z) + f2(z) .* F1(z);
        else
            pdf = @(z) f1(z) .* (1 - F2(z)) + f2(z) .* (1 - F1(z));
        end
    otherwise
        error('cfardet:method', 'unknown CFAR method %s', method);
end
% Each side mean has mean K and standard deviation sqrt(nK)/n: integrate to 40 of them.
zHi = max(looks + 40 * sqrt(ns * looks) ./ ns);
pts = unique([looks, arrayfun(@(n) gammaincinv(0.01, n * looks) / n, ns)]);
pts = pts(pts > 0 & pts < zHi);
v = integral(@(z) g(z) .* pdf(z), 0, zHi, 'Waypoints', pts, opts{:});
end
