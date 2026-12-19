classdef TestClutter < matlab.unittest.TestCase
    %TESTCLUTTER Random numbers and clutter models (+cfardet/+clutter).

    methods (TestClassSetup)

        function addRepository(~)
            addpath(fileparts(fileparts(mfilename('fullpath'))));
        end

    end

    methods (Test)

        function gammaHasRightMoments(tc)
            rng(3, 'twister');
            for shape = [0.5 1 2.5 8]
                x = cfardet.clutter.gammaRnd(shape, 2, [400000 1]);
                tc.verifyEqual(mean(x), 2 * shape, 'RelTol', 0.01);
                tc.verifyEqual(var(x), 4 * shape, 'RelTol', 0.03);
                tc.verifyTrue(all(x > 0));
            end
        end

        function clutterHasUnitPower(tc)
            rng(2, 'twister');
            z = abs(cfardet.clutter.clutterComplex('k', 1, [200000 1])).^2;
            tc.verifyEqual(mean(z), 1, 'RelTol', 0.03);
            z = abs(cfardet.clutter.clutterComplex('weibull', 1.4, [200000 1])).^2;
            tc.verifyEqual(mean(z), 1, 'RelTol', 0.03);
        end

        function tailsReduceToExponential(tc)
            % Gaussian clutter (nu = Inf) and Rayleigh amplitude (c = 2) both have exp(-t).
            t = [0.5 3 9];
            tc.verifyEqual(cfardet.clutter.kCcdf(t, Inf), exp(-t), 'RelTol', 1e-12);
            tc.verifyEqual(cfardet.clutter.weibullCcdf(t, 2), exp(-t), 'RelTol', 1e-12);
            tc.verifyEqual(cfardet.clutter.kCcdf(t(1:2), 400), exp(-t(1:2)), 'RelTol', 0.02);
        end

        function kTailIsHeavier(tc)
            t = 10;
            tc.verifyGreaterThan(cfardet.clutter.kCcdf(t, 0.5), cfardet.clutter.kCcdf(t, 5));
            tc.verifyGreaterThan(cfardet.clutter.kCcdf(t, 5), exp(-t));
            tc.verifyGreaterThan(cfardet.clutter.weibullCcdf(t, 0.8), exp(-t));
        end

        function blockTextureIsShared(tc)
            rng(4, 'twister');
            tau = cfardet.clutter.textureField(1, [3 40 5], 'block16');
            tc.verifyEqual(size(tau), [3 40 5]);
            tc.verifyEqual(tau(:, 1:16, 1), repmat(tau(:, 1, 1), 1, 16));
            tc.verifyEqual(tau(:, :, 1), tau(:, :, 5));
        end

    end
end
