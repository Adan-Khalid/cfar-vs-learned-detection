function f = gammaPdf(z, shape, scale)
%GAMMAPDF Density of Gamma(shape, scale) at z, in base MATLAB (0 for z < 0).
%   At z = 0 it is the limit: Inf for shape < 1, 1 / scale for shape 1, 0 above.
f = zeros(size(z));
pos = z > 0;
zp = z(pos) / scale;
f(pos) = exp((shape - 1) * log(zp) - zp - gammaln(shape)) / scale;
at0 = z == 0;
if shape < 1
    f(at0) = Inf;
elseif shape == 1
    f(at0) = 1 / scale;
end
end
