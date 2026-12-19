function p = weibullCcdf(t, c)
%WEIBULLCCDF P(a^2 > t) for Weibull amplitude of shape c scaled to unit mean power.
g = gamma(1 + 2 / c);
p = exp(-((max(t, 0) * g).^(c / 2)));
end
