function thr = calibrateThreshold(scores, targetPfa)
%CALIBRATETHRESHOLD Score threshold exceeded by a fraction targetPfa of target-free cells.
%   thr = cfardet.learn.calibrateThreshold(scores, targetPfa), with scores the logits of
%   target-free cells (any shape; pass only the cells that count). The threshold is the
%   (n_above + 1)-th largest score, with n_above = floor(targetPfa x number of cells), so
%   exactly n_above calibration cells lie above it (ties aside). At least 10 cells must lie
%   above it, or the rate is too poorly known to calibrate on.
v = sort(double(scores(:)));
nAbove = floor(targetPfa * numel(v));
if nAbove < 10
    error('cfardet:calibrate', ['%d target-free cells give only %d above the threshold; ' ...
                                'at least 10 are needed'], numel(v), nAbove);
end
thr = v(end - nAbove);
end
