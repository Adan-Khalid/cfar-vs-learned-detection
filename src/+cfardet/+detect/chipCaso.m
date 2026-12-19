function m = chipCaso(power)
%CHIPCASO Statistic of a radar-chip style detector: two 1-D passes on log power, in dB.
%   m = cfardet.detect.chipCaso(power), power a range x Doppler map. Many automotive radar
%   chips detect with separate passes along each axis on log power:
%     range pass    smallest-of the two side means (8 training and 4 guard cells per side;
%                   a side that runs off the map is left out)
%     Doppler pass  cell averaging (4 training and 2 guard cells per side, wrapping)
%   A cell must clear both passes, so the statistic is the smaller margin, in dB, of the
%   cell over the two background estimates. It has no closed-form false-alarm rate; its
%   threshold is set from data.
logP = 10 * log10(max(double(power), 1e-30));
r = cfardet.detect.cfar1d(logP.', 'so', guard=4, train=8, edge='truncate', alpha=1);
d = cfardet.detect.cfar1d(logP, 'ca', guard=2, train=4, edge='wrap', alpha=1);
m = min(logP - r.background.', logP - d.background);
end
