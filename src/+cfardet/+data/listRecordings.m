function [names, days] = listRecordings(root)
%LISTRECORDINGS Recording folders under the data root, sorted, with their recording day.
%   [names, days] = cfardet.data.listRecordings(root). A recording folder is named
%   yyyy_mm_dd_<scene> and holds radar_raw_frame/ (one .mat file per frame, variable
%   adcData) and text_labels/ (one CSV per frame). days are 'yyyy-mm-dd'.
if nargin < 1
    root = cfardet.dataRoot();
end
d = dir(root);
d = d([d.isdir]);
names = {};
for i = 1:numel(d)
    if ~isempty(regexp(d(i).name, '^\d{4}_\d{2}_\d{2}_\w+$', 'once')) && ...
            isfolder(fullfile(root, d(i).name, 'radar_raw_frame'))
        names{end + 1} = d(i).name; %#ok<AGROW>
    end
end
names = sort(names);
days = cellfun(@(s) strrep(s(1:10), '_', '-'), names, 'UniformOutput', false);
end
