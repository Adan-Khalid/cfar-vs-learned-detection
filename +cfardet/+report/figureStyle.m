function S = figureStyle()
%FIGURESTYLE Colours and sizes shared by every MATLAB figure of the repository.
%   S = cfardet.report.figureStyle() returns one look for all figures: an opaque white
%   background (so a figure reads the same on light and dark pages), 10 pt text, a light
%   grey grid and muted axes. Detector colours and markers come from
%   cfardet.report.detectorStyle.

S.background = [1 1 1];
S.ink = [11 11 11] / 255;          % titles and labels
S.muted = [82 81 78] / 255;        % axes, ticks, design and theory lines
S.grid = [225 224 217] / 255;
S.scored = [42 120 214] / 255;     % boxes of scored road users
S.otherLabel = [138 137 132] / 255;
S.stray = [227 73 72] / 255;       % stray detections
S.measured = [42 120 214] / 255;
S.simulated = [235 104 52] / 255;
S.band = [0.94 0.94 0.92];         % speeds below the moving-detection limit
S.fontSize = 10;
S.mapDb = [0 25];                  % colour range of range-Doppler maps, dB above the floor
S.mapColormap = flipud(gray(256)); % stronger cells darker
end
