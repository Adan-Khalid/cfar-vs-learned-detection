function [lo, hi] = wilson(k, n, conf)
%WILSON Wilson score interval for k successes in n trials.
if nargin < 3
    conf = 0.95;
end
z = sqrt(2) * erfinv(conf);     % normal quantile at 0.5 + conf / 2
k = double(k);
n = double(n);
p = k ./ n;
den = 1 + z^2 ./ n;
centre = (p + z^2 ./ (2 * n)) ./ den;
half = z * sqrt(p .* (1 - p) ./ n + z^2 ./ (4 * n.^2)) ./ den;
lo = centre - half;
hi = centre + half;
end
