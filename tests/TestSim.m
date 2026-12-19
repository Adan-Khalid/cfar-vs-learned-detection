classdef TestSim < matlab.unittest.TestCase
    %TESTSIM Simulated scenes with known truth (+cfardet/+sim).

    methods (TestClassSetup)

        function addRepository(~)
            addpath(fileparts(fileparts(mfilename('fullpath'))));
        end

    end

    methods (Test)

        function noiseHasPowerOnePerLook(tc)
            rng(5, 'twister');
            spec = cfardet.sim.sceneSpec([32 32], looks=8);
            P = cfardet.sim.makeScenes(spec, 50);
            tc.verifyEqual(size(P), [50 32 32]);
            tc.verifyEqual(mean(P(:)), 8, 'RelTol', 0.01);
        end

        function targetLandsInItsCell(tc)
            rng(6, 'twister');
            spec = cfardet.sim.sceneSpec([20 16]);
            cells = zeros(4, 2, 2);
            cells(:, 1, :) = repmat([5 7], 4, 1);
            cells(:, 2, :) = repmat([15 2], 4, 1);
            P = cfardet.sim.makeScenes(spec, 4, cells, 40, 0);
            for b = 1:4
                tc.verifyGreaterThan(P(b, 5, 7), 1000);
                tc.verifyGreaterThan(P(b, 15, 2), 1000);
            end
            tc.verifyLessThan(median(P(:)), 2);
        end

        function targetPowerFollowsItsCellBackground(tc)
            % SINR is set over the mean background of the target's own cell.
            rng(7, 'twister');
            spec = cfardet.sim.sceneSpec(40, clutter='k', clutterShape=Inf, cnrDb=20, ...
                                         region='range_edge', edgeAt=21);
            n = 20000;
            P = cfardet.sim.makeScenes(spec, n, [10 * ones(n, 1), 30 * ones(n, 1)], 10, 1);
            tc.verifyEqual(mean(P(:, 10)), 1 + 10, 'RelTol', 0.05);
            tc.verifyEqual(mean(P(:, 30)), 101 * (1 + 10), 'RelTol', 0.05);
        end

        function regions(tc)
            spec = cfardet.sim.sceneSpec([10 12], clutter='k', region='doppler_band', ...
                                         band=[1 2]);
            m = cfardet.sim.clutterRegion(spec);
            tc.verifyEqual(find(m(1, :)), [1 2 3 11 12]);
            spec = cfardet.sim.sceneSpec(10, clutter='weibull', clutterShape=1, ...
                                         region='range_edge', edgeAt=4);
            tc.verifyEqual(cfardet.sim.clutterRegion(spec), [false(1, 3) true(1, 7)]);
            tc.verifyEqual(cfardet.sim.meanBackground(spec), [ones(1, 3) 101 * ones(1, 7)]);
        end

        function cellRatioMeanInNoise(tc)
            % For CA with N cells, E[z0 / Z] = N / (N - 1) in exponential noise.
            rng(8, 'twister');
            r = cfardet.sim.cellRatios(24, 200000, methods={'ca'});
            tc.verifyEqual(mean(r.ca), 24 / 23, 'RelTol', 0.01);
        end

    end
end
