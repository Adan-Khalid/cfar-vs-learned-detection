function n = keepCopy(varargin)
%KEEPCOPY Copy results or partial state to the checkpoint copies folder.
%   n = cfardet.report.keepCopy(path1, path2, ...) copies each file, or every file of each
%   folder, from the repository to the same relative place under the checkpoint copies
%   folder of cfardet.paths (MATLAB Drive in MATLAB Online), so that a run continued in a
%   new session finds it (run_all restores the copies when it starts). A file is written
%   under a temporary name and then renamed, so a copy cut short is never taken for a
%   whole one. Does nothing when there is no checkpoint copies folder. A copy that fails
%   gives a warning, not an error: the run itself never depends on the copies. n is the
%   number of files copied.
n = 0;
p = cfardet.paths();
if isempty(p.checkpoints)
    return
end
root = cfardet.repoRoot();
for i = 1:numel(varargin)
    src = char(varargin{i});
    if isfolder(src)
        d = dir(fullfile(src, '**', '*'));
        d = d(~[d.isdir]);
        files = cell(1, numel(d));
        for j = 1:numel(d)
            files{j} = fullfile(d(j).folder, d(j).name);
        end
    elseif isfile(src)
        files = {src};
    else
        continue
    end
    for j = 1:numel(files)
        rel = relativePath(files{j}, root);
        if isempty(rel)
            continue
        end
        dst = fullfile(p.checkpoints, rel);
        try
            folder = fileparts(dst);
            if ~isfolder(folder)
                mkdir(folder);
            end
            copyfile(files{j}, [dst '.part'], 'f');
            movefile([dst '.part'], dst, 'f');
            n = n + 1;
        catch err
            warning('cfardet:keepCopy', 'could not copy %s: %s', rel, err.message);
        end
    end
end
end

function rel = relativePath(file, root)
% Path of file relative to root, '' if it is not inside root.
file = strrep(file, '\', '/');
root = strrep(root, '\', '/');
if ~endsWith(root, '/')
    root = [root '/'];
end
rel = '';
if startsWith(file, root)
    rel = file(numel(root) + 1:end);
end
end
