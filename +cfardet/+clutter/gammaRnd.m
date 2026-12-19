function x = gammaRnd(shape, scale, sz)
%GAMMARND Gamma(shape, scale) random numbers in base MATLAB (no toolbox).
%
%   x = cfardet.clutter.gammaRnd(shape, scale, sz) draws an array of size sz with mean
%   shape * scale. Shape 1 is the exponential distribution (-log of a uniform). Other
%   shapes use the method of Marsaglia and Tsang (2000): a squeezed rejection from a
%   normal draw, accepting about 96 % of draws for shape 1 and more for larger shapes.
%   For shape below 1 it draws Gamma(shape + 1) and multiplies by U^(1/shape).
if numel(sz) == 1
    sz = [sz sz];
end
if shape <= 0
    error('cfardet:gammaRnd', 'shape must be positive, not %g', shape);
end
if shape == 1
    x = -log(rand(sz)) * scale;
    return
end
a = shape;
boost = [];
if a < 1
    boost = rand(sz).^(1 / a);
    a = a + 1;
end
d = a - 1 / 3;
c = 1 / sqrt(9 * d);
n = prod(sz);
x = zeros(n, 1);
todo = (1:n).';
while ~isempty(todo)
    m = numel(todo);
    z = randn(m, 1);
    v = (1 + c * z).^3;
    u = rand(m, 1);
    ok = v > 0;
    zz = z.^2;
    accept = false(m, 1);
    accept(ok) = u(ok) < 1 - 0.0331 * zz(ok).^2 | ...
        log(u(ok)) < 0.5 * zz(ok) + d * (1 - v(ok) + log(v(ok)));
    x(todo(accept)) = d * v(accept);
    todo = todo(~accept);
end
x = reshape(x, sz) * scale;
if ~isempty(boost)
    x = x .* boost;
end
end
