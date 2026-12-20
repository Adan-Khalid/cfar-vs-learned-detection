function [s, info] = fetchRecordings(dest, opts)
%FETCHRECORDINGS Download the recordings archive once and list what it holds.
%
%   s = cfardet.data.fetchRecordings() makes sure the recordings archive is in the data
%   folder of cfardet.paths and returns where the recordings are (cfardet.data.source).
%   s = cfardet.data.fetchRecordings(dest) uses the folder dest instead ('' for the default).
%   Each part is skipped when its result is already there:
%     1. present   dest/<file> has its listed size and dest/<file>.contents.json lists it,
%                  or dest already holds every recording unpacked: nothing to do
%     2. download  <file> from opts.url with curl, which resumes a partial file (up to
%                  opts.tries attempts); without curl, websave (no resume)
%     3. check     the file must start like a zip archive and have exactly opts.bytes
%                  bytes. A file that is a web page (a download link out of quota serves
%                  one) is deleted at once, before and after each try, so a later resume
%                  never appends the archive to it; the error says so. A larger file is
%                  deleted too
%     4. list      the archive's table of contents (unzip -Z1): radar frames and label files
%                  per recording, checked against opts.recordings and opts.radar_frames and
%                  written to dest/<file>.contents.json
%   The archive is never unpacked as a whole. cfardet.data.openRecording unpacks one
%   recording's radar frames and labels when a step reads it, and closeRecording deletes
%   them, so the disk holds the archive and one recording (about 17 GB in all).
%   [s, info] also returns what was done (info.action is 'present', 'listed' or
%   'downloaded'), the counts and the seconds each part took.
%   The options default to the recordings section of config/paths.json: url, file, bytes,
%   recordings (recordings expected) and radar_frames (radar frame files expected).
%   Needs the unzip program (it is on MATLAB Online and on Linux runners).
arguments
    dest = ''
    opts.url = ''
    opts.file = ''
    opts.bytes (1, 1) double = NaN
    opts.recordings (1, 1) double = NaN
    opts.radar_frames (1, 1) double = NaN
    opts.tries (1, 1) double {mustBePositive, mustBeInteger} = 5
end
p = cfardet.paths();
cfg = p.recordings;
for f = {'url', 'file', 'bytes', 'recordings', 'radar_frames'}
    v = opts.(f{1});
    if (ischar(v) || isstring(v)) && strlength(v) == 0 || isnumeric(v) && any(isnan(v))
        opts.(f{1}) = cfg.(f{1});
    end
end
dest = char(dest);
if isempty(dest)
    dest = p.data;
end
if ~isfolder(dest)
    mkdir(dest);
end
file = char(opts.file);
zipFile = fullfile(dest, file);
info = struct('action', 'present', 'download_seconds', 0, 'list_seconds', 0, ...
              'recordings', 0, 'radar_frames', 0);

% 1. present already?
s = cfardet.data.source(dest, file);
if strcmp(s.kind, 'archive') && s.contents.bytes == opts.bytes
    info.recordings = numel(s.contents.names);
    info.radar_frames = sum(s.contents.frames);
    fprintf('Recordings archive in place: %d recordings, %d radar frames, %s\n', ...
            info.recordings, info.radar_frames, zipFile);
    return
end
if strcmp(s.kind, 'folders')
    names = cfardet.data.listRecordings(s.root);
    frames = 0;
    for i = 1:numel(names)
        frames = frames + numel(dir(fullfile(s.root, names{i}, 'radar_raw_frame', '*.mat')));
    end
    if numel(names) >= opts.recordings
        info.recordings = numel(names);
        info.radar_frames = frames;
        fprintf('Recordings unpacked in place: %d folders, %d radar frames, in %s\n', ...
                info.recordings, info.radar_frames, s.root);
        return
    end
end
[status, ~] = cfardet.data.shell('unzip -v');
if status ~= 0
    error('cfardet:fetch', 'needs the unzip program to read the archive');
end

% 2. and 3. download and check
info.action = 'listed';
bad = notArchive(zipFile);
if ~isempty(bad)
    fprintf('Deleting %s: %s\n', zipFile, bad);
    delete(zipFile);
end
if fileBytes(zipFile) ~= opts.bytes
    checkSpace(dest, opts.bytes - fileBytes(zipFile) + 2e9);
    t0 = tic;
    download(char(opts.url), zipFile, opts.bytes, opts.tries);
    info.download_seconds = toc(t0);
    info.action = 'downloaded';
    fprintf('Downloaded %s: %.2f GB in %.0f s\n', file, opts.bytes / 1e9, ...
            info.download_seconds);
end

% 4. list and check
t0 = tic;
c = listArchive(zipFile);
c.bytes = opts.bytes;
info.list_seconds = toc(t0);
info.recordings = numel(c.names);
info.radar_frames = sum(c.frames);
fprintf('Archive lists %d recordings, %d radar frames, %d label files\n', info.recordings, ...
        info.radar_frames, sum(c.labels));
if info.recordings < opts.recordings
    error('cfardet:fetch', 'expected %d recordings, the archive lists %d', ...
          opts.recordings, info.recordings);
end
if info.radar_frames ~= opts.radar_frames
    warning('cfardet:fetch', 'expected %d radar frames, the archive lists %d', ...
            opts.radar_frames, info.radar_frames);
end
fid = fopen([zipFile '.contents.json'], 'w');
fprintf(fid, '%s', jsonencode(c));
fclose(fid);
s = cfardet.data.source(dest, file);
end

function c = listArchive(zipFile)
% Radar frame and label files per recording, from the archive's table of contents.
[status, out] = cfardet.data.shell(sprintf('unzip -Z1 "%s"', zipFile));
if status ~= 0
    error('cfardet:fetch', 'could not list %s (status %d)', zipFile, status);
end
lines = splitlines(out);
tok = regexp(lines, ['^([^/]+)/(\d{4}_\d{2}_\d{2}_\w+)/(radar_raw_frame|text_labels)/' ...
                     '[^/]+\.(mat|csv)$'], 'tokens', 'once');
tok = tok(~cellfun(@isempty, tok));
if isempty(tok)
    error('cfardet:fetch', 'no recordings in %s', zipFile);
end
tok = vertcat(tok{:});
tops = unique(tok(:, 1));
if numel(tops) > 1
    error('cfardet:fetch', 'more than one top folder in %s', zipFile);
end
names = unique(tok(:, 2)).';
isFrame = strcmp(tok(:, 3), 'radar_raw_frame') & strcmp(tok(:, 4), 'mat');
isLabel = strcmp(tok(:, 3), 'text_labels') & strcmp(tok(:, 4), 'csv');
[~, idx] = ismember(tok(:, 2), names);
frames = accumarray(idx(isFrame), 1, [numel(names) 1]).';
labels = accumarray(idx(isLabel), 1, [numel(names) 1]).';
keep = frames > 0;
c = struct('top', tops{1}, 'names', {names(keep)}, 'frames', frames(keep), ...
           'labels', labels(keep));
end

function download(url, file, bytes, tries)
[status, ~] = cfardet.data.shell('curl --version');
if status == 0
    for k = 1:tries
        [status, out] = cfardet.data.shell(sprintf('curl -sSL -f --retry 5 -C - -o "%s" "%s"', ...
                                                   file, url));
        got = fileBytes(file);
        fprintf('  try %d: curl status %d, %.3f of %.3f GB %s\n', k, status, got / 1e9, ...
                bytes / 1e9, strtrim(out));
        stopIfNotArchive(file);
        if got >= bytes
            break
        end
    end
else
    websave(file, url, weboptions('Timeout', 600));
    stopIfNotArchive(file);
end
got = fileBytes(file);
if got > bytes
    delete(file);
end
if got ~= bytes
    error('cfardet:fetch', ['%s has %d bytes, expected %d (the link may have served a web ' ...
                            'page instead of the file)'], file, got, bytes);
end
end

function stopIfNotArchive(file)
% Deletes a downloaded file that is not a zip archive and stops with the reason.
bad = notArchive(file);
if ~isempty(bad)
    delete(file);
    error('cfardet:fetch', 'Download stopped and %s deleted: %s.', file, bad);
end
end

function reason = notArchive(file)
% '' when file is missing, empty or starts like a zip archive; otherwise what it is.
reason = '';
fid = fopen(file, 'r');
if fid < 0
    return
end
head = fread(fid, 65536, '*uint8').';
fclose(fid);
sig = uint8([80 75 3 4]);                % 'PK', 3, 4: a zip file's first local header
n = min(4, numel(head));
if n == 0 || isequal(head(1:n), sig(1:n))
    return
end
txt = lower(char(head));
if contains(txt, 'quota exceeded') || contains(txt, 'too many users')
    reason = ['the link served a "quota exceeded" web page instead of the archive: the ' ...
              'file''s download quota is used up for now. Try again later (it usually ' ...
              'resets within a day)'];
elseif contains(txt, '<html') || contains(txt, '<!doctype')
    reason = 'the link served a web page instead of the archive';
    t = regexp(char(head), '<title>([^<]{1,120})', 'tokens', 'once');
    if ~isempty(t)
        reason = sprintf('%s (page title: %s)', reason, strtrim(t{1}));
    end
else
    reason = 'the file does not start like a zip archive';
end
end

function n = fileBytes(file)
d = dir(file);
if isempty(d)
    n = 0;
else
    n = d(1).bytes;
end
end

function checkSpace(dest, needed)
% Stops early when the disk cannot hold the archive and one unpacked recording (checked
% where Java is available; skipped otherwise).
if ~usejava('jvm')
    return
end
folder = javaObject('java.io.File', dest);
free = double(folder.getUsableSpace());
if free < needed
    error('cfardet:fetch', 'need %.1f GB free in %s, have %.1f GB', needed / 1e9, dest, ...
          free / 1e9);
end
end
