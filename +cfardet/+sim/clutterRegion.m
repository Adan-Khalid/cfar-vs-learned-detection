function m = clutterRegion(spec)
%CLUTTERREGION Logical array of the scene's shape: where clutter is present.
%
%   A 1-D profile gives a row vector; a 2-D map gives nRange x nDoppler.
if isscalar(spec.shape)
    m = false(1, spec.shape);
else
    m = false(spec.shape);
end
if strcmpi(spec.clutter, 'none')
    return
end
switch lower(spec.region)
    case 'full'
        m(:) = true;
    case 'range_edge'
        if isscalar(spec.shape)
            m(spec.edgeAt:end) = true;
        else
            m(spec.edgeAt:end, :) = true;
        end
    case 'doppler_band'
        nd = spec.shape(2);
        c = spec.band(1);
        hw = spec.band(2);
        d = 1:nd;
        dist = abs(mod(d - c + floor(nd / 2), nd) - floor(nd / 2));
        m(:, dist <= hw) = true;
    otherwise
        error('cfardet:region', 'unknown region %s', spec.region);
end
end
