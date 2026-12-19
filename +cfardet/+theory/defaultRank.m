function k = defaultRank(nTrain, fraction)
%DEFAULTRANK OS rank k = round(fraction * N), kept inside 1..N.
if nargin < 2
    fraction = 0.75;
end
k = max(1, min(nTrain, round(fraction * nTrain)));
end
