function [lo, hi] = clopperPearson(k, n, conf)
%CLOPPERPEARSON Exact (Clopper-Pearson) interval for k successes in n trials.
if nargin < 3
    conf = 0.95;
end
a = 1 - conf;
k = double(k);
n = double(n) + zeros(size(k));
lo = zeros(size(k));
hi = ones(size(k));
m = k > 0;
lo(m) = betaincinv(a / 2, k(m), n(m) - k(m) + 1);
m = k < n;
hi(m) = betaincinv(1 - a / 2, k(m) + 1, n(m) - k(m));
end
