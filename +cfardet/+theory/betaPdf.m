function f = betaPdf(u, a, b)
%BETAPDF Density of Beta(a, b) at u, in base MATLAB (0 outside 0 <= u <= 1).
%   At u = 0 and u = 1 it is the limit: Inf when the exponent there is negative, the
%   finite value when it is zero, and 0 when it is positive.
f = zeros(size(u));
in = u > 0 & u < 1;
ui = u(in);
lf = -betaln(a, b) + zeros(size(ui));
if a ~= 1
    lf = lf + (a - 1) * log(ui);
end
if b ~= 1
    lf = lf + (b - 1) * log1p(-ui);
end
f(in) = exp(lf);
f(u == 0) = edgeValue(a, b);
f(u == 1) = edgeValue(b, a);
end

function v = edgeValue(near, far)
% Density at the end where the exponent is near - 1.
if near < 1
    v = Inf;
elseif near == 1
    v = exp(-betaln(near, far));
else
    v = 0;
end
end
