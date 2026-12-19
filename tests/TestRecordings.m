classdef TestRecordings < matlab.unittest.TestCase
    %TESTRECORDINGS Label speeds, matching, scoring and the chip-style detector, on small
    %made-up inputs (+cfardet/+data, +cfardet/+eval, cfardet.detect.chipCaso).

    methods (TestClassSetup)

        function addRepository(~)
            root = fileparts(fileparts(mfilename('fullpath')));
            addpath(root, fullfile(root, 'src'));
        end

    end

    methods (Test)

        function labelSpeedFollowsATrack(tc)
            % An object moving straight away at 2 m/s for 21 frames at 30 frames per
            % second: the fitted radial speed is 2 wherever at least 10 of the 11 frames
            % of the window hold the object (frames 4 to 16), and missing nearer the ends.
            frames = 0:20;
            labels = cell(numel(frames), 1);
            for k = 1:numel(frames)
                labels{k} = labelRows(7, 0, 0, 5 + 2 * frames(k) / 30);
            end
            S = cfardet.data.labelRadialSpeeds(labels, frames, 30, 5, 20);
            tc.verifyEqual(S.frame.', 4:16);
            tc.verifyEqual(S.speed, 2 * ones(13, 1), 'AbsTol', 1e-9);
            tc.verifyTrue(all(S.uid == 7));
        end

        function labelSpeedDropsJumpsAndDoubles(tc)
            % A track that jumps 20 m between frames 9 and 10 gives a fitted ground speed
            % of 27 m/s or more in every window that holds the jump (frames 5 to 14), so
            % no speed there. The object is listed twice in frame 2, so frame 2 is left
            % out, and frames 0 to 4 have too few frames in their windows. Only frames 15
            % and 16 keep a speed (0: the object stands still after the jump).
            frames = 0:20;
            labels = cell(numel(frames), 1);
            for k = 1:numel(frames)
                y = 5 + 20 * (frames(k) >= 10);
                labels{k} = labelRows(3, 0, 0, y);
            end
            labels{3} = [labels{3}; labelRows(3, 0, 0, 9)];
            S = cfardet.data.labelRadialSpeeds(labels, frames, 30, 5, 20);
            tc.verifyEqual(S.frame.', [15 16]);
            tc.verifyEqual(S.speed, [0; 0], 'AbsTol', 1e-9);
        end

        function matchUsesGateToleranceAndWrap(tc)
            vMax = 4;
            detR = [10; 13; 10];
            detV = [vMax - 0.1; 1; 2];
            labR = [10.5 20];
            labV = [-vMax + 0.2, NaN];
            gate = [2 1];
            M = cfardet.eval.matchDetections(detR, detV, labR, labV, gate, 0.5, vMax);
            % 1: speeds 0.3 m/s apart across the wrap; 2: 2.5 m from the label, outside its
            % 2 m gate; 3: 2.2 m/s from the label, beyond the 0.5 m/s tolerance. Label 2
            % (no speed) is 7 m or more from all three.
            tc.verifyEqual(M, logical([1 0; 0 0; 0 0]));
            M = cfardet.eval.matchDetections(20.5, -3, labR, labV, gate, 0.5, vMax);
            tc.verifyEqual(M, logical([0 1]));       % no speed: matched on range alone
        end

        function labelTableScoresMovingRoadUsers(tc)
            rc = cfardet.settings('recordings');
            L = [labelRows(1, 0, 0, 10)          % pedestrian at 1 m/s: scored
                 labelRows(2, 1, 0, 10)          % class 1 is not scored
                 labelRows(3, 0, 0, 12)          % too slow
                 labelRows(4, 0, 0, 30)          % beyond 27.6 m
                 labelRows(5, 2, 0, 15)          % car without a speed
                 labelRows(6, 0, 20, 5)];        % 76 degrees off the boresight
            speeds = array2table([0 1 1; 0 2 1; 0 3 0.2; 0 4 1; 0 6 1], ...
                                 'VariableNames', {'frame', 'uid', 'speed'});
            T = cfardet.data.labelTable(L, speeds, 0, rc);
            tc.verifyEqual(T.scored.', logical([1 0 0 0 0 0]));
            tc.verifyEqual(T.range(1), 10, 'AbsTol', 1e-12);
            tc.verifyEqual(T.gate(1), 1.5);
        end

        function chipStyleMarginFindsAStrongCell(tc)
            rng(5, 'twister');
            P = -log(rand(128, 255));            % exponential noise, mean 1
            P(60, 100) = 1000;                   % 30 dB
            m = cfardet.detect.chipCaso(P);
            tc.verifyEqual(size(m), [128 255]);
            tc.verifyGreaterThan(m(60, 100), 20);
            tc.verifyLessThan(abs(median(m(:))), 3);
        end

        function foundAndStrayAtAThreshold(tc)
            [D, edges] = scoredRecordings();
            [k, n, st, fr] = cfardet.eval.foundStray(D, 1, 1, 3, edges, 'any');
            tc.verifyEqual([k n st fr], [2 5 5 20]);
            k = cfardet.eval.foundStray(D, 1, 1, 1, edges, 'any');
            tc.verifyEqual(k, 3);                % 5, 2 and 7 are above 1
            k = cfardet.eval.foundStray(D, 1, 1, 1, edges, 'moving');
            tc.verifyEqual(k, 2);                % only 5 and 7 came from moving detections
        end

        function strayThresholdIsTheLowestEdgeThatHoldsTheRate(tc)
            [D, edges] = scoredRecordings();
            % stray statistics: 2 in [2, 3), 4 in [3, 4), 1 in [6, 7); 20 frames
            tc.verifyEqual(cfardet.eval.strayThreshold(D, 1, 1, 0.25, edges), 3);
            tc.verifyEqual(cfardet.eval.strayThreshold(D, 1, 1, 0.05, edges), 4);
            tc.verifyEqual(cfardet.eval.strayThreshold(D, 1, 1, 0, edges), 7);
        end

        function bootstrapOfADetectorAgainstItselfIsZero(tc)
            [D, ~] = scoredRecordings();
            [lo, hi] = cfardet.eval.foundDiffBootstrap(D, 1, 3, 1, 3, 1, 200, 1);
            tc.verifyEqual([lo hi], [0 0]);
            % Threshold 1 finds more than threshold 8 in both recordings (2 to 0, 1 to 0),
            % so every resample gives a positive difference.
            [lo, hi] = cfardet.eval.foundDiffBootstrap(D, 1, 1, 1, 8, 1, 200, 1);
            tc.verifyGreaterThan(lo, 0);
            tc.verifyGreaterThanOrEqual(hi, lo);
        end

        function calibrationLeavesTheTargetShareAbove(tc)
            scores = (1:100000).';
            thr = cfardet.learn.calibrateThreshold(scores, 1e-4);
            tc.verifyEqual(sum(scores > thr), 10);
            tc.verifyError(@() cfardet.learn.calibrateThreshold(scores(1:5000), 1e-4), ...
                           'cfardet:calibrate');
        end

    end
end

function L = labelRows(uid, cls, px, py)
    L = table(uid, cls, px, py, 1, 1, 'VariableNames', {'uid', 'cls', 'px', 'py', 'wid', 'len'});
end

function [D, edges] = scoredRecordings()
    % Two recordings of 10 frames, one detector, one speed tolerance, histogram edges 0 to 10.
    edges = 0:10;
    D = cell(2, 1);
    D{1} = struct('frames', 10, 'best', [5; 2; -Inf], 'bestMoving', [5; -Inf; -Inf], ...
                  'hist', {{[0 0 0 4 0 0 1 0 0 0].'}});
    D{2} = struct('frames', 10, 'best', [7; 1], 'bestMoving', [7; -Inf], ...
                  'hist', {{[0 0 2 0 0 0 0 0 0 0].'}});
end
