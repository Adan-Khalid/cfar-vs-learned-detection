function T = labelTable(L, speeds, frame, cfg)
%LABELTABLE Per-label range, radial speed, range gate and scored flag for one frame.
%   T = cfardet.data.labelTable(L, speeds, frame, cfg)
%   L       labels of the frame (cfardet.data.loadLabels)
%   speeds  table from cfardet.data.labelRadialSpeeds (frame, uid, speed)
%   cfg     cfardet.settings('recordings')
%   T has one row per label: uid, cls, range (m), azimuth (deg, 0 straight ahead), speed
%   (m/s, NaN when the track gave none), gate (m) and scored. A label is scored when its
%   class is one of the scored classes, its speed is known and at least moving_label_mps,
%   and it lies inside the scored range and azimuth.
sc = cfg.scoring;
n = height(L);
T = table(L.uid, L.cls, hypot(L.px, L.py), atan2d(L.px, L.py), NaN(n, 1), ...
          sc.default_gate_m * ones(n, 1), false(n, 1), 'VariableNames', ...
          {'uid', 'cls', 'range', 'azimuth', 'speed', 'gate', 'scored'});
if n == 0
    return
end
here = speeds(speeds.frame == frame, :);
[found, at] = ismember(T.uid, here.uid);
T.speed(found) = here.speed(at(found));
classes = cfg.classes;
ids = [classes.id];
[known, c] = ismember(T.cls, ids);
gates = [classes.gate_m];
T.gate(known) = gates(c(known));
scoredIds = ids([classes.scored]);
T.scored = ismember(T.cls, scoredIds) & isfinite(T.speed) & ...
    abs(T.speed) >= sc.moving_label_mps & T.range >= sc.min_range_m & ...
    T.range <= sc.max_range_m & abs(T.azimuth) <= sc.max_abs_azimuth_deg;
end
