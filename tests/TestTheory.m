classdef TestTheory < matlab.unittest.TestCase
    %TESTTHEORY False-alarm and detection probabilities of the CFAR detectors (+cfardet/+theory).

    methods (TestClassSetup)

        function addRepository(~)
            addpath(fileparts(fileparts(mfilename('fullpath'))));
        end

    end

    methods (Test)

        function caThresholdHasClosedForm(tc)
            % One look: Pfa = (1 + alpha / N)^-N, so alpha = N (Pfa^(-1/N) - 1).
            for n = [8 24 64]
                a = cfardet.theory.alphaFor('ca', 1e-4, n);
                tc.verifyEqual(a, n * (1e-4^(-1 / n) - 1), 'RelTol', 1e-9);
            end
            tc.verifyEqual(cfardet.theory.pfaCa(7.3, 16), (1 + 7.3 / 16)^-16, 'RelTol', 1e-12);
        end

        function alphaGivesDesignPfa(tc)
            for m = {'ca', 'go', 'so', 'os'}
                for p = [1e-2 1e-4 1e-6]
                    a = cfardet.theory.alphaFor(m{1}, p, 24);
                    tc.verifyEqual(cfardet.theory.pfa(m{1}, a, 24), p, 'RelTol', 1e-7);
                end
            end
        end

        function closedFormsMatchIntegration(tc)
            for m = {'go', 'so', 'os'}
                for a = [0.5 3 9]
                    closed = cfardet.theory.pfa(m{1}, a, 24);
                    numeric = cfardet.theory.expectOverBackground(@(z) exp(-a * z), m{1}, 24, ...
                                                                  1, [], []);
                    tc.verifyEqual(numeric, closed, 'RelTol', 1e-6);
                end
            end
        end

        function caSeveralLooksMatchesIntegration(tc)
            a = 2;
            closed = cfardet.theory.pfa('ca', a, 32, 8);
            numeric = cfardet.theory.expectOverBackground(@(z) gammainc(a * z, 8, 'upper'), ...
                                                          'ca', 32, 8, [], []);
            tc.verifyEqual(numeric, closed, 'RelTol', 1e-6);
        end

        function goPlusSoIsTwiceOneSide(tc)
            % P_GO + P_SO = 2 (1 + T)^-n for equal halves of n cells and one look.
            for a = [1 5 12]
                n = 12;
                s = cfardet.theory.pfaGoK1(a, n) + cfardet.theory.pfaSoK1(a, n);
                tc.verifyEqual(s, 2 * (1 + a / n)^(-n), 'RelTol', 1e-12);
            end
        end

        function osHasProductForm(tc)
            n = 24;
            k = 18;
            a = 9.3;
            i = 0:k - 1;
            tc.verifyEqual(cfardet.theory.pfaOsK1(a, n, k), prod((n - i) ./ (n - i + a)), ...
                           'RelTol', 1e-12);
        end

        function swerlingOneIsShiftedPfa(tc)
            a = cfardet.theory.alphaFor('os', 1e-4, 24);
            p = cfardet.theory.pd('os', a, 13, 24, 1, [], [], 1);
            tc.verifyEqual(p, cfardet.theory.pfa('os', a / (1 + 10^1.3), 24), 'RelTol', 1e-12);
        end

        function knownDetectionNumbers(tc)
            % Ideal detector at Pd 0.9 and Pfa 1e-4: 11.75 dB (Swerling 0) and 19.37 dB
            % (Swerling 1, 1 + SNR = ln(1e4) / ln(1 / 0.9)).
            s0 = cfardet.theory.requiredSnrDb(@(s) cfardet.theory.pdIdeal(1e-4, s, 1, 0), 0.9);
            s1 = cfardet.theory.requiredSnrDb(@(s) cfardet.theory.pdIdeal(1e-4, s, 1, 1), 0.9);
            tc.verifyEqual(s0, 11.75, 'AbsTol', 0.01);
            tc.verifyEqual(s1, 10 * log10(log(1e4) / log(1 / 0.9) - 1), 'AbsTol', 1e-4);
            tc.verifyEqual(cfardet.theory.cfarLossDb('ca', 16, 1e-4, 0.9, 1, [], [], 0), 1.33, ...
                           'AbsTol', 0.01);
        end

        function lossFallsWithMoreTrainingCells(tc)
            loss = arrayfun(@(n) cfardet.theory.cfarLossDb('ca', n, 1e-4, 0.9, 1, [], [], 1), ...
                            [8 16 32 64]);
            tc.verifyTrue(all(diff(loss) < 0));
            tc.verifyTrue(all(loss > 0));
        end

        function noncentralTailWithoutSignal(tc)
            % With zero noncentrality the tail is the central chi-square tail.
            x = [0.5 4 12];
            tc.verifyEqual(cfardet.theory.ncx2Upper(x, 16, 0), gammainc(x / 2, 8, 'upper'), ...
                           'RelTol', 1e-10);
        end

        function eightLookThresholdsSolve(tc)
            for m = {'ca', 'go', 'so', 'os'}
                a = cfardet.theory.alphaFor(m{1}, 1e-4, 248, 8, [], []);
                tc.verifyEqual(cfardet.theory.pfa(m{1}, a, 248, 8), 1e-4, 'RelTol', 1e-6);
            end
        end

    end
end
