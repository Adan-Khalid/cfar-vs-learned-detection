function s = settings(name)
%SETTINGS Settings from config/<name>.json, with every list turned into a row.
%   s = cfardet.settings('detectors') reads config/detectors.json with jsondecode.
%   jsondecode returns JSON lists as columns; here numeric lists, lists of text and lists of
%   objects become rows, so that "for x = s.list" steps through the list.
file = fullfile(cfardet.repoRoot(), 'config', [char(name) '.json']);
if ~isfile(file)
    error('cfardet:settings', 'No settings file config/%s.json', char(name));
end
s = asRows(jsondecode(fileread(file)));
end

function v = asRows(v)
if isstruct(v)
    v = reshape(v, 1, []);
    f = fieldnames(v);
    for i = 1:numel(v)
        for j = 1:numel(f)
            v(i).(f{j}) = asRows(v(i).(f{j}));
        end
    end
elseif iscell(v)
    v = reshape(cellfun(@asRows, v, 'UniformOutput', false), 1, []);
elseif (isnumeric(v) || islogical(v)) && iscolumn(v) && ~isscalar(v)
    v = v.';
end
end
