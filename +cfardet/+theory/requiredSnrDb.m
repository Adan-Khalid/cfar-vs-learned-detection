function s = requiredSnrDb(pdOfSnrDb, pdTarget, lo, hi)
%REQUIREDSNRDB SNR in dB at which a monotone Pd(SNR) function reaches pdTarget.
if nargin < 2 || isempty(pdTarget)
    pdTarget = 0.9;
end
if nargin < 3
    lo = -20;
end
if nargin < 4
    hi = 60;
end
% Step up 10 dB at a time to the first level that reaches pdTarget, then solve inside
% that step: Pd at very high SNR is slow to evaluate (Swerling 0 needs a long Poisson sum).
top = lo;
while pdOfSnrDb(top) < pdTarget
    if top >= hi
        error('cfardet:snr', 'Pd stays below %g up to %g dB', pdTarget, hi);
    end
    top = min(top + 10, hi);
end
if top == lo
    s = lo;
    return
end
s = fzero(@(x) pdOfSnrDb(x) - pdTarget, [max(lo, top - 10) top], optimset('TolX', 1e-6));
end
