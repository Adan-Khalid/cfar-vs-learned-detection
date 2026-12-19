function M = matchDetections(detRange, detSpeed, labRange, labSpeed, gate, tol, vMax)
%MATCHDETECTIONS Which detection lies close enough to which labelled object.
%   M = cfardet.eval.matchDetections(detRange, detSpeed, labRange, labSpeed, gate, tol, vMax)
%   M is nDet x nLab logical: detection i lies within label j's range gate(j) and within
%   tol of its radial speed. Speeds are compared after folding the difference into
%   [-vMax, vMax), since a speed beyond vMax shows up wrapped in the Doppler axis. A label
%   with unknown speed (NaN) is matched on range only.
detRange = detRange(:);
detSpeed = detSpeed(:);
labRange = labRange(:).';
labSpeed = labSpeed(:).';
gate = gate(:).';
if isempty(detRange) || isempty(labRange)
    M = false(numel(detRange), numel(labRange));
    return
end
inRange = abs(detRange - labRange) <= gate;
dv = abs(mod(detSpeed - labSpeed + vMax, 2 * vMax) - vMax);
inSpeed = dv <= tol | isnan(labSpeed);
M = inRange & inSpeed;
end
