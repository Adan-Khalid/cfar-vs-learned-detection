function rec = openRecording(name, s)
%OPENRECORDING Put one recording's radar frames and labels on disk, ready to read.
%   rec = cfardet.data.openRecording(name) for a recording of cfardet.data.listRecordings.
%   rec.folder holds radar_raw_frame/ and text_labels/ (read them with
%   cfardet.data.framePaths and cfardet.data.loadLabels). From the archive, only those two
%   folders of this recording are unpacked (the camera images are left in the archive),
%   into the scratch folder of cfardet.data.source, and any other recording unpacked
%   there before is deleted first, so the disk holds the archive and one recording (about
%   1 GB). rec.temporary is then true and cfardet.data.closeRecording(rec) deletes it. A
%   recording already unpacked and complete is used as it is. With unpacked folders
%   (cfardet.data.source kind 'folders') the folder is used directly and never deleted.
%   rec = cfardet.data.openRecording(name, s) uses the source s.
if nargin < 2
    s = cfardet.data.source();
end
name = char(name);
rec = struct('name', name, 'folder', '', 'temporary', false, 'seconds', 0);
switch s.kind
    case 'folders'
        rec.folder = fullfile(s.root, name);
        if ~isfolder(fullfile(rec.folder, 'radar_raw_frame'))
            error('cfardet:data', 'no recording %s under %s', name, s.root);
        end
        return
    case 'none'
        error('cfardet:data', ['no recordings: run_all(''full'', download=true), or see ' ...
                               'data/README.md']);
end
c = s.contents;
k = find(strcmp(c.names, name), 1);
if isempty(k)
    error('cfardet:data', 'no recording %s in %s', name, s.archive);
end
top = fullfile(s.scratch, c.top);
rec.folder = fullfile(top, name);
rec.temporary = true;
marker = fullfile(s.scratch, [name '.complete']);
dropOthers(s.scratch, top, name);
if isfile(marker) && countFrames(rec.folder) == c.frames(k)
    return
end
t0 = tic;
if isfolder(rec.folder)
    rmdir(rec.folder, 's');
end
if ~isfolder(s.scratch)
    mkdir(s.scratch);
end
inZip = [c.top '/' name];
[status, out] = cfardet.data.shell(sprintf(['unzip -q -o "%s" "%s/radar_raw_frame/*" ' ...
                                            '"%s/text_labels/*" -d "%s"'], s.archive, ...
                                           inZip, inZip, s.scratch));
% unzip status 11: a pattern matched nothing (a recording without label files)
if status ~= 0 && status ~= 11
    error('cfardet:data', 'unzip stopped with status %d: %s', status, strtrim(out));
end
got = countFrames(rec.folder);
if got ~= c.frames(k)
    error('cfardet:data', '%s: unpacked %d radar frames, the archive lists %d', name, got, ...
          c.frames(k));
end
fclose(fopen(marker, 'w'));
rec.seconds = toc(t0);
end

function n = countFrames(folder)
n = numel(dir(fullfile(folder, 'radar_raw_frame', '*.mat')));
end

function dropOthers(scratch, top, keep)
% Delete every recording unpacked before, except keep, with its marker.
d = dir(top);
d = d([d.isdir] & ~ismember({d.name}, {'.', '..', keep}));
for i = 1:numel(d)
    rmdir(fullfile(top, d(i).name), 's');
end
m = dir(fullfile(scratch, '*.complete'));
m = m(~strcmp({m.name}, [keep '.complete']));
for i = 1:numel(m)
    delete(fullfile(scratch, m(i).name));
end
end
