function q = ncx2Upper(x, k, lambda)
%NCX2UPPER P(X > x) for a noncentral chi-square X with k degrees of freedom and
%noncentrality lambda, in base MATLAB.
%
%   The noncentral chi-square is a Poisson(lambda / 2) mixture of central chi-squares
%   with k + 2j degrees of freedom, so
%       P(X > x) = sum_j Poisson(j; lambda / 2) * Q(k / 2 + j, x / 2)
%   with Q the upper regularised incomplete gamma function (gammainc(..., 'upper')).
%   The sum runs over the Poisson terms around the mean that carry any weight (twelve
%   standard deviations each side), with the weights computed in logs so that large
%   lambda does not underflow. x may be an array; k and lambda are scalars.
sz = size(x);
x = x(:);
mu = lambda / 2;
if mu <= 0
    q = reshape(gammainc(max(x, 0) / 2, k / 2, 'upper'), sz);
    return
end
half = ceil(12 * sqrt(mu) + 30);
j = max(0, floor(mu) - half):(floor(mu) + half);
logw = -mu + j * log(mu) - gammaln(j + 1);
w = exp(logw);
w = w / sum(w);                     % the dropped tails weigh far less than 1e-16
q = zeros(numel(x), 1);
xx = max(x, 0) / 2;
for i = 1:numel(j)
    q = q + w(i) * gammainc(xx, k / 2 + j(i), 'upper');
end
q = reshape(min(max(q, 0), 1), sz);
end
