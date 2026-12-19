function s = source(dest, file)
%SOURCE Where the recordings are: the archive with its list of contents, or folders.
%   s = cfardet.data.source() looks in the data folder of cfardet.paths (config/paths.json,
%   or CFAR_DATA_ROOT); cfardet.data.source(dest, file) looks for the archive file in dest.
%   s.kind is
%     'archive'  dest/<file> and its list dest/<file>.contents.json (written by
%                cfardet.data.fetchRecordings) are there and the archive has the listed
%                size; recordings are unpacked one at a time by cfardet.data.openRecording
%                into s.scratch (dest/.unpacked)
%     'folders'  recording folders are already unpacked under dest (cfardet.dataRoot), for
%                example a local copy named by CFAR_DATA_ROOT; s.root holds them
%     'none'     neither
%   s.contents (archive) has top (the archive's top folder), names, frames and labels (one
%   count per recording) and bytes.
p = cfardet.paths();
if nargin < 1 || isempty(dest)
    dest = p.data;
end
if nargin < 2 || isempty(file)
    file = p.recordings.file;
end
dest = char(dest);
s = struct('kind', 'none', 'archive', fullfile(dest, char(file)), ...
           'scratch', fullfile(dest, '.unpacked'), 'root', '', 'contents', []);
list = [s.archive '.contents.json'];
if isfile(list)
    c = jsondecode(fileread(list));
    d = dir(s.archive);
    if ~isempty(d) && d(1).bytes == c.bytes
        c.names = reshape(cellstr(c.names), 1, []);
        c.frames = reshape(c.frames, 1, []);
        c.labels = reshape(c.labels, 1, []);
        s.kind = 'archive';
        s.contents = c;
        return
    end
end
if isfolder(dest)
    root = cfardet.dataRoot(dest);
    if ~isempty(cfardet.data.listRecordings(root))
        s.kind = 'folders';
        s.root = root;
    end
end
end
