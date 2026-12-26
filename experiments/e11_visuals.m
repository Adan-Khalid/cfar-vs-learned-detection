function result = e11_visuals(mode, part)
%E11_VISUALS README pictures, drawn from the results of the earlier steps.
%
%   result = e11_visuals(mode, part) draws one of two sets of pictures and copies them to
%   assets/.
%   part 'sim' (the default; needs no recordings) writes to reports/e11_visuals/:
%     hero.png            two simulated radar maps with the same known targets in two kinds of
%                         clutter (e07 example_scenes.csv), and what CA-CFAR with its
%                         noise-theory threshold, then CA-CFAR, log-t CFAR and the network
%                         with the shared calibration make of them. The detectors are fixed
%                         here, not picked from the results; scene_counts.csv has the counts
%                         of every detector on these maps and its average per map
%     clutter_curves.png  every threshold set on the same calibration maps, against the
%                         Weibull shape: false-alarm rate and SINR for Pd 0.9 (e07
%                         compare_summary.csv)
%     social-preview.png  1280 x 640, for the repository's page: the map in spiky clutter
%                         as a surface with its true targets circled, and the worst
%                         false-alarm rates of CA-CFAR and the network, same calibration
%                         (e07 shared_calibration.csv)
%   part 'recordings' writes to reports/e11_visuals_recordings/ and copies to assets/ as
%   hero_measured.png, example_frame.png, hero.gif and social-preview-measured.png:
%     hero.png            left: false-alarm rate with the thresholds as designed against the
%                         Weibull shape, simulated maps (e07 compare_summary.csv); right:
%                         labels found against stray detections per frame on the test days
%                         (e08 test operating_curves.csv), with the points matched on the
%                         tuning days (matched.csv) and their Wilson intervals
%     example_frame.png   one test-day frame with OS-CFAR's and the network's detections at
%                         the strict thresholds fixed on the tuning days. Frame rule, fixed
%                         before looking at any detection: the test-day frame with the most
%                         scored road users, the earliest on ties. Its counts go to
%                         example_frame.csv
%     hero.gif            that frame's map, then OS-CFAR's detections, then the network's,
%                         then the hero figure
%     social-preview.png  1280 x 640
%   checks.csv: every picture written and not empty, the preview 1280 x 640 and, for the
%   recordings, the animation under 8 MB.
if nargin < 1
    mode = 'full';
end
if nargin < 2
    part = 'sim';
end
assets = fullfile(cfardet.repoRoot(), 'assets');
if ~isfolder(assets)
    mkdir(assets);
end
rep = @(varargin) fullfile(cfardet.report.outDir(mode, varargin{1}), varargin{2:end});
switch part
    case 'sim'
        result = simPictures(mode, assets, rep);
    case 'recordings'
        result = recordingsPictures(mode, assets, rep);
    otherwise
        error('e11:part', 'part must be ''sim'' or ''recordings'', not ''%s''', part);
end
end

% ------------------------------------------------------------------ simulation pictures
function result = simPictures(mode, assets, rep)
out = cfardet.report.outDir(mode, 'e11_visuals');
csv = {'TextType', 'char', 'Delimiter', ','};
summary = readtable(rep('e07_compare_sim', 'compare_summary.csv'), csv{:});
decision = readtable(rep('e07_compare_sim', 'input_variant_decision.csv'), csv{:});
shared = readtable(rep('e07_compare_sim', 'shared_calibration.csv'), csv{:});
mainNet = decision.network{1};

% Hero figure: the same targets in two kinds of clutter, one row each
scenes = readtable(rep('e07_compare_sim', 'example_scenes.csv'), csv{:});
where = unique(scenes.condition, 'stable');
rowNames = {'K clutter, shape 1', 'Weibull clutter, shape 0.6'};
views = {
         'ca', 'designed', 'CA-CFAR, noise theory'
         'ca', 'shared', 'CA-CFAR, calibrated'
         'logt', 'shared', 'Log-t CFAR, calibrated'
         mainNet, 'shared', 'Small CNN, calibrated'
        };
nViews = size(views, 1);
fig = cfardet.report.newFigure(1500, 860);
tl = tiledlayout(fig, numel(where), nViews, 'TileSpacing', 'compact', 'Padding', 'compact');
for s = 1:numel(where)
    scene = scenes(strcmp(scenes.condition, where{s}), :);
    for i = 1:nViews
        ax = nexttile(tl);
        [hits, extra] = scenePanel(ax, scene, [views{i, 1} '_' views{i, 2}], 1);
        title(ax, {views{i, 3}, sprintf('%d of %d targets, %d false alarms', hits, ...
                                        sum(scene.target), extra)});
        if i == 1
            ylabel(ax, {rowNames{s}, 'Range cell'});
        end
    end
end
xlabel(tl, 'Doppler cell (speed)', 'FontSize', st0().fontSize);
marks = {'o', [0 131 60], 'Target found'; 's', [237 140 0], 'Target missed'
         'x', [214 60 40], 'False alarm'};
h = gobjects(1, 3);
for i = 1:3                              % empty lines that only fill the legend
    h(i) = plot(ax, NaN, NaN, marks{i, 1}, 'Color', marks{i, 2} / 255, 'LineWidth', 1.8, ...
                'MarkerSize', 8, 'DisplayName', marks{i, 3});
end
lg = legend(ax, h, 'Orientation', 'horizontal', 'Box', 'off');
lg.Layout.Tile = 'south';
writetable(sceneCounts(scenes, summary), fullfile(out, 'scene_counts.csv'));
heroPng = fullfile(out, 'hero.png');
cfardet.report.saveFigure(fig, heroPng);
close(fig);

% Every threshold set on the same calibration maps
fig = cfardet.report.newFigure(1100, 480);
tl = tiledlayout(fig, 1, 2, 'TileSpacing', 'loose', 'Padding', 'compact');
ax = nexttile(tl);
driftPanel(ax, summary, 1, shownDetectors(), 'pfa_ratio_shared');
title(ax, 'False alarms');
ax = nexttile(tl);
sinrPanel(ax, summary, 1, shownDetectors(), 'sinr_pd90_shared_db');
title(ax, 'Signal needed to detect 90 % of targets');
lg = legend(ax, 'Orientation', 'horizontal', 'NumColumns', 5, 'Box', 'off');
lg.Layout.Tile = 'south';            % one legend under both panels
title(tl, ['One threshold per detector, all set on the same calibration maps; Weibull ' ...
           'clutter 20 dB above noise'], 'FontSize', 11);
curvesPng = fullfile(out, 'clutter_curves.png');
cfardet.report.saveFigure(fig, curvesPng);
close(fig);

% Social preview, 1280 x 640: the scene of the last row, the spikier clutter
img = previewPicture(fullfile(out, 'social_preview_full.png'), scene, shared, mainNet, ...
                     numel(unique(summary.condition)));
previewPng = fullfile(out, 'social-preview.png');
imwrite(img, previewPng);

pics = {heroPng, previewPng, curvesPng};
for i = 1:numel(pics)
    copyfile(pics{i}, assets, 'f');
end
sizes = cellfun(@fileBytes, pics);
info = imfinfo(previewPng);
checks = {
          'README pictures written', all(sizes > 0), numel(pics), 'files', ...
          'hero.png, clutter_curves.png and social-preview.png, none empty'
          'Social preview size', isequal(double([info.Width info.Height]), [1280 640]), ...
          double(info.Width), 'pixels wide', '1280 x 640'
         };
result = cfardet.report.checkTable(checks, fullfile(out, 'checks.csv'));
end

% ------------------------------------------------------------------ recordings pictures
function result = recordingsPictures(mode, assets, rep)
out = cfardet.report.outDir(mode, 'e11_visuals_recordings');
summary = readtable(rep('e07_compare_sim', 'compare_summary.csv'), 'TextType', 'char');
curves = readtable(rep('e08_recordings', 'test', 'operating_curves.csv'), 'TextType', 'char');
matched = readtable(rep('e08_recordings', 'test', 'matched.csv'), 'TextType', 'char');
S = load(fullfile(cfardet.repoRoot(), 'run', 'e08', 'scores.mat'), 'R', 'names', 'thr', ...
         'nets');
choice = readtable(rep('e08_recordings', 'network_choice.csv'), 'TextType', 'char');
mainNet = choice.network{choice.chosen == 1};

% Hero figure
fig = cfardet.report.newFigure(1100, 460);
tl = tiledlayout(fig, 1, 2, 'TileSpacing', 'loose', 'Padding', 'compact');
ax = nexttile(tl);
driftPanel(ax, summary, 1);
title(ax, 'Simulated spiky clutter: false alarms, thresholds as designed');
legend(ax, 'Location', 'southoutside', 'NumColumns', 3, 'Box', 'off');
ax = nexttile(tl);
measuredPanel(ax, curves, matched, mainNet, true, 1);
title(ax, 'Measured 77 GHz car radar maps, test days: road users found');
legend(ax, 'Location', 'southoutside', 'NumColumns', 2, 'Box', 'off');
heroPng = fullfile(out, 'hero.png');
cfardet.report.saveFigure(fig, heroPng);
close(fig);

% Example frame
[F, frameRows] = exampleFrame(S, mainNet);
writetable(frameRows, fullfile(out, 'example_frame.csv'));
fig = cfardet.report.newFigure(1100, 500);
tl = tiledlayout(fig, 1, 2, 'TileSpacing', 'compact', 'Padding', 'compact');
for i = 1:2
    drawFrame(nexttile(tl), F, i, true);
end
title(tl, sprintf(['%s, frame %d (test day): thresholds fixed on the tuning days at 3 ' ...
                   'stray detections per frame'], F.recording, F.frame), 'Interpreter', ...
      'none', 'FontSize', 10);
framePng = fullfile(out, 'example_frame.png');
cfardet.report.saveFigure(fig, framePng);
close(fig);

% Animation: map, OS-CFAR, network, hero figure
gifFrames = cell(1, 4);
for i = 0:2
    fig = cfardet.report.newFigure(820, 540);
    drawFrame(axes(fig), F, max(i, 1), i > 0);
    if i == 0
        title(fig.CurrentAxes, sprintf('Measured range-Doppler map, %s frame %d', ...
                                       F.recording, F.frame), 'Interpreter', 'none');
    end
    gifFrames{i + 1} = render(fig, fullfile(out, sprintf('gif_frame_%d.png', i + 1)));
    close(fig);
end
gifFrames{4} = imread(heroPng);
gifFrames = padToCommon(gifFrames);
[h, w, ~] = size(gifFrames{1});
for i = 1:numel(gifFrames)                 % 1000 pixels wide keeps the file small
    gifFrames{i} = resample(gifFrames{i}, [round(h * 1000 / w) 1000]);
end
gifFile = fullfile(out, 'hero.gif');
cfardet.report.writeGif(gifFrames, gifFile, [2.5 3 3 5]);

% Social preview, 1280 x 640
st = cfardet.report.figureStyle();
fig = cfardet.report.newFigure(1280, 640);
annotation(fig, 'textbox', [0.04 0.82 0.92 0.15], 'String', ...
           'CFAR versus learned detection in clutter', 'FontSize', 26, 'FontWeight', ...
           'bold', 'Color', st.ink, 'EdgeColor', 'none');
nParams = S.nets{1}.parameters;
annotation(fig, 'textbox', [0.04 0.71 0.92 0.1], 'String', ...
           sprintf(['Four CFAR detectors checked against theory, a %s-parameter network, ' ...
                    'simulated spiky clutter and measured 77 GHz car radar maps'], ...
                   cfardet.report.thousands(nParams)), 'FontSize', 13, 'Color', st.muted, ...
           'EdgeColor', 'none');
ax = axes(fig, 'Position', [0.07 0.14 0.38 0.48]);
driftPanel(ax, summary, 1.2);
title(ax, 'False alarms in spiky clutter (simulated)');
ax = axes(fig, 'Position', [0.57 0.14 0.38 0.48]);
measuredPanel(ax, curves, matched, mainNet, false, 1.2);
title(ax, 'Road users found (measured, test days)');
legend(ax, 'Location', 'southeast', 'Box', 'off');
annotation(fig, 'textbox', [0.7 0.0 0.27 0.06], 'String', 'Adan Khalid', 'FontSize', 12, ...
           'Color', st.muted, 'EdgeColor', 'none', 'HorizontalAlignment', 'right');
img = render(fig, fullfile(out, 'social_preview_full.png'));
close(fig);
img = fitToSize(img, [640 1280]);
previewPng = fullfile(out, 'social-preview.png');
imwrite(img, previewPng);

% Copies for the README, beside the simulation pictures
pics = {heroPng, framePng, gifFile, previewPng};
names = {'hero_measured.png', 'example_frame.png', 'hero.gif', 'social-preview-measured.png'};
for i = 1:numel(pics)
    copyfile(pics{i}, fullfile(assets, names{i}), 'f');
end
sizes = cellfun(@fileBytes, pics);
info = imfinfo(previewPng);
gifMb = sizes(3) / 2^20;
checks = {
          'README pictures written', all(sizes > 0), numel(pics), 'files', ...
          'hero.png, example_frame.png, hero.gif, social-preview.png, none empty'
          'Animation small enough for the README', gifMb < 8, gifMb, 'MB', 'under 8 MB'
          'Social preview size', isequal(double([info.Width info.Height]), [1280 640]), ...
          double(info.Width), 'pixels wide', '1280 x 640'
         };
result = cfardet.report.checkTable(checks, fullfile(out, 'checks.csv'));
end

% ------------------------------------------------------------------ panels
function [hits, falseAlarms] = scenePanel(ax, T, flag, fs)
% One map as a grey picture (dark is strong) with its targets. flag names a detection column
% of T: found targets, missed targets and false alarms get their own markers.
nr = max(T.range_cell);
nd = max(T.doppler_cell);
Z = accumarray([T.range_cell T.doppler_cell], T.power_db, [nr nd]);
imagesc(ax, 1:nd, 1:nr, Z, [5 35]);
colormap(ax, 1 - 0.75 * repmat(linspace(0, 1, 256).', 1, 3));
hold(ax, 'on');
axis(ax, 'image');
ax.YDir = 'normal';
t = T.target == 1;
mark = @(sel, m, col, sz) plot(ax, T.doppler_cell(sel), T.range_cell(sel), m, 'Color', col, ...
                               'MarkerSize', sz * fs, 'LineWidth', 1.8 * fs);
d = T.(flag) == 1;
mark(d & ~t, 'x', [214 60 40] / 255, 6);
mark(t & d, 'o', [0 131 60] / 255, 9);
mark(t & ~d, 's', [237 140 0] / 255, 9);
hits = sum(t & d);
falseAlarms = sum(d & ~t);
cfardet.report.styleAxes(ax, false);
end

function img = previewPicture(file, scene, shared, mainNet, nConditions)
% The repository's picture, 1280 x 640. Left: title and worst false-alarm rate over the design
% rate, shared calibration. Right: the scene's power in dB as a surface, true targets circled.
% Power below floorDb is drawn at floorDb; nothing is smoothed.
sz = [640 1280];
floorDb = 16;
soft = [170 186 208] / 255;
yellow = [250 205 70] / 255;
green = [70 205 190] / 255;
stops = [16 38 74; 24 88 140; 28 150 160; 120 200 120; 250 205 70; 255 245 190] / 255;
fig = cfardet.report.newFigure(sz(2), sz(1));
fig.Color = [9 16 30] / 255;

nr = max(scene.range_cell);
nd = max(scene.doppler_cell);
Z = accumarray([scene.range_cell scene.doppler_cell], scene.power_db, [nr nd]);
Z = max(Z, floorDb);
place = [0.41 0.13 0.57 0.86];
ax = axes(fig, 'Position', place);
surf(ax, 1:nd, 1:nr, Z, 'EdgeColor', 'none', 'FaceColor', 'interp', 'FaceLighting', 'flat', ...
     'AmbientStrength', 0.6, 'DiffuseStrength', 0.6, 'SpecularStrength', 0.1);
colormap(ax, interp1(linspace(0, 1, size(stops, 1)), stops, linspace(0, 1, 256)));
clim(ax, [floorDb max(Z, [], 'all')]);
xlim(ax, [1 nd]);
ylim(ax, [1 nr]);
zlim(ax, [floorDb max(Z, [], 'all')]);
ax.DataAspectRatio = [1 1 1.4];
ax.Projection = 'perspective';
ax.Visible = 'off';
view(ax, -18, 32);
light(ax, 'Position', [-1 -1 1.5]);
camzoom(ax, 1.05);                      % also fixes the view angle, copied below
drawnow;

% The circles go on a second axes with the same camera, so that no peak hides them
t = scene.target == 1;
top = axes(fig, 'Position', place);
plot3(top, scene.doppler_cell(t), scene.range_cell(t), max(scene.power_db(t), floorDb), 'o', ...
      'Color', 'w', 'MarkerSize', 15, 'LineWidth', 2.4);
top.Visible = 'off';
for p = {'XLim', 'YLim', 'ZLim', 'DataAspectRatio', 'Projection', 'CameraPosition', ...
         'CameraTarget', 'CameraUpVector', 'CameraViewAngle'}
    top.(p{1}) = ax.(p{1});
end

page = axes(fig, 'Position', [0 0 1 1], 'XLim', [0 sz(2)], 'YLim', [0 sz(1)], 'YDir', ...
            'reverse', 'Visible', 'off');
put = @(x, y, txt, px, weight, col, side) ...
      text(page, x, y, txt, 'FontUnits', 'pixels', 'FontSize', px, 'FontWeight', weight, ...
           'Color', col, 'HorizontalAlignment', side, 'VerticalAlignment', 'top', ...
           'Interpreter', 'none');
lines = {'CFAR versus', 'Learned Detection', 'in Radar Clutter'};
for i = 1:3
    put(48, 44 + (i - 1) * 54, lines{i}, 46, 'bold', 'w', 'left');
end
put(48, 252, 'Worst false-alarm rate', 26, 'normal', 'w', 'left');
who = {'ca', 'CA-CFAR', yellow; mainNet, 'neural network', green};
for i = 1:2
    x = 48 + (i - 1) * 225;
    ratio = shared.worst_pfa_ratio(strcmp(shared.detector, who{i, 1}));
    put(x, 286, sprintf('%.3g%s', ratio, char(215)), 66, 'bold', who{i, 3}, 'left');
    put(x, 364, who{i, 2}, 25, 'normal', 'w', 'left');
end
put(48, 412, 'times the design rate, same calibration,', 21, 'normal', soft, 'left');
put(48, 440, sprintf('%d kinds of noise and clutter', nConditions), 21, 'normal', soft, 'left');
put(48, 572, 'Adan Khalid', 22, 'normal', soft, 'left');
put(1232, 572, sprintf('Simulated radar map. Circles: the %d true targets.', sum(t)), 22, ...
    'normal', 'w', 'right');
img = wholeFigure(fig, file, sz);
close(fig);
end

function T = sceneCounts(scenes, summary)
% What every detector finds on the example maps, and its average number of false alarms on a
% map of that size (e07's interior rate times the number of cells).
det = cfardet.settings('detectors');
where = unique(scenes.condition, 'stable');
vars = scenes.Properties.VariableNames;
flags = vars(endsWith(vars, {'_designed', '_shared'}));
rows = cell(numel(where) * numel(flags), 7);
n = 0;
for s = 1:numel(where)
    m = scenes(strcmp(scenes.condition, where{s}), :);
    for i = 1:numel(flags)
        cut = find(flags{i} == '_', 1, 'last');
        name = flags{i}(1:cut - 1);
        r = summary(strcmp(summary.condition, where{s}) & strcmp(summary.detector, name), :);
        if endsWith(flags{i}, '_shared')
            ratio = r.pfa_ratio_shared;
        else
            ratio = r.pfa_ratio;
        end
        d = m.(flags{i}) == 1;
        n = n + 1;
        rows(n, :) = {where{s}, name, flags{i}(cut + 1:end), sum(d & m.target == 1), ...
                      sum(m.target), sum(d & m.target ~= 1), ...
                      ratio * det.design_pfa * height(m)};
    end
end
T = cell2table(rows, 'VariableNames', {'condition', 'detector', 'threshold', ...
                                       'targets_found', 'targets', 'false_alarms', ...
                                       'average_false_alarms_per_map'});
end

function dets = shownDetectors()
% The detectors of the figures (config/compare_sim.json).
cs = cfardet.settings('compare_sim');
dets = reshape(cs.figure_detectors, 1, []);
end

function S = st0()
S = cfardet.report.figureStyle();
end

function driftPanel(ax, T, fs, dets, column)
% False-alarm rate against the Weibull shape: as designed, or another ratio column of T. A
% rate with no false alarm is drawn at the bottom of the axis.
S = cfardet.report.figureStyle();
hold(ax, 'on');
[cond, c] = weibullConditions(T);
if nargin < 4
    dets = shownDetectors();
end
if nargin < 5
    column = 'pfa_ratio';
end
for d = 1:numel(dets)
    y = 1e-4 * columnOf(T, cond, dets{d}, column);
    curve(ax, c, max(y, 1e-7), dets{d}, fs);
end
yline(ax, 1e-4, '--', 'Color', S.muted, 'LineWidth', fs, 'HandleVisibility', 'off');
ax.YScale = 'log';
ylim(ax, [1e-7 1]);
xlabel(ax, 'Weibull shape c (spikier to the left)');
ylabel(ax, 'False-alarm rate (dashed: design; bottom: none seen)');
cfardet.report.styleAxes(ax);
end

function sinrPanel(ax, T, fs, dets, column)
% SINR for Pd 0.9 against the Weibull shape. A detector that does not reach Pd 0.9 by the top
% SINR has no point there (the line has a gap).
hold(ax, 'on');
[cond, c] = weibullConditions(T);
for d = 1:numel(dets)
    curve(ax, c, columnOf(T, cond, dets{d}, column), dets{d}, fs);
end
xlabel(ax, 'Weibull shape c (spikier to the left)');
ylabel(ax, 'SINR for Pd 0.9 (dB, lower is better)');
cfardet.report.styleAxes(ax);
end

function y = columnOf(T, cond, det, column)
v = T.(column);
y = cellfun(@(s) v(strcmp(T.condition, s) & strcmp(T.detector, det)), cond);
end

function curve(ax, x, y, det, fs)
% One detector's line, the networks thicker.
[col, mk, nm] = cfardet.report.detectorStyle(det);
w = 1.4;
if startsWith(det, 'cnn')
    w = 2.4;
end
plot(ax, x, y, ['-' mk], 'Color', col, 'LineWidth', w * fs, 'MarkerSize', 5 * fs, ...
     'MarkerFaceColor', col, 'DisplayName', nm);
end

function [cond, c] = weibullConditions(T)
% The Weibull conditions of the e07 summary, by shape.
cond = unique(T.condition(startsWith(T.condition, 'Weibull c=')));
c = cellfun(@(s) sscanf(s, 'Weibull c=%f'), cond);
[c, order] = sort(c);
cond = cond(order);
end

function measuredPanel(ax, C, M, mainNet, others, fs)
% Found against stray per frame on the test days; OS-CFAR and the network in colour.
S = cfardet.report.figureStyle();
hold(ax, 'on');
grey = [185 184 176] / 255;
main = {'os', mainNet};
dets = unique(C.detector, 'stable');
if others
    for d = 1:numel(dets)
        if ismember(dets{d}, main)
            continue
        end
        sel = strcmp(C.detector, dets{d}) & C.stray_per_frame > 0;
        h = plot(ax, C.stray_per_frame(sel), C.found(sel), '-', 'Color', grey, ...
                 'LineWidth', fs, 'HandleVisibility', 'off');
        if d == find(~ismember(dets, main), 1)
            h.HandleVisibility = 'on';
            h.DisplayName = 'Other CFAR, chip-style and network detectors';
        end
    end
end
for d = 1:2
    [col, mk, nm] = cfardet.report.detectorStyle(main{d});
    sel = strcmp(C.detector, main{d}) & C.stray_per_frame > 0;
    plot(ax, C.stray_per_frame(sel), C.found(sel), '-', 'Color', col, 'LineWidth', 2.2 * fs, ...
         'DisplayName', nm);
    for p = {'os_design', 'strict'}
        r = find(strcmp(M.point, p{1}) & strcmp(M.detector, main{d}), 1);
        if isempty(r)
            continue
        end
        f = M.found(r);
        errorbar(ax, M.stray_per_frame(r), f, f - M.found_ci95_low(r), ...
                 M.found_ci95_high(r) - f, mk, 'Color', col, 'MarkerFaceColor', col, ...
                 'MarkerEdgeColor', S.ink, 'MarkerSize', 6 * fs, 'HandleVisibility', 'off');
    end
end
xline(ax, 3, ':', 'Color', S.muted, 'LineWidth', fs, 'HandleVisibility', 'off');
ax.XScale = 'log';
xlabel(ax, 'Stray moving detections per frame (log scale; dotted: 3 per frame)');
ylabel(ax, 'Share of moving road-user labels found');
cfardet.report.styleAxes(ax);
end

% ------------------------------------------------------------------ example frame
function [F, rows] = exampleFrame(S, mainNet)
% The test-day frame with the most scored road users (earliest on ties), scored again.
rc = cfardet.settings('recordings');
sc = rc.scoring;
det = cfardet.settings('detectors');
radar = cfardet.data.radarParams();
best = [-1 0 0];
for i = 1:numel(S.R.test)
    r = S.R.test{i};
    if isempty(r.labFrame)
        continue
    end
    [frames, ~, k] = unique(r.labFrame);
    counts = accumarray(k, 1);
    [n, j] = max(counts);                  % max takes the first (earliest) on ties
    if n > best(1)
        best = [n i frames(j)];
    end
end
r = S.R.test{best(2)};
F.recording = r.name;
F.frame = best(3);
rec = cfardet.data.openRecording(r.name);
[files, ids] = cfardet.data.framePaths(rec.folder);
labels = cell(numel(ids), 1);
for j = 1:numel(ids)
    labels{j} = cfardet.data.loadLabels(fullfile(rec.folder, 'text_labels', ...
                                                 sprintf('%010d.csv', ids(j))));
end
speeds = cfardet.data.labelRadialSpeeds(labels, ids, radar.frame_rate_hz, ...
                                        sc.label_speed_half_window, sc.max_ground_speed_mps);
k = find(ids == F.frame, 1);
power = cfardet.data.rangeDopplerPower(cfardet.data.loadFrame(files{k}));
cfardet.data.closeRecording(rec);
T = cfardet.data.labelTable(labels{k}, speeds, F.frame, rc);

inRange = radar.rangeAxis >= sc.min_range_m & radar.rangeAxis <= sc.max_range_m;
cand = cfardet.detect.localMaxima2d(power) & inRange;
split = 1;
if strcmp(det.two_d.go_so_split, 'doppler')
    split = 2;
end
res = cfardet.detect.cfar2d(power, 'os', guard=det.two_d.guard, train=det.two_d.train, ...
                            pfa=det.design_pfa, looks=radar.looks, ...
                            edge={'truncate', 'wrap'}, splitAxis=split, ...
                            rankFraction=det.two_d.os_rank_fraction, cells=cand);
n = find(cellfun(@(m) strcmp(m.name, mainNet), S.nets), 1);
net = S.nets{n};
Z = cfardet.learn.scoreMaps(net.net, reshape(power, [1 size(power)]), net.config.model.input);
Z = reshape(Z, size(power));
stats = {power(cand) ./ res.threshold(cand), double(Z(cand)) - net.threshold};
strict = strcmp(S.thr.points, 'strict');
thr = [S.thr.values(strict, strcmp(S.names, 'os')), ...
       S.thr.values(strict, strcmp(S.names, mainNet))];

[ri, di] = find(cand);
F.detR = radar.rangeAxis(ri);
F.detV = radar.speedAxis(di).';
F.moving = abs(F.detV) >= sc.moving_detection_mps;
F.labels = T;
F.match = cfardet.eval.matchDetections(F.detR, F.detV, T.range, T.speed, T.gate, ...
                                       sc.speed_tolerance_mps, radar.vMax);
F.tol = sc.speed_tolerance_mps;
F.movingLimit = sc.moving_detection_mps;
F.maxRange = sc.max_range_m;
F.rangeAxis = radar.rangeAxis;
F.speedAxis = radar.speedAxis;
quiet = abs(radar.speedAxis) > 4;
F.db = 10 * log10(power / median(power(:, quiet), 'all'));
F.names = {'os', mainNet};
rows = {};
for i = 1:2
    d = stats{i} > thr(i);
    F.det{i} = d;
    found = any(d & F.match(:, T.scored), 1);
    stray = d & F.moving & ~any(F.match, 2);
    F.found(i) = sum(found);
    F.stray(i) = sum(stray);
    rows(end + 1, :) = {F.recording, F.frame, F.names{i}, thr(i), sum(T.scored), ...
                        sum(found), sum(d & F.moving), sum(stray)}; %#ok<AGROW>
end
rows = cell2table(rows, 'VariableNames', {'recording', 'frame', 'detector', 'threshold', ...
                                          'scored_labels', 'found', 'detections_moving', ...
                                          'stray'});
end

function drawFrame(ax, F, i, withDetections)
% The map in grey, label boxes, and detector i's detections when asked.
S = cfardet.report.figureStyle();
imagesc(ax, F.speedAxis, F.rangeAxis, F.db, S.mapDb);
colormap(ax, S.mapColormap);
ax.YDir = 'normal';
hold(ax, 'on');
patch(ax, [-1 1 1 -1] * F.movingLimit, [0 0 1 1] * F.maxRange, S.band, 'FaceAlpha', 0.6, ...
      'EdgeColor', 'none', 'HandleVisibility', 'off');
T = F.labels;
for j = 1:height(T)
    if isfinite(T.speed(j))
        x = T.speed(j) - F.tol;
        w = 2 * F.tol;
    else
        x = F.speedAxis(1);
        w = F.speedAxis(end) - F.speedAxis(1);
    end
    if T.scored(j)
        rectangle(ax, 'Position', [x, T.range(j) - T.gate(j), w, 2 * T.gate(j)], ...
                  'EdgeColor', S.scored, 'LineWidth', 1.2);
    else
        rectangle(ax, 'Position', [x, T.range(j) - T.gate(j), w, 2 * T.gate(j)], ...
                  'EdgeColor', S.otherLabel, 'LineWidth', 0.9, 'LineStyle', '--');
    end
end
[col, ~, nm] = cfardet.report.detectorStyle(F.names{i});
if withDetections
    d = F.det{i};
    onScored = d & any(F.match(:, T.scored), 2);
    onOther = d & any(F.match, 2) & ~onScored;
    stray = d & F.moving & ~any(F.match, 2);
    scatter(ax, F.detV(onScored), F.detR(onScored), 30, col, 'filled', ...
            'MarkerEdgeColor', S.ink, 'DisplayName', 'detection on a scored road user');
    scatter(ax, F.detV(onOther), F.detR(onOther), 20, [195 194 183] / 255, 'filled', ...
            'MarkerEdgeColor', S.muted, 'DisplayName', 'detection on a label not scored');
    scatter(ax, F.detV(stray), F.detR(stray), 40, S.stray, 'x', 'LineWidth', 1.4, ...
            'DisplayName', 'stray moving detection');
    title(ax, sprintf('%s: %d of %d found, %d stray', nm, F.found(i), sum(T.scored), ...
                      F.stray(i)));
    legend(ax, 'Location', 'northeast', 'Box', 'off', 'FontSize', 8);
end
ylim(ax, [0 F.maxRange]);
xlabel(ax, 'Radial speed (m/s)');
ylabel(ax, 'Range (m)');
cfardet.report.styleAxes(ax, false);
end

% ------------------------------------------------------------------ images
function img = render(fig, file)
% Save with cfardet.report.saveFigure (size checked) and read the picture back.
cfardet.report.saveFigure(fig, file);
img = imread(file);
if size(img, 3) == 1
    img = repmat(img, 1, 1, 3);
end
end

function img = wholeFigure(fig, file, sz)
% Save a figure untrimmed, with its own background colour, at about twice the size
% sz = [height width], and return it at sz. cfardet.report.saveFigure trims a figure to its
% content and makes the background white.
fig.PaperPositionMode = 'auto';
drawnow;
print(fig, file, '-dpng', '-r192');
img = imread(file);
if abs(size(img, 2) / size(img, 1) - sz(2) / sz(1)) > 0.02
    error('e11:shape', 'the figure came out %d x %d pixels, not in the shape of %d x %d', ...
          size(img, 2), size(img, 1), sz(2), sz(1));
end
img = resample(img, sz);
end

function frames = padToCommon(frames)
% Pad every frame with white to the largest height and width, centred.
h = max(cellfun(@(f) size(f, 1), frames));
w = max(cellfun(@(f) size(f, 2), frames));
for i = 1:numel(frames)
    f = frames{i};
    if size(f, 3) == 1
        f = repmat(f, 1, 1, 3);
    end
    canvas = 255 * ones(h, w, 3, 'uint8');
    r0 = floor((h - size(f, 1)) / 2);
    c0 = floor((w - size(f, 2)) / 2);
    canvas(r0 + (1:size(f, 1)), c0 + (1:size(f, 2)), :) = f;
    frames{i} = canvas;
end
end

function out = fitToSize(img, sz)
% Pad with white to the aspect ratio of sz, then resample to exactly sz (bilinear).
[h, w, ~] = size(img);
target = sz(2) / sz(1);
if w / h < target
    w2 = round(h * target);
    img = padToCommon({img, 255 * ones(h, w2, 3, 'uint8')});
    img = img{1};
elseif w / h > target
    h2 = round(w / target);
    img = padToCommon({img, 255 * ones(h2, w, 3, 'uint8')});
    img = img{1};
end
out = resample(img, sz);
end

function out = resample(img, sz)
% Bilinear resampling of an RGB picture to sz = [height width] (base MATLAB).
[h, w, ~] = size(img);
[xq, yq] = meshgrid(linspace(1, w, sz(2)), linspace(1, h, sz(1)));
out = zeros(sz(1), sz(2), 3, 'uint8');
for c = 1:3
    out(:, :, c) = uint8(interp2(double(img(:, :, c)), xq, yq, 'linear'));
end
end

function n = fileBytes(file)
d = dir(file);
n = 0;
if ~isempty(d)
    n = d(1).bytes;
end
end
