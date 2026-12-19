function p = paths()
%PATHS Folders a run reads from and writes to, from config/paths.json.
%   p = cfardet.paths() returns
%     data         folder the recordings are downloaded and unpacked into (CFAR_DATA_ROOT,
%                  if set, wins)
%     checkpoints  folder that keeps a copy of every finished result and partial state, so a
%                  run continues after the session that started it has ended
%                  (CFAR_CHECKPOINT_COPIES, if set, wins); '' for none
%     results      folder the zip of a run's results is copied to; '' for none
%     recordings   the download settings (source, url, file, bytes, recordings)
%   In config/paths.json, {tempdir} stands for tempdir and {matlabdrive} for the root of
%   MATLAB Drive. A path that needs MATLAB Drive is '' where MATLAB Drive is not available,
%   so a run on a computer without it keeps everything in the repository folder only.
c = jsondecode(fileread(fullfile(cfardet.repoRoot(), 'config', 'paths.json')));
p.data = fill(c.data_root);
p.checkpoints = fill(c.checkpoint_copies);
p.results = fill(c.results_copy);
p.recordings = c.recordings;
if ~isempty(getenv('CFAR_DATA_ROOT'))
    p.data = getenv('CFAR_DATA_ROOT');
end
if ~isempty(getenv('CFAR_CHECKPOINT_COPIES'))
    p.checkpoints = getenv('CFAR_CHECKPOINT_COPIES');
end
end

function out = fill(txt)
out = strrep(char(txt), '{tempdir}', stripSep(tempdir));
if contains(out, '{matlabdrive}')
    drive = driveRoot();
    if isempty(drive)
        out = '';
        return
    end
    out = strrep(out, '{matlabdrive}', stripSep(drive));
end
out = strrep(out, '/', filesep);
end

function d = driveRoot()
% Root of MATLAB Drive: what matlabdrive returns in MATLAB Online (and on a computer with
% MATLAB Drive Connector), else the usual MATLAB Online folder if it exists, else ''.
d = '';
try
    d = char(matlabdrive());
catch
    if isfolder('/MATLAB Drive')
        d = '/MATLAB Drive';
    end
end
if ~isempty(d) && ~isfolder(d)
    d = '';
end
end

function s = stripSep(s)
s = char(s);
while numel(s) > 1 && any(s(end) == '/\')
    s = s(1:end - 1);
end
end
