classdef TestEval < matlab.unittest.TestCase
    %TESTEVAL Rates, intervals and pass rules (+cfardet/+eval).

    methods (TestClassSetup)

        function addRepository(~)
            addpath(fileparts(fileparts(mfilename('fullpath'))));
        end

    end

    methods (Test)

        function clopperPearsonEdges(tc)
            % No successes: [0, 1 - (alpha/2)^(1/n)]; all successes: [(alpha/2)^(1/n), 1].
            n = 50;
            [lo, hi] = cfardet.eval.clopperPearson(0, n, 0.95);
            tc.verifyEqual(lo, 0);
            tc.verifyEqual(hi, 1 - 0.025^(1 / n), 'RelTol', 1e-10);
            [lo, hi] = cfardet.eval.clopperPearson(n, n, 0.95);
            tc.verifyEqual(lo, 0.025^(1 / n), 'RelTol', 1e-10);
            tc.verifyEqual(hi, 1);
        end

        function intervalsHoldTheEstimate(tc)
            k = [3; 40; 97];
            n = [100; 100; 100];
            [lo, hi] = cfardet.eval.clopperPearson(k, n);
            tc.verifyTrue(all(lo < k ./ n & k ./ n < hi));
            [lo2, hi2] = cfardet.eval.wilson(k, n);
            tc.verifyTrue(all(lo2 < k ./ n & k ./ n < hi2));
            [lo3, hi3] = cfardet.eval.clopperPearson(k, n, 0.999);
            tc.verifyTrue(all(lo3 < lo & hi < hi3));
        end

        function bootstrapLevelIsPaired(tc)
            % 400 maps of 4 targets whose detection rate climbs through 0.9 at 5 dB. The
            % second detector is a copy (difference 0 in every draw), the third never gets
            % there (NaN).
            rng(5, 'twister');
            levels = 0:2:10;
            p = [0.4 0.6 0.85 0.95 0.99 1];
            H = zeros(400, 6, 3);
            for i = 1:6
                H(:, i, 1) = sum(rand(400, 4) < p(i), 2);
            end
            H(:, :, 2) = H(:, :, 1);
            H(:, :, 3) = min(H(:, :, 1), 2);
            B = cfardet.eval.bootstrapLevel(H, 4, levels, 0.9, 200);
            tc.verifySize(B, [200 3]);
            tc.verifyEqual(B(:, 1), B(:, 2));
            tc.verifyTrue(all(isnan(B(:, 3))));
            tc.verifyEqual(median(B(:, 1)), 5, 'AbsTol', 0.5);
            tc.verifyGreaterThan(std(B(:, 1)), 0);
        end

        function requiredLevelInterpolates(tc)
            x = [0 2 4 6];
            y = [0.1 0.3 0.7 0.95];
            tc.verifyEqual(cfardet.eval.requiredLevel(x, y, 0.5), 3, 'AbsTol', 1e-12);
            tc.verifyEqual(cfardet.eval.requiredLevel(x, y, 0.05), 0);
            tc.verifyTrue(isnan(cfardet.eval.requiredLevel(x, y, 0.99)));
        end

        function familyRule(tc)
            T = table((1:20).', 'VariableNames', {'id'});
            k = 100 * ones(20, 1);
            T = cfardet.eval.checkRates(T, k, 1e6 * ones(20, 1), 1e-4 * ones(20, 1));
            tc.verifyTrue(cfardet.eval.familyPass(T));
            k(1) = 200;   % far outside: fails the 99.9 % part of the rule
            T = cfardet.eval.checkRates(T, k, 1e6 * ones(20, 1), 1e-4 * ones(20, 1));
            [ok, s] = cfardet.eval.familyPass(T);
            tc.verifyFalse(ok);
            tc.verifyEqual(s.outside999, 1);
        end

        function smallFamilyAllowsChanceMisses(tc)
            % Four comparisons: chance alone puts up to 2 outside 95 % (99.9 % point of
            % Binomial(4, 0.05)). z = 2.5 is outside 95 % but inside the family-wise interval.
            T = table((1:4).', 'VariableNames', {'id'});
            T = cfardet.eval.checkRates(T, [125; 100; 100; 100], 1e6, 1e-4 * ones(4, 1));
            [ok, s] = cfardet.eval.familyPass(T);
            tc.verifyTrue(ok);
            tc.verifyEqual([s.outside95 s.allowed95 s.outside999], [1 2 0]);
        end

        function pValueMatchesInterval(tc)
            % p0 is inside the Clopper-Pearson interval of confidence 1 - d exactly when the
            % exact two-sided p-value is at least d.
            k = [0; 3; 40; 97; 100];
            n = 100 * ones(5, 1);
            for p0 = [0.01 0.2 0.5 0.9]
                T = cfardet.eval.checkRates(table(k), k, n, p0 * ones(5, 1));
                tc.verifyEqual(T.inside95, T.p_value >= 0.05);
                tc.verifyEqual(T.inside999, T.p_value >= 0.001);
            end
        end

    end
end
