function root = dataRoot()
%DATAROOT Folder that holds the recordings (see data/README.md).
%   The environment variable CFAR_DATA_ROOT wins. Otherwise config/paths.local.json (kept
%   out of git) with a field data_root. Otherwise data/raw inside the repository.
root = getenv('CFAR_DATA_ROOT');
if ~isempty(root)
    return
end
local = fullfile(cfardet.repoRoot(), 'config', 'paths.local.json');
if isfile(local)
    p = jsondecode(fileread(local));
    root = p.data_root;
else
    root = fullfile(cfardet.repoRoot(), 'data', 'raw');
end
end
