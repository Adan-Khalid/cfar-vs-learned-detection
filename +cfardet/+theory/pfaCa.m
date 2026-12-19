function p = pfaCa(alpha, nTrain, looks)
%PFACA False-alarm probability of CA-CFAR: threshold alpha times the training mean.
%
%   With t = alpha / N and K looks:
%   Pfa = sum_{i<K} C(NK+i-1, i) t^i / (1+t)^(NK+i); for K = 1, (1 + alpha/N)^(-N).
if nargin < 3
    looks = 1;
end
nk = nTrain * looks;
t = reshape(alpha, 1, []) / nTrain;
i = (0:looks - 1).';
logTerms = gammaln(nk + i) - gammaln(nk) - gammaln(i + 1) + i .* log(max(t, realmin)) - ...
    (nk + i) .* log1p(t);
p = reshape(sum(exp(logTerms), 1), size(alpha));
end
