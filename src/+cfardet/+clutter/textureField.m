function t = textureField(nu, sz, correlation)
%TEXTUREFIELD K texture over an array of size sz = [batch range] or [batch range Doppler].
%
%   'independent'  one value per cell
%   'range'        one value per range cell, shared across Doppler
%   'block16'      one value per block of 16 range cells, shared across Doppler
if nargin < 3
    correlation = 'independent';
end
switch lower(correlation)
    case 'independent'
        t = cfardet.clutter.kTexture(nu, sz);
        return
    case 'range'
        t = cfardet.clutter.kTexture(nu, sz(1:2));
    case 'block16'
        nb = ceil(sz(2) / 16);
        t = repelem(cfardet.clutter.kTexture(nu, [sz(1) nb]), 1, 16);
        t = t(:, 1:sz(2));
    otherwise
        error('cfardet:correlation', 'unknown texture correlation %s', correlation);
end
if numel(sz) > 2
    t = repmat(t, [1 1 sz(3:end)]);
end
end
