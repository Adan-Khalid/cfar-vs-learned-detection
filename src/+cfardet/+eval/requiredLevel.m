function x = requiredLevel(levels, rates, target)
%REQUIREDLEVEL First level (for example SINR in dB) at which a rate curve reaches a target.
%   x = cfardet.eval.requiredLevel(levels, rates, target) interpolates linearly between the
%   two grid points around the first crossing; NaN when the curve never reaches the target,
%   and the first level when it starts above it.
levels = double(levels(:));
rates = double(rates(:));
i = find(rates >= target, 1);
if isempty(i)
    x = NaN;
elseif i == 1
    x = levels(1);
else
    x = levels(i - 1) + (target - rates(i - 1)) * (levels(i) - levels(i - 1)) / ...
        (rates(i) - rates(i - 1));
end
end
