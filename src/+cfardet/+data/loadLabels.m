function L = loadLabels(file)
%LOADLABELS Labels of one frame as a table: uid, cls, px, py, wid, len (metres).
%   A missing file means no labelled object in that frame. Lines with fewer than six
%   numbers are skipped; uid and class are rounded to integers.
vars = {'uid', 'cls', 'px', 'py', 'wid', 'len'};
L = array2table(zeros(0, 6), 'VariableNames', vars);
if ~isfile(file)
    return
end
lines = splitlines(strtrim(fileread(file)));
M = zeros(numel(lines), 6);
keep = false(numel(lines), 1);
for i = 1:numel(lines)
    v = str2double(strsplit(lines{i}, ','));
    if numel(v) >= 6 && all(isfinite(v(1:6)))
        M(i, :) = v(1:6);
        keep(i) = true;
    end
end
M = M(keep, :);
M(:, 1:2) = round(M(:, 1:2));
L = array2table(M, 'VariableNames', vars);
end
