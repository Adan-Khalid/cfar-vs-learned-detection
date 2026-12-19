function [lo, hi] = foundDiffBootstrap(D, a, aThr, b, bThr, t, draws, seed, rule)
%FOUNDDIFFBOOTSTRAP Paired bootstrap over recordings of found(a) minus found(b).
%   [lo, hi] = cfardet.eval.foundDiffBootstrap(D, a, aThr, b, bThr, t, draws, seed, rule)
%   resamples whole recordings with replacement (draws times, random stream seeded with
%   seed), so frames of one recording stay together, and returns the 2.5 and 97.5 %
%   points of the difference in the share of labels found by detector a at aThr and
%   detector b at bThr. D, t and rule are as in cfardet.eval.foundStray.
if nargin < 9
    rule = 'any';
end
per = zeros(numel(D), 3);
for i = 1:numel(D)
    if strcmp(rule, 'moving')
        best = D{i}.bestMoving;
    else
        best = D{i}.best;
    end
    per(i, :) = [sum(best(:, a, t) > aThr), sum(best(:, b, t) > bThr), size(best, 1)];
end
s = RandStream('twister', 'Seed', seed);
idx = randi(s, numel(D), numel(D), draws);
total = @(c) sum(reshape(per(idx, c), size(idx)), 1);
diffs = sort((total(1) - total(2)) ./ total(3));
n = numel(diffs);
pick = @(p) diffs(min(n, max(1, round(1 + (n - 1) * p))));
lo = pick(0.025);
hi = pick(0.975);
end
