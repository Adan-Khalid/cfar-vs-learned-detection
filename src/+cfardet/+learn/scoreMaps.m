function S = scoreMaps(net, P, inputMode, batch)
%SCOREMAPS Logit of every cell of a batch of power maps (batch x range x Doppler).
if nargin < 3
    inputMode = 'log_median';
end
if nargin < 4
    batch = 64;
end
S = zeros(size(P), 'single');
for i = 1:batch:size(P, 1)
    j = i:min(i + batch - 1, size(P, 1));
    X = cfardet.learn.networkInput(P(j, :, :), inputMode);
    Z = predict(net, dlarray(permute(X, [2 3 4 1]), 'SSCB'));
    S(j, :, :) = permute(extractdata(Z), [4 1 2 3]);
end
end
