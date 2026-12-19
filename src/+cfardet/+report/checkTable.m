function result = checkTable(rows, file)
%CHECKTABLE Write the pass checks of a step to CSV and sum them up in one result.
%   result = cfardet.report.checkTable(rows, file)
%   rows    cell array, one row per check: {check, passed, value, unit, rule}
%   file    CSV to write (columns check, status, value, unit, rule)
%   result  struct with status ('PASS' when every check passed, else 'FAIL'), value and unit
%           of the first check, and reason (the failed checks, or how many passed).
%   Each check is also printed as one line that starts with PASS or FAIL.
n = size(rows, 1);
status = cell(n, 1);
for i = 1:n
    if rows{i, 2}
        status{i} = 'PASS';
    else
        status{i} = 'FAIL';
    end
    fprintf('%s  %-40s %12.6g %s  (%s)\n', status{i}, rows{i, 1}, rows{i, 3}, rows{i, 4}, ...
            rows{i, 5});
end
T = table(rows(:, 1), status, cell2mat(rows(:, 3)), rows(:, 4), rows(:, 5), ...
          'VariableNames', {'check', 'status', 'value', 'unit', 'rule'});
writetable(T, file);
failed = T.check(strcmp(T.status, 'FAIL'));
result.value = T.value(1);
result.unit = T.unit{1};
if isempty(failed)
    result.status = 'PASS';
    result.reason = sprintf('%d of %d checks passed', n, n);
else
    result.status = 'FAIL';
    result.reason = ['failed: ' strjoin(failed.', ', ')];
end
end
