function x = clutterComplex(kind, shapeParam, sz, looks, correlation)
%CLUTTERCOMPLEX Unit-power clutter voltages of size [sz looks].
%
%   kind 'k' (shapeParam = nu): sqrt(texture) times CN(0, 1) speckle; the texture is
%   shared by the looks of a cell. kind 'weibull' (shapeParam = c): Weibull amplitude with
%   a uniform phase, independent per cell and look (correlation must be 'independent').
if nargin < 4 || isempty(looks)
    looks = 1;
end
if nargin < 5
    correlation = 'independent';
end
full = [sz looks];
switch lower(kind)
    case 'k'
        tau = cfardet.clutter.textureField(shapeParam, sz, correlation);
        x = sqrt(tau) .* cfardet.clutter.complexGaussian(full);
    case 'weibull'
        if ~strcmpi(correlation, 'independent')
            error('cfardet:clutter', 'Weibull clutter is generated independently per cell');
        end
        a = cfardet.clutter.weibullAmplitude(shapeParam, full);
        x = a .* exp(1i * 2 * pi * rand(full));
    otherwise
        error('cfardet:clutter', 'unknown clutter kind %s', kind);
end
end
