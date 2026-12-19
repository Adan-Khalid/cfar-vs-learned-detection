function spec = sceneSpec(shape, opts)
%SCENESPEC Settings of a simulated scene, as a struct.
%
%   spec = cfardet.sim.sceneSpec(shape, Name=Value)
%   shape        n for a 1-D profile, [nRange nDoppler] for a 2-D map
%   looks        1
%   clutter      'none', 'k' or 'weibull'
%   clutterShape K nu or Weibull c (Inf: Gaussian clutter)
%   cnrDb        clutter-to-noise ratio, 20
%   correlation  'independent', 'range' or 'block16'
%   region       'full', 'range_edge' or 'doppler_band'
%   edgeAt       first clutter range cell, 1-based
%   band         [centre halfWidth] of the Doppler band, centre 1-based
arguments
    shape (1, :) double
    opts.looks (1, 1) double = 1
    opts.clutter (1, :) char = 'none'
    opts.clutterShape (1, 1) double = Inf
    opts.cnrDb (1, 1) double = 20
    opts.correlation (1, :) char = 'independent'
    opts.region (1, :) char = 'full'
    opts.edgeAt (1, 1) double = 1
    opts.band (1, 2) double = [1 0]
end
spec = opts;
spec.shape = shape;
end
