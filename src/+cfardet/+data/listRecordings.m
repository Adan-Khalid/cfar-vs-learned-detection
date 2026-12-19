function [names, days] = listRecordings(where)
%LISTRECORDINGS Recordings, sorted, with their recording day.
%   [names, days] = cfardet.data.listRecordings() lists the recordings of
%   cfardet.data.source: from the archive's list of contents, or from unpacked folders.
%   cfardet.data.listRecordings(s) lists those of the source s, and
%   cfardet.data.listRecordings(root) the recording folders in the folder root.
%   A recording is named yyyy_mm_dd_<scene> and holds radar_raw_frame/ (one .mat file per
%   frame, variable adcData) and text_labels/ (one CSV per frame). days are 'yyyy-mm-dd'.
if nargin < 1
    where = cfardet.data.source();
end
if isstruct(where)
    switch where.kind
        case 'archive'
            names = where.contents.names;
        case 'folders'
            names = folderNames(where.root);
        otherwise
            names = {};
    end
else
    names = folderNames(char(where));
end
names = sort(reshape(names, 1, []));
days = cellfun(@(s) strrep(s(1:10), '_', '-'), names, 'UniformOutput', false);
end

function names = folderNames(root)
d = dir(root);
d = d([d.isdir]);
names = {};
for i = 1:numel(d)
    if ~isempty(regexp(d(i).name, '^\d{4}_\d{2}_\d{2}_\w+$', 'once')) && ...
            isfolder(fullfile(root, d(i).name, 'radar_raw_frame'))
        names{end + 1} = d(i).name; %#ok<AGROW>
    end
end
end
