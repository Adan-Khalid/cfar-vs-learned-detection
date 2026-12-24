classdef TestDetect < matlab.unittest.TestCase
    %TESTDETECT CA, GO, SO and OS-CFAR against direct loops (+cfardet/+detect).

    methods (TestClassSetup)

        function addRepository(~)
            addpath(fileparts(fileparts(mfilename('fullpath'))));
        end

    end

    methods (Test)

        function windowCounts(tc)
            tc.verifyEqual(cfardet.detect.nTraining2d([2 2], [8 4]), 248);
            tc.verifyEqual(cfardet.detect.halves2d([2 2], [8 4], 1), 120);
            tc.verifyEqual(cfardet.detect.halves2d([2 2], [8 4], 2), 116);
            tc.verifyEqual(nnz(cfardet.detect.ringMask2d([2 2], [8 4])), 248);
        end

        function cfar1dMatchesDirectLoop(tc)
            rng(0, 'twister');
            p = -log(rand(1, 40));
            g = 2;
            t = 6;
            for e = {'wrap', 'reflect'}
                idx = cfardet.detect.padIndex(numel(p), g + t, e{1});
                xp = p(idx);
                for m = {'ca', 'go', 'so', 'os'}
                    r = cfardet.detect.cfar1d(p, m{1}, guard=g, train=t, pfa=1e-3, edge=e{1});
                    ref = zeros(1, numel(p));
                    for j = 1:numel(p)
                        c = j + g + t;
                        lead = xp(c - g - t:c - g - 1);
                        lag = xp(c + g + 1:c + g + t);
                        switch m{1}
                            case 'ca'
                                ref(j) = mean([lead lag]);
                            case 'go'
                                ref(j) = max(mean(lead), mean(lag));
                            case 'so'
                                ref(j) = min(mean(lead), mean(lag));
                            case 'os'
                                v = sort([lead lag]);
                                ref(j) = v(cfardet.theory.defaultRank(2 * t));
                        end
                    end
                    tc.verifyEqual(r.background, ref, 'RelTol', 1e-10);
                end
            end
        end

        function cfar2dMatchesDirectLoop(tc)
            rng(1, 'twister');
            P = -log(rand(14, 11));
            g = [1 1];
            t = [3 2];
            h = g + t;
            Xp = P(cfardet.detect.padIndex(14, h(1), 'reflect'), ...
                   cfardet.detect.padIndex(11, h(2), 'wrap'));
            for split = [1 2]
                for m = {'ca', 'go', 'so', 'os'}
                    r = cfardet.detect.cfar2d(P, m{1}, guard=g, train=t, pfa=1e-3, ...
                                              edge={'reflect', 'wrap'}, splitAxis=split);
                    ref = zeros(size(P));
                    for i = 1:14
                        for j = 1:11
                            [ring, first, second] = TestDetect.windowValues(Xp, i, j, g, h, ...
                                                                            split);
                            switch m{1}
                                case 'ca'
                                    ref(i, j) = mean(ring);
                                case 'go'
                                    ref(i, j) = max(mean(first), mean(second));
                                case 'so'
                                    ref(i, j) = min(mean(first), mean(second));
                                case 'os'
                                    v = sort(ring);
                                    ref(i, j) = v(cfardet.theory.defaultRank(numel(ring)));
                            end
                        end
                    end
                    tc.verifyEqual(r.background, ref, 'RelTol', 1e-10);
                end
            end
        end

        function truncateUsesExistingCells(tc)
            p = 1:30;
            r = cfardet.detect.cfar1d(p, 'ca', guard=1, train=4, pfa=1e-2, edge='truncate');
            tc.verifyEqual(r.background(1), mean(p(3:6)), 'RelTol', 1e-12);
            tc.verifyGreaterThan(r.threshold(1) / r.background(1), ...
                                 r.threshold(15) / r.background(15));
            tc.verifyEqual(r.threshold(15) / r.background(15), ...
                           cfardet.theory.alphaFor('ca', 1e-2, 8), 'RelTol', 1e-10);
        end

        function truncateKeepsDesignRateAtCorner(tc)
            % At a map corner every detector gets its own factor for the cells it has. At
            % cell (1, 1) the upper range half is empty and 64 cells remain, so CA, GO and OS
            % need a larger factor than with the full ring, and SO, left with one half, is
            % CA-CFAR on those 64 cells.
            P = ones(30, 20);
            for m = {'ca', 'go', 'os'}
                r = cfardet.detect.cfar2d(P, m{1}, edge={'truncate', 'truncate'});
                tc.verifyTrue(all(isfinite(r.threshold(:))));
                tc.verifyGreaterThan(r.threshold(1, 1), r.threshold(15, 10));
            end
            r = cfardet.detect.cfar2d(P, 'so', edge={'truncate', 'truncate'});
            tc.verifyTrue(all(isfinite(r.threshold(:))));
            tc.verifyEqual(r.threshold(1, 1), cfardet.theory.alphaFor('ca', 1e-4, 64), ...
                           'RelTol', 1e-6);
        end

        function cellsLimitTheWork(tc)
            rng(9, 'twister');
            P = -log(rand(5, 60));
            cells = false(size(P));
            cells(:, 30) = true;
            for m = {'ca', 'os'}
                full = cfardet.detect.cfar1d(P, m{1});
                part = cfardet.detect.cfar1d(P, m{1}, cells=cells);
                tc.verifyEqual(part.background(:, 30), full.background(:, 30), 'RelTol', 1e-12);
                tc.verifyTrue(all(isnan(part.background(:, 1))));
                tc.verifyFalse(any(part.mask(:, 1)));
            end
        end

        function logtMatchesDirectLoop(tc)
            rng(3, 'twister');
            P = -log(rand(14, 13));
            g = [1 1];
            t = [3 2];
            h = g + t;
            T = cfardet.detect.logt2d(P, g, t);
            ref = zeros(size(P));
            for i = 1:14
                for j = 1:13
                    v = [];
                    for a = -h(1):h(1)
                        for b = -h(2):h(2)
                            if abs(a) > g(1) || abs(b) > g(2)
                                v(end + 1) = log(P(mod(i + a - 1, 14) + 1, ...
                                                   mod(j + b - 1, 13) + 1)); %#ok<AGROW>
                            end
                        end
                    end
                    ref(i, j) = (log(P(i, j)) - mean(v)) / std(v, 1);
                end
            end
            tc.verifyEqual(T, ref, 'RelTol', 1e-9, 'AbsTol', 1e-9);
        end

        function logtIgnoresWeibullShapeAndLevel(tc)
            % Exponential power to the power k, times any level, is Weibull clutter of another
            % shape. The log-t statistic of every cell must stay the same, so its false-alarm
            % rate does too.
            rng(4, 'twister');
            P = -log(rand(40, 32));
            T = cfardet.detect.logt2d(P, [2 2], [8 4]);
            for k = [0.7 1.6 3.3]
                tc.verifyEqual(cfardet.detect.logt2d(25 * P.^k, [2 2], [8 4]), T, ...
                               'RelTol', 1e-8, 'AbsTol', 1e-8);
            end
        end

        function localMaximaFindsPeaks(tc)
            P = zeros(12, 10);
            P(4, 5) = 5;
            P(4, 6) = 3;
            P(10, 2) = 7;
            peaks = cfardet.detect.localMaxima2d(P);
            tc.verifyTrue(peaks(4, 5));
            tc.verifyFalse(peaks(4, 6));
            tc.verifyTrue(peaks(10, 2));
        end

    end

    methods (Static)

        function [ring, first, second] = windowValues(Xp, i, j, g, h, split)
            ring = [];
            first = [];
            second = [];
            for dr = -h(1):h(1)
                for dd = -h(2):h(2)
                    if abs(dr) <= g(1) && abs(dd) <= g(2)
                        continue
                    end
                    v = Xp(i + h(1) + dr, j + h(2) + dd);
                    ring(end + 1) = v; %#ok<AGROW>
                    if split == 1
                        off = dr;
                    else
                        off = dd;
                    end
                    if off < 0
                        first(end + 1) = v; %#ok<AGROW>
                    elseif off > 0
                        second(end + 1) = v; %#ok<AGROW>
                    end
                end
            end
        end

    end
end
