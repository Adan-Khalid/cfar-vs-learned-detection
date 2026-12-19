function [files, ids] = framePaths(recDir)
%FRAMEPATHS Frame files of one recording, in frame order, with their frame numbers.
%   [files, ids] = cfardet.data.framePaths(recDir): files is a cell row of full paths to
%   radar_raw_frame/<number>.mat and ids the frame numbers (sorted by number, not by name).
d = dir(fullfile(recDir, 'radar_raw_frame', '*.mat'));
[~, stems] = cellfun(@fileparts, {d.name}, 'UniformOutput', false);
ids = str2double(stems);
keep = ~isnan(ids);
d = d(keep);
ids = ids(keep);
[ids, order] = sort(ids);
d = d(order);
files = fullfile({d.folder}, {d.name});
end
