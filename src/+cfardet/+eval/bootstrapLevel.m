function B = bootstrapLevel(hits, perMap, levels, target, draws)
%BOOTSTRAPLEVEL Bootstrap draws of the level at which detection reaches a target rate.
%
%   B = cfardet.eval.bootstrapLevel(hits, perMap, levels, target, draws)
%   hits    maps x levels x detectors: targets found on each map (at most perMap)
%   B       draws x detectors: the level (dB) where the resampled detection rate first
%           reaches target (cfardet.eval.requiredLevel), NaN where it never does
%
%   Maps are drawn with replacement, separately at each level because each level has maps of
%   its own. All detectors use the same draw, so B(:, a) - B(:, b) is a paired difference.
%   The spread covers the targets only, not the choice of a threshold.
[nMaps, nLevels, nDet] = size(hits);
rates = zeros(draws, nLevels, nDet);
for i = 1:nLevels
    pick = randi(nMaps, nMaps, draws);
    for d = 1:nDet
        h = hits(:, i, d);
        rates(:, i, d) = sum(reshape(h(pick), nMaps, draws), 1).' / (nMaps * perMap);
    end
end
B = NaN(draws, nDet);
for d = 1:nDet
    for b = 1:draws
        B(b, d) = cfardet.eval.requiredLevel(levels, rates(b, :, d), target);
    end
end
end
