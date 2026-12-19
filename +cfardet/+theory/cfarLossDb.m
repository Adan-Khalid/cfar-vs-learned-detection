function L = cfarLossDb(method, nTrain, pfaDesign, pdTarget, looks, rank, halves, swerling)
%CFARLOSSDB Extra SNR (dB) a CFAR detector needs over the ideal detector for the same Pd and Pfa.
if nargin < 3 || isempty(pfaDesign)
    pfaDesign = 1e-4;
end
if nargin < 4 || isempty(pdTarget)
    pdTarget = 0.9;
end
if nargin < 5 || isempty(looks)
    looks = 1;
end
if nargin < 6
    rank = [];
end
if nargin < 7
    halves = [];
end
if nargin < 8 || isempty(swerling)
    swerling = 1;
end
a = cfardet.theory.alphaFor(method, pfaDesign, nTrain, looks, rank, halves);
sCfar = cfardet.theory.requiredSnrDb( ...
                                     @(s) cfardet.theory.pd(method, a, s, nTrain, looks, rank, ...
                                                            halves, swerling), pdTarget);
sIdeal = cfardet.theory.requiredSnrDb(@(s) cfardet.theory.pdIdeal(pfaDesign, s, looks, ...
                                                                  swerling), pdTarget);
L = sCfar - sIdeal;
end
