function p = pfaSoK1(alpha, n)
%PFASOK1 SO-CFAR with two equal sides of n cells, one look.
%
%   With T = alpha / n on the side sums: 2 sum_{k<n} C(n-1+k, k) (2+T)^-(n+k).
t = reshape(alpha, 1, []) / n;
k = (0:n - 1).';
logTerms = gammaln(n + k) - gammaln(n) - gammaln(k + 1) - (n + k) .* log(2 + t);
p = reshape(2 * sum(exp(logTerms), 1), size(alpha));
end
