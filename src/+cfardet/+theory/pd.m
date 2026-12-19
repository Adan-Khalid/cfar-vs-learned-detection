function p = pd(method, alpha, snrDb, nTrain, looks, rank, halves, swerling)
%PD Detection probability of a CFAR detector for one target in Gamma(K) noise.
%
%   snrDb: target power over noise power per look. Swerling 0: constant amplitude (Marcum
%   Q through the noncentral chi-square, any K). Swerling 1: exponential target power (one
%   look only), Pd = Pfa at alpha / (1 + SNR).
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
snr = 10^(snrDb / 10);
if swerling == 1
    if looks ~= 1
        error('cfardet:swerling', 'Swerling 1 with several looks is not used');
    end
    p = cfardet.theory.pfa(method, alpha / (1 + snr), nTrain, 1, rank, halves);
    return
end
% 2 z0 is noncentral chi-square with 2K degrees of freedom and noncentrality 2 K SNR.
g = @(z) cfardet.theory.ncx2Upper(2 * alpha * z, 2 * looks, 2 * looks * snr);
p = cfardet.theory.expectOverBackground(g, method, nTrain, looks, rank, halves);
p = min(max(p, 0), 1);
end
