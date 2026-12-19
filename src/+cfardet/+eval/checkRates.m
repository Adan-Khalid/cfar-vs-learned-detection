function T = checkRates(T, k, n, p0)
%CHECKRATES Add measured rates, intervals and agreement with an expected rate to a table.
%   T = cfardet.eval.checkRates(T, k, n, p0) adds the columns
%     measured      k ./ n
%     ci95_low/high Clopper-Pearson 95 % interval
%     z             (k - n p0) / sqrt(n p0 (1 - p0))
%     inside95      p0 inside the 95 % interval
%     inside999     p0 inside the 99.9 % interval
%     p_value       exact two-sided binomial p-value of k under p0. p0 lies inside the
%                   Clopper-Pearson interval of confidence 1 - d exactly when p_value >= d,
%                   so cfardet.eval.familyPass can test a whole family at once.
%   k is a column with one entry per row of T; n and p0 are columns of the same length or
%   one value for every row.
k = double(k(:));
n = double(n(:)) + zeros(size(k));
p0 = double(p0(:)) + zeros(size(k));
T.measured = k ./ n;
[lo, hi] = cfardet.eval.clopperPearson(k, n, 0.95);
T.ci95_low = lo;
T.ci95_high = hi;
T.z = (k - n .* p0) ./ sqrt(n .* p0 .* (1 - p0));
T.inside95 = lo <= p0 & p0 <= hi;
[lo, hi] = cfardet.eval.clopperPearson(k, n, 0.999);
T.inside999 = lo <= p0 & p0 <= hi;
T.p_value = min(1, 2 * min(upperTail(k, n, p0), lowerTail(k, n, p0)));
end

function p = upperTail(k, n, p0)
% P(X >= k) for X ~ Binomial(n, p0).
p = ones(size(k));
m = k > 0;
p(m) = betainc(p0(m), k(m), n(m) - k(m) + 1);
end

function p = lowerTail(k, n, p0)
% P(X <= k) for X ~ Binomial(n, p0).
p = ones(size(k));
m = k < n;
p(m) = betainc(p0(m), k(m) + 1, n(m) - k(m), 'upper');
end
