function p = kCcdf(t, nu)
%KCCDF P(z > t) for single-look K-distributed intensity with unit mean.
%
%   2 (nu t)^(nu/2) K_nu(2 sqrt(nu t)) / Gamma(nu), evaluated in log form with the
%   exponentially scaled Bessel function. Where the Bessel function still overflows
%   (large nu), the tail is integrated over the Gamma texture instead.
if isinf(nu)
    p = exp(-t);
    return
end
tt = max(t, 1e-300);
arg = 2 * sqrt(nu * tt);
logVal = log(2) - gammaln(nu) + 0.5 * nu * log(nu * tt) + log(besselk(nu, arg, 1)) - arg;
p = exp(logVal);
bad = find(~isfinite(p) & t > 0);
for i = bad(:).'
    % K_nu overflows for large nu at small argument; average the exponential tail
    % exp(-t / u) over the Gamma(nu, 1/nu) texture u instead (it is narrow for large nu).
    s = 30 / sqrt(nu);
    logDensity = @(u) nu * log(nu) - gammaln(nu) + (nu - 1) * log(u) - nu * u;
    p(i) = integral(@(u) exp(-t(i) ./ u + logDensity(u)), max(1e-12, 1 - s), 1 + s, ...
                    'RelTol', 1e-10, 'AbsTol', 1e-300);
end
p(t <= 0) = 1;
end
