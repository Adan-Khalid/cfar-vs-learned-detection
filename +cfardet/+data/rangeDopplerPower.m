function P = rangeDopplerPower(frame)
%RANGEDOPPLERPOWER Raw ADC frame to range-Doppler power map.
%
%   frame: samples x chirp loops x RX x TX, complex (128 x 255 x 4 x 2 for the recordings).
%   Periodic Hann windows in range and Doppler, each FFT scaled by its window sum, zero
%   speed moved to the centre Doppler cell (column 128 of 255), power summed over the 8
%   virtual channels. P is samples x loops (range x Doppler).
frame = double(frame);
[nS, nL, ~, ~] = size(frame);
wr = periodicHann(nS);
wd = periodicHann(nL);
X = fft(frame .* wr, [], 1) / sum(wr);
X = fft(X .* reshape(wd, 1, []), [], 2);
X = fftshift(X, 2) / sum(wd);
P = sum(abs(reshape(X, nS, nL, [])).^2, 3);
end

function w = periodicHann(n)
% Periodic Hann window (the DFT-even form, length n).
w = 0.5 - 0.5 * cos(2 * pi * (0:n - 1).' / n);
end
