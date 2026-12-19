function root = dataRoot(base)
%DATAROOT Folder that holds the recording folders (see data/README.md).
%   root = cfardet.dataRoot() searches the data folder of cfardet.paths (config/paths.json,
%   or CFAR_DATA_ROOT); cfardet.dataRoot(base) searches base. The archive unpacks into a
%   subfolder (Automotive/), so when the folder holds no recording folder itself, the first
%   folder up to two levels below it that does is returned; else the folder itself.
if nargin < 1
    p = cfardet.paths();
    base = p.data;
end
root = char(base);
if ~isfolder(root) || ~isempty(cfardet.data.listRecordings(root))
    return
end
d = dir(fullfile(root, '*'));
d = d([d.isdir] & ~startsWith({d.name}, '.'));
for i = 1:numel(d)
    sub = fullfile(root, d(i).name);
    if ~isempty(cfardet.data.listRecordings(sub))
        root = sub;
        return
    end
    e = dir(fullfile(sub, '*'));
    e = e([e.isdir] & ~startsWith({e.name}, '.'));
    for j = 1:numel(e)
        sub2 = fullfile(sub, e(j).name);
        if ~isempty(cfardet.data.listRecordings(sub2))
            root = sub2;
            return
        end
    end
end
end
