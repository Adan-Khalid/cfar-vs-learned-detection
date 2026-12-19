function a = weibullAmplitude(c, sz)
%WEIBULLAMPLITUDE Weibull amplitude of shape c, scaled so that E[a^2] = 1.
%   Inverse transform: (-log U)^(1/c) has the Weibull distribution of shape c.
a = (-log(rand(sz))).^(1 / c) / sqrt(gamma(1 + 2 / c));
end
