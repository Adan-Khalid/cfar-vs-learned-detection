function closeRecording(rec)
%CLOSERECORDING Delete a recording that cfardet.data.openRecording unpacked.
%   cfardet.data.closeRecording(rec) removes rec.folder and its marker when rec.temporary
%   is true; a recording read from unpacked folders is left alone.
if ~rec.temporary
    return
end
if isfolder(rec.folder)
    rmdir(rec.folder, 's');
end
scratch = fileparts(fileparts(rec.folder));
marker = fullfile(scratch, [rec.name '.complete']);
if isfile(marker)
    delete(marker);
end
end
