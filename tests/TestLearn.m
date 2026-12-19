classdef (TestTags = {'DeepLearning'}) TestLearn < matlab.unittest.TestCase
    %TESTLEARN The detector network, scoring and training with resume (+cfardet/+learn).
    %Needs the Deep Learning Toolbox: tagged so a run without it can leave these out.

    methods (TestClassSetup)

        function addRepository(tc)
            root = fileparts(fileparts(mfilename('fullpath')));
            addpath(root, fullfile(root, 'src'));
            tc.assumeFalse(isempty(which('dlnetwork')), 'needs the Deep Learning Toolbox');
        end

    end

    methods (Test)

        function networkHasTheDesignSizeAndKeepsTheMapSize(tc)
            net = cfardet.learn.detectorNet();
            n = sum(cellfun(@numel, net.Learnables.Value));
            tc.verifyEqual(n, 9457);           % design/design_calculations.m
            sizes = {[64 64], [128 255]};
            for i = 1:numel(sizes)
                X = dlarray(rand([sizes{i} 1 2], 'single'), 'SSCB');
                Z = predict(net, X);
                tc.verifyEqual(size(Z), [sizes{i} 1 2]);
            end
        end

        function scoresHaveTheShapeOfTheMaps(tc)
            rng(3, 'twister');
            net = cfardet.learn.detectorNet(4, [1 2]);
            P = rand(3, 40, 50, 'single') + 0.1;
            S = cfardet.learn.scoreMaps(net, P, 'log_median', 2);
            tc.verifyEqual(size(S), [3 40 50]);
            tc.verifyTrue(all(isfinite(S(:))));
        end

        function trainingStopsAndResumes(tc)
            fx = tc.applyFixture(matlab.unittest.fixtures.TemporaryFolderFixture);
            ck = fullfile(fx.Folder, 'tiny_checkpoint.mat');
            [~, h] = cfardet.learn.trainDetector(tinyConfig(2), @tinySampler, ck);
            tc.verifyEqual(h.epoch.', 1:2);
            tc.verifyEqual(sum(h.best), 1);
            d = dir(ck);
            tc.verifyLessThan(d.bytes, 2^20);   % the state only, no validation maps
            % One more epoch allowed: training carries on from epoch 2 to epoch 3, and the
            % first two epochs are the ones already logged.
            [~, h3] = cfardet.learn.trainDetector(tinyConfig(3), @tinySampler, ck);
            tc.verifyEqual(h3.epoch.', 1:3);
            tc.verifyEqual(h3.train_loss(1:2), h.train_loss);
        end

    end
end

function cfg = tinyConfig(epochs)
    cfg.name = 'tiny';
    cfg.seed = 11;
    cfg.model = struct('channels', 4, 'dilations', [1 2], 'input', 'log_median');
    cfg.training = struct('maps_per_epoch', 8, 'batch_size', 4, 'epochs', epochs, ...
                          'learning_rate', 1e-3, 'positive_weight', 5, ...
                          'early_stop_patience', 10);
    cfg.calibration = struct('validation_maps', 4);
end

function [P, labels, mask] = tinySampler(batch, withTargets, ~)
    % Exponential noise on 16 x 16 maps with one target 20 dB up at a random cell.
    P = -log(rand(batch, 16, 16, 'single'));
    labels = zeros(batch, 16, 16, 'single');
    mask = ones(batch, 16, 16, 'single');
    if withTargets
        for b = 1:batch
            i = randi(16);
            j = randi(16);
            P(b, i, j) = P(b, i, j) + 100;
            labels(b, i, j) = 1;
        end
    end
end
