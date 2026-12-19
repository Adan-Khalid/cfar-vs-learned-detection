function net = detectorNet(channels, dilations)
%DETECTORNET Small fully convolutional detector: one score (logit) per range-Doppler cell.
%   net = cfardet.learn.detectorNet(channels, dilations) builds an initialised dlnetwork:
%   one 3 x 3 convolution with ReLU per dilation (padding keeps the map size), then a 1 x 1
%   convolution to one output channel. Defaults 16 channels and dilations [1 2 4 2 1],
%   which give a receptive field of 1 + 2 sum(dilations) = 21 cells, close to the CFAR
%   window (design/design_calculations.m), and 9,457 parameters. There is no input layer:
%   the network is initialised from a 64 x 64 example map, and since every layer is a
%   convolution the same network scores 64 x 64 crops and 128 x 255 maps. Needs the Deep
%   Learning Toolbox.
if nargin < 1
    channels = 16;
end
if nargin < 2
    dilations = [1 2 4 2 1];
end
parts = cell(2 * numel(dilations) + 1, 1);
for i = 1:numel(dilations)
    parts{2 * i - 1} = convolution2dLayer(3, channels, 'DilationFactor', dilations(i), ...
                                          'Padding', 'same', 'Name', sprintf('conv%d', i));
    parts{2 * i} = reluLayer('Name', sprintf('relu%d', i));
end
parts{end} = convolution2dLayer(1, 1, 'Name', 'score');
net = dlnetwork(vertcat(parts{:}), dlarray(zeros(64, 64, 1, 1, 'single'), 'SSCB'));
end
