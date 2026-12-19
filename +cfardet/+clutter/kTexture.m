function t = kTexture(nu, sz)
%KTEXTURE Gamma(nu, 1/nu) texture with mean 1 (all ones for nu = Inf).
if isinf(nu)
    t = ones(sz);
else
    t = cfardet.clutter.gammaRnd(nu, 1 / nu, sz);
end
end
