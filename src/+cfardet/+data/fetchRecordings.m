function [root, info] = fetchRecordings(dest, opts)
%FETCHRECORDINGS Download and unpack the recordings once; later calls find them in place.
%
%   root = cfardet.data.fetchRecordings() makes sure the recordings are in the data folder
%   of cfardet.paths and returns the folder that holds the recording folders.
%   root = cfardet.data.fetchRecordings(dest) uses the folder dest instead ('' for the default).
%   Each part is skipped when its result is already there:
%     1. complete    dest/<file>.unpacked exists, or the recording folders hold every radar
%                    frame (opts.radar_frames): nothing to do
%     2. download    <file> from opts.url into dest with curl, which resumes a partial file
%                    (up to opts.tries attempts); without curl, websave (no resume)
%     3. size        the file must have exactly opts.bytes bytes; a larger file is deleted
%     4. unpack      the system unzip where there is one, else MATLAB unzip; then the number
%                    of recording folders and radar frames is checked and dest/<file>.unpacked
%                    records it
%   [root, info] also returns what was done (info.action is 'present', 'unpacked' or
%   'downloaded and unpacked'), the counts and the seconds each part took.
%   The options default to the recordings section of config/paths.json: url, file, bytes,
%   recordings (recording folders expected) and radar_frames (radar frame files expected).
%   The archive is kept after unpacking; delete it by hand to free about 16 GB.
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
zipFile = fullfile(dest, char(opts.file));
marker = [zipFile '.unpacked'];
info = struct('action', 'present', 'download_seconds', 0, 'unpack_seconds', 0, ...
              'recordings', 0, 'radar_frames', 0);

% 1. complete already?
[root, info.recordings, info.radar_frames] = countRecordings(dest);
complete = info.recordings >= opts.recordings && ...
    (isfile(marker) || info.radar_frames >= opts.radar_frames);
if complete
    fprintf('Recordings in place: %d folders, %d radar frames, in %s\n', info.recordings, ...
            info.radar_frames, root);
    writeMarker(marker, info);
    return
end

% 2. and 3. download and size
if fileBytes(zipFile) ~= opts.bytes
    checkSpace(dest, opts.bytes - fileBytes(zipFile) + 1.7 * opts.bytes);
    t0 = tic;
    download(char(opts.url), zipFile, opts.bytes, opts.tries);
    info.download_seconds = toc(t0);
    info.action = 'downloaded and unpacked';
    fprintf('Downloaded %s: %.2f GB in %.0f s\n', opts.file, opts.bytes / 1e9, ...
            info.download_seconds);
else
    info.action = 'unpacked';
end

% 4. unpack and check
t0 = tic;
fprintf('Unpacking %s into %s\n', opts.file, dest);
if hasTool('unzip -v')
    status = system(sprintf('%sunzip -q -o "%s" -d "%s"', envPrefix(), zipFile, dest));
    if status ~= 0
        error('cfardet:fetch', 'unzip stopped with status %d', status);
    end
else
    unzip(zipFile, dest);
end
info.unpack_seconds = toc(t0);
[root, info.recordings, info.radar_frames] = countRecordings(dest);
fprintf('Unpacked in %.0f s: %d recording folders, %d radar frames\n', info.unpack_seconds, ...
        info.recordings, info.radar_frames);
if info.recordings < opts.recordings
    error('cfardet:fetch', 'expected %d recording folders, found %d in %s', ...
          opts.recordings, info.recordings, dest);
end
if info.radar_frames ~= opts.radar_frames
    warning('cfardet:fetch', 'expected %d radar frames, found %d', opts.radar_frames, ...
            info.radar_frames);
end
writeMarker(marker, info);
end

function download(url, file, bytes, tries)
if hasTool('curl --version')
    for k = 1:tries
        cmd = sprintf('%scurl -L -sS -f --retry 3 --retry-delay 10 -C - -o "%s" "%s"', ...
                      envPrefix(), file, url);
        status = system(cmd);
        got = fileBytes(file);
        fprintf('  try %d: curl status %d, %.3f of %.3f GB\n', k, status, got / 1e9, ...
                bytes / 1e9);
        if got >= bytes
            break
        end
    end
else
    websave(file, url, weboptions('Timeout', 600));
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

function [root, nRec, nFrames] = countRecordings(dest)
root = cfardet.dataRoot(dest);
names = cfardet.data.listRecordings(root);
nRec = numel(names);
nFrames = 0;
for i = 1:nRec
    nFrames = nFrames + numel(dir(fullfile(root, names{i}, 'radar_raw_frame', '*.mat')));
end
end

function ok = hasTool(cmd)
[status, ~] = system([envPrefix() cmd]);
ok = status == 0;
end

function p = envPrefix()
% MATLAB's own libraries break the system curl and unzip on Linux, so they run without
% MATLAB's library path.
if isunix
    p = 'env -u LD_LIBRARY_PATH ';
else
    p = '';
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
% Stops early when the disk cannot hold the archive and its contents (checked where Java
% is available; skipped otherwise).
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

function writeMarker(marker, info)
fid = fopen(marker, 'w');
if fid < 0
    return
end
fprintf(fid, 'recordings,%d\nradar_frames,%d\n', info.recordings, info.radar_frames);
fclose(fid);
end
