function writeGif(frames, file, delays)
%WRITEGIF Write RGB frames as a looping GIF with base MATLAB (rgb2ind and imwrite).
%   cfardet.report.writeGif(frames, file, delays)
%   frames  cell array of H x W x 3 uint8 images, all the same size
%   delays  seconds each frame is shown: a scalar for all frames, or one per frame
%   Each frame gets its own 256-colour map. The file must stay under 8 MB for the README.
if isscalar(delays)
    delays = repmat(delays, 1, numel(frames));
end
sz = size(frames{1});
for i = 1:numel(frames)
    if ~isequal(size(frames{i}), sz)
        error('cfardet:gif', 'frame %d is %s, frame 1 is %s', i, mat2str(size(frames{i})), ...
              mat2str(sz));
    end
    [ind, map] = rgb2ind(frames{i}, 256, 'nodither');
    if i == 1
        imwrite(ind, map, file, 'gif', 'LoopCount', Inf, 'DelayTime', delays(i));
    else
        imwrite(ind, map, file, 'gif', 'WriteMode', 'append', 'DelayTime', delays(i));
    end
end
info = dir(file);
fprintf('Saved %s (%d frames, %.1f MB)\n', file, numel(frames), info.bytes / 2^20);
end
