function t = logt2d(power, guard, train)
%LOGT2D Log-t CFAR statistic on one range-Doppler power map (both axes wrap).
%
%   t = cfardet.detect.logt2d(power, guard, train), with guard and train in cells on each
%   side, [range Doppler], as in cfardet.detect.cfar2d. For every cell
%       t = (log x - m) / s
%   with m and s the mean and the standard deviation (divided by n) of the logarithms of the
%   n training cells. The cell is declared a target when t is above a threshold.
%
%   A Weibull amplitude of shape c has log power (2 / c) log E + constant, with E unit
%   exponential: the shape only stretches the log power and the mean only shifts it. t
%   removes both, so one threshold gives the same false-alarm rate for every shape and
%   level, as long as the window holds Weibull clutter and nothing else (Goldstein, 1973).
%   Receiver noise under the clutter breaks this, and so does K-distributed clutter.
arguments
    power (:, :) double
    guard (1, 2) double = [2 2]
    train (1, 2) double = [8 4]
end
h = guard + train;
[nr, nd] = size(power);
L = log(power);
Lp = L(cfardet.detect.padIndex(nr, h(1), 'wrap'), cfardet.detect.padIndex(nd, h(2), 'wrap'));
ring = double(cfardet.detect.ringMask2d(guard, train));
n = sum(ring(:));
m = conv2(Lp, ring, 'valid') / n;
v = conv2(Lp.^2, ring, 'valid') / n - m.^2;
t = (L - m) ./ sqrt(max(v, realmin));
end
