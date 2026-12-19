function S = labelRadialSpeeds(labels, frames, frameRate, halfWindow, maxGroundSpeed)
%LABELRADIALSPEEDS Radial speed of every labelled object from its track of positions.
%   S = cfardet.data.labelRadialSpeeds(labels, frames, frameRate, halfWindow, maxGroundSpeed)
%   labels  cell array of label tables (cfardet.data.loadLabels), one per frame
%   frames  frame numbers of those tables (consecutive frames of one recording)
%   S       table with frame, uid and speed (m/s, positive moving away)
%   For each object and frame k, range sqrt(px^2 + py^2) is fitted with a straight line over
%   frames k - halfWindow .. k + halfWindow; the slope is the radial speed. The speed is
%   kept only when at least 2 halfWindow of those frames hold the object, the object is not
%   doubled in a frame, and the fitted ground speed is at most maxGroundSpeed (faster means
%   a jump in the labels, not motion). Defaults: 30 frames per second, 5, 20 m/s.
if nargin < 3
    frameRate = 30;
end
if nargin < 4
    halfWindow = 5;
end
if nargin < 5
    maxGroundSpeed = 20;
end
F = [];
U = [];
X = [];
Y = [];
for i = 1:numel(labels)
    L = labels{i};
    if isempty(L)
        continue
    end
    [uids, ~, j] = unique(L.uid);
    doubled = uids(accumarray(j, 1) > 1);
    keep = ~ismember(L.uid, doubled);
    n = nnz(keep);
    F = [F; frames(i) * ones(n, 1)]; %#ok<AGROW>
    U = [U; L.uid(keep)]; %#ok<AGROW>
    X = [X; L.px(keep)]; %#ok<AGROW>
    Y = [Y; L.py(keep)]; %#ok<AGROW>
end
out = zeros(0, 3);
for u = unique(U).'
    m = U == u;
    fr = F(m);
    x = X(m);
    y = Y(m);
    r = hypot(x, y);
    for j = 1:numel(fr)
        w = abs(fr - fr(j)) <= halfWindow;
        if nnz(w) < 2 * halfWindow
            continue
        end
        t = (fr(w) - fr(j)) / frameRate;
        vx = slope(t, x(w));
        vy = slope(t, y(w));
        if hypot(vx, vy) > maxGroundSpeed
            continue
        end
        out(end + 1, :) = [fr(j), u, slope(t, r(w))]; %#ok<AGROW>
    end
end
S = array2table(out, 'VariableNames', {'frame', 'uid', 'speed'});
end

function b = slope(t, y)
% Least-squares slope of y against t.
tc = t - mean(t);
b = sum(tc .* (y - mean(y))) / sum(tc.^2);
end
