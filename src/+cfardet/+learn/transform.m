function x = transform(P, mode)
%TRANSFORM Network input from one power map: log power without the map's overall scale.
%
%   'log_median'  log power minus the map's median log power
%   'log_cfar'    log of power over the CA-CFAR background (guard [2 2], train [8 4],
%                 edges reflect and wrap)
if nargin < 2
    mode = 'log_median';
end
switch lower(mode)
    case 'log_median'
        x = log(max(P, 1e-30));
        x = x - median(x(:));
    case 'log_cfar'
        r = cfardet.detect.cfar2d(P, 'ca', guard=[2 2], train=[8 4], edge={'reflect', 'wrap'}, ...
                                  alpha=1);
        x = log(max(P, 1e-30) ./ max(r.background, 1e-30));
    otherwise
        error('cfardet:input', 'unknown input mode %s', mode);
end
end
