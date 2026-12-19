function p = pdIdeal(pfaDesign, snrDb, looks, swerling)
%PDIDEAL Detection probability when the noise level is known exactly.
if nargin < 3 || isempty(looks)
    looks = 1;
end
if nargin < 4 || isempty(swerling)
    swerling = 1;
end
t = gammaincinv(pfaDesign, looks, 'upper');
snr = 10^(snrDb / 10);
if swerling == 1
    p = exp(-t / (1 + snr));
else
    p = cfardet.theory.ncx2Upper(2 * t, 2 * looks, 2 * looks * snr);
end
end
