function p = radarParams(cfg)
%RADARPARAMS Chirp settings of the recordings and the cells they give (config/radar.json).
%   p = cfardet.data.radarParams() or cfardet.data.radarParams(cfg) adds to the settings:
%     rangeCell   c fs / (2 S Ns): complex sampling, beat frequencies up to fs
%     wavelength  c / (f0 + S Ns / (2 fs)), at the centre of the sampled sweep
%     vMax        lambda / (4 nTx Tc): one transmitter repeats every nTx chirps
%     speedCell   2 vMax / loops
%     rangeAxis   (0:Ns-1) x rangeCell, metres (column)
%     speedAxis   speed of each Doppler column after fftshift, m/s (row; zero at column 128)
%     looks       nTx x nRx channels summed in power
if nargin < 1
    cfg = cfardet.settings('radar');
end
c = 299792458;
p = cfg;
p.rangeCell = c * cfg.sample_rate_hz / (2 * cfg.slope_hz_per_s * cfg.adc_samples);
p.wavelength = c / (cfg.f0_hz + 0.5 * cfg.slope_hz_per_s * cfg.adc_samples / cfg.sample_rate_hz);
p.vMax = p.wavelength / (4 * cfg.n_tx * cfg.chirp_duration_s);
p.speedCell = 2 * p.vMax / cfg.loops;
p.rangeAxis = (0:cfg.adc_samples - 1).' * p.rangeCell;
n = cfg.loops;
p.speedAxis = ((0:n - 1) - floor(n / 2)) / n * 2 * p.vMax;
p.looks = cfg.n_tx * cfg.n_rx;
end
