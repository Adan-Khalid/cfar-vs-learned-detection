function a = alphaFor(method, pfaDesign, nTrain, looks, rank, halves)
%ALPHAFOR Threshold factor that gives the design false-alarm probability.
%
%   Solved with fzero on log(Pfa(alpha)) - log(Pfa design); results are kept in a
%   persistent cache, cleared by 'clear functions' (the same settings come back many times
%   in a study).
if nargin < 4 || isempty(looks)
    looks = 1;
end
if nargin < 5
    rank = [];
end
if nargin < 6
    halves = [];
end
method = lower(method);
if strcmp(method, 'os') && isempty(rank)
    rank = cfardet.theory.defaultRank(nTrain);
end
if ~strcmp(method, 'os')
    rank = [];
end
if any(strcmp(method, {'go', 'so'}))
    if isempty(halves)
        halves = [nTrain / 2, nTrain / 2];
    end
else
    halves = [];
end
persistent cache
if isempty(cache)
    cache = containers.Map('KeyType', 'char', 'ValueType', 'double');
end
key = sprintf('%s|%.17g|%d|%d|%s|%s', method, pfaDesign, nTrain, looks, ...
              mat2str(rank), mat2str(halves));
if isKey(cache, key)
    a = cache(key);
    return
end
f = @(x) log(max(cfardet.theory.pfa(method, x, nTrain, looks, rank, halves), realmin)) - ...
    log(pfaDesign);
lo = 1e-6;
hi = 1;
while f(hi) > 0
    hi = hi * 4;
    if hi > 1e9
        error('cfardet:alpha', 'no threshold factor reaches the requested Pfa');
    end
end
a = fzero(f, [lo hi], optimset('TolX', 1e-12));
cache(key) = a;
end
