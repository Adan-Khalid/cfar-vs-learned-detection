function X = networkInput(P, mode)
%NETWORKINPUT Network input for a batch of power maps (batch x range x Doppler), single.
%   Applies cfardet.learn.transform to every map ('log_median' or 'log_cfar').
if nargin < 2
    mode = 'log_median';
end
X = zeros(size(P), 'single');
for b = 1:size(P, 1)
    X(b, :, :) = cfardet.learn.transform(double(squeeze2(P(b, :, :))), mode);
end
end

function M = squeeze2(A)
% One map of a batch as a range x Doppler matrix (squeeze would also drop a size-1 axis).
M = reshape(A, size(A, 2), size(A, 3));
end
