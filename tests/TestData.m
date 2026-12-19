classdef TestData < matlab.unittest.TestCase
    %TESTDATA Range-Doppler maps from raw radar frames (+cfardet/+data).

    methods (TestClassSetup)

        function addRepository(~)
            addpath(fileparts(fileparts(mfilename('fullpath'))));
        end

    end

    methods (Test)

        function toneLandsInItsCell(tc)
            % A complex tone at range bin r0 and Doppler bin d0 (from zero speed) on every
            % channel must peak at cell (r0 + 1, 128 + d0) of the 128 x 255 map, with power
            % 8 (one per channel, as each FFT is divided by its window sum).
            nS = 128;
            nL = 255;
            r0 = 40;
            d0 = -17;
            s = (0:nS - 1).';
            l = 0:nL - 1;
            tone = exp(2i * pi * (r0 * s / nS + d0 * l / nL));
            frame = repmat(tone, 1, 1, 4, 2);
            P = cfardet.data.rangeDopplerPower(frame);
            tc.verifyEqual(size(P), [nS nL]);
            [~, i] = max(P(:));
            [ri, di] = ind2sub(size(P), i);
            tc.verifyEqual([ri di], [r0 + 1, 128 + d0]);
            tc.verifyEqual(P(ri, di), 8, 'RelTol', 1e-10);
        end

    end
end
