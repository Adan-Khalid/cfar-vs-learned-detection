function bg = meanBackground(spec)
%MEANBACKGROUND Mean noise-plus-clutter power per look in every cell of the scene.
bg = 1 + 10^(spec.cnrDb / 10) * double(cfardet.sim.clutterRegion(spec));
end
