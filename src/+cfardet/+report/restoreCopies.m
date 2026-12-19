function n = restoreCopies()
%RESTORECOPIES Bring back the checkpoint copies that are missing from the repository folder.
%   n = cfardet.report.restoreCopies() copies every file of the checkpoint copies folder of
%   cfardet.paths (written by cfardet.report.keepCopy) to the same place in the repository
%   when no file is there yet; a file already there is newer and is kept. Empty files and
%   unfinished copies (.part) are skipped. n is the number of files restored. Does nothing
%   when there is no checkpoint copies folder.
n = 0;
p = cfardet.paths();
if isempty(p.checkpoints) || ~isfolder(p.checkpoints)
    return
end
root = cfardet.repoRoot();
d = dir(fullfile(p.checkpoints, '**', '*'));
d = d(~[d.isdir] & [d.bytes] > 0 & ~endsWith({d.name}, '.part'));
base = strrep(p.checkpoints, '\', '/');
if ~endsWith(base, '/')
    base = [base '/'];
end
for i = 1:numel(d)
    src = fullfile(d(i).folder, d(i).name);
    rel = strrep(src, '\', '/');
    if ~startsWith(rel, base)
        warning('cfardet:restoreCopies', 'skipped %s (outside %s)', rel, base);
        continue
    end
    rel = rel(numel(base) + 1:end);
    dst = fullfile(root, rel);
    if isfile(dst)
        continue
    end
    folder = fileparts(dst);
    if ~isfolder(folder)
        mkdir(folder);
    end
    try
        copyfile(src, dst, 'f');
        n = n + 1;
    catch err
        warning('cfardet:restore', 'could not restore %s: %s', rel, err.message);
    end
end
end
