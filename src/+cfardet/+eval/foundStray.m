function [k, n, stray, frames] = foundStray(D, d, t, thr, edges, rule)
%FOUNDSTRAY Labels found, labels, stray detections and frames at one threshold.
%   [k, n, stray, frames] = cfardet.eval.foundStray(D, d, t, thr, edges, rule)
%   D      per-recording results of e08_recordings (cell array of structs with frames,
%          best and bestMoving (labels x detectors x tolerances) and hist (one histogram
%          of stray statistics per detector, bins x tolerances))
%   d, t   detector column and speed-tolerance index
%   thr    threshold on the detector's statistic
%   edges  histogram edges of that detector
%   rule   'any': a label is found when any detection in its gate is above thr (the main
%          rule); 'moving': only a moving detection counts
%   A label is found when its best statistic is above thr. Stray detections are counted
%   from the first histogram edge at or above thr, so they are exact when thr is an edge
%   (every threshold e08 and e09 set is) and within one bin otherwise.
if nargin < 6
    rule = 'any';
end
k = 0;
n = 0;
stray = 0;
frames = 0;
i0 = find(edges >= thr - 1e-12, 1);
for i = 1:numel(D)
    if strcmp(rule, 'moving')
        b = D{i}.bestMoving(:, d, t);
    else
        b = D{i}.best(:, d, t);
    end
    k = k + sum(b > thr);
    n = n + numel(b);
    if ~isempty(i0)
        stray = stray + sum(double(D{i}.hist{d}(i0:end, t)));
    end
    frames = frames + D{i}.frames;
end
end
