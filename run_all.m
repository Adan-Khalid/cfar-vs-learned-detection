function run_all(mode, steps)
%RUN_ALL Run the project in its engineering order; a stopped run picks up where it ended.
%   run_all('quick')   design calculations, the base tests and e01 to e04 with fewer trials:
%                      minutes, base MATLAB only, no recordings. Results go to
%                      reports/quick/, and run_quick_results.zip holds them with the log.
%   run_all('full')    every step at full size. The learned detector needs the Deep
%                      Learning Toolbox, and the recordings steps need the data (see
%                      data/README.md). Results go to reports/.
%   run_all(mode, {'e01_theory', 'e04_drift'})   only the named steps.
%
%   A step that passed is skipped while its code, settings and mode are unchanged (a
%   checksum in run/checkpoints/). Training and the recordings steps also keep partial
%   results in run/ and models/, so a stopped run continues inside the step. Every start and
%   end of a step is a row of progress_log.csv (step, mode, start, seconds, status, value,
%   unit, reason), and summary.csv lists the steps of the last run. Printed output goes to
%   run/run_log_<mode>.txt. The last line printed is RESULT: PASS, FAIL or INCOMPLETE.
if nargin < 1
    mode = 'quick';
end
mode = lower(char(mode));
if ~any(strcmp(mode, {'quick', 'full'}))
    error('run_all:mode', 'mode must be ''quick'' or ''full'', not ''%s''', mode);
end
root = fileparts(mfilename('fullpath'));
addpath(root, fullfile(root, 'src'), fullfile(root, 'design'), fullfile(root, 'experiments'), ...
        fullfile(root, 'tests'));
runDir = fullfile(root, 'run');
if ~isfolder(fullfile(runDir, 'checkpoints'))
    mkdir(fullfile(runDir, 'checkpoints'));
end
reportDir = cfardet.report.outDir(mode);
logFile = fullfile(runDir, sprintf('run_log_%s.txt', mode));
diary(logFile);
diaryOff = onCleanup(@() diary('off'));

plan = stepTable();
if strcmp(mode, 'quick')
    plan = plan([plan.quick]);
end
if nargin >= 2 && ~isempty(steps)
    steps = cellstr(steps);
    unknown = setdiff(steps, {plan.name});
    if ~isempty(unknown)
        error('run_all:step', 'unknown step for mode %s: %s', mode, strjoin(unknown, ', '));
    end
    plan = plan(ismember({plan.name}, steps));
end
have.deep = ~isempty(which('dlnetwork'));
have.data = isfolder(cfardet.dataRoot());
writeEnvironment(reportDir, mode);
fprintf('run_all(''%s''): %d steps, MATLAB %s\n', mode, numel(plan), version('-release'));

everyStep = stepTable();
summary = cell(numel(plan), 7);
for i = 1:numel(plan)
    st = plan(i);
    started = datetime('now', 'Format', 'yyyy-MM-dd HH:mm:ss');
    tStep = tic;
    value = NaN;
    unit = '';
    fp = cfardet.report.fingerprint(stepFiles(root, st), mode);
    ck = checkpointFile(runDir, mode, st.name);
    missing = missingNeeds(st, have);
    blocked = blockedBy(st, everyStep, root, runDir, mode);
    if isfile(ck) && strcmp(strtrim(fileread(ck)), fp)
        status = 'CACHED';
        reason = 'passed earlier with the same code, settings and mode';
    elseif ~isempty(missing)
        status = 'SKIP';
        reason = missing;
    elseif ~isempty(blocked)
        status = 'SKIP';
        reason = blocked;
    else
        logProgress(reportDir, st.name, mode, started, NaN, 'RUNNING', NaN, '', '');
        fprintf('\n=== %s (%s), started %s ===\n', st.name, mode, char(started));
        try
            r = st.run(mode);
            status = r.status;
            value = r.value;
            unit = r.unit;
            reason = r.reason;
        catch err
            status = 'FAIL';
            reason = errorText(err);
            fprintf(2, '%s\n', getReport(err, 'extended', 'hyperlinks', 'off'));
        end
        close('all', 'force');
        if strcmp(status, 'PASS')
            writeText(ck, fp);
        elseif isfile(ck)
            delete(ck);
        end
    end
    secs = toc(tStep);
    logProgress(reportDir, st.name, mode, started, secs, status, value, unit, reason);
    fprintf('%-7s %-24s %8.0f s  %s\n', status, st.name, secs, reason);
    summary(i, :) = {st.name, status, secs, value, unit, reason, char(started)};
end

S = cell2table(summary, 'VariableNames', {'step', 'status', 'seconds', 'value', 'unit', ...
                                          'reason', 'started'});
writetable(S, fullfile(reportDir, 'summary.csv'));
failed = S.step(strcmp(S.status, 'FAIL'));
skipped = S.step(strcmp(S.status, 'SKIP'));
if ~isempty(failed)
    result = sprintf('RESULT: FAIL (%s)', strjoin(failed.', ', '));
elseif ~isempty(skipped)
    result = sprintf('RESULT: INCOMPLETE (skipped: %s)', strjoin(skipped.', ', '));
else
    result = 'RESULT: PASS';
end
fprintf('\n%s\n', result);
diary('off');
if strcmp(mode, 'quick')
    zipFile = fullfile(root, 'run_quick_results.zip');
    zip(zipFile, {fullfile('reports', 'quick'), fullfile('run', 'run_log_quick.txt')}, root);
    fprintf('Results and log: %s\n', zipFile);
end
end

% ------------------------------------------------------------------ the steps
function plan = stepTable()
% One row per step, in the engineering order. code: files and folders whose change makes
% the step run again; config: settings files it reads; needs: 'deep' (Deep Learning
% Toolbox) or 'data' (recordings); after: steps whose results it uses.
ex = @(name) {fullfile('experiments', [name '.m'])};
pk = @(varargin) strcat('src/+cfardet/+', varargin);
base = pk('theory', 'sim', 'clutter', 'detect', 'eval', 'report');
plan = [
        step('design', @designStep, true, {}, {}, {'design/design_calculations.m'}, ...
             {'detectors'})
        step('tests', @testStep, true, {}, {}, {'src/+cfardet', 'tests'}, ...
             {'detectors', 'clutter'})
        step('e01_theory', @e01_theory_checks, true, {}, {}, ...
             [ex('e01_theory_checks'), {'design/design_calculations.m'}, base], ...
             {'detectors', 'theory'})
        step('e02_clutter', @e02_clutter_models, true, {}, {}, ...
             [ex('e02_clutter_models'), pk('clutter', 'eval', 'report')], {'clutter'})
        step('e03_edges', @e03_edges_masking, true, {}, {}, ...
             [ex('e03_edges_masking'), base], {'detectors', 'edges'})
        step('e04_drift', @e04_clutter_drift, true, {}, {}, ...
             [ex('e04_clutter_drift'), base], {'detectors', 'clutter'})
        step('e05_noise', @e05_measured_noise, false, {'data'}, {}, ...
             [ex('e05_measured_noise'), pk('data', 'eval', 'report')], {'radar', 'recordings'})
        step('e06_train', @e06_train_cnn, false, {'deep'}, {'e05_noise'}, ...
             [ex('e06_train_cnn'), base, pk('learn')], {'learned', 'radar'})
        step('e07_compare_sim', @e07_compare_sim, false, {'deep'}, {'e06_train'}, ...
             [ex('e07_compare_sim'), base, pk('learn')], {'detectors', 'compare_sim', 'learned'})
        step('e08_recordings', @e08_recordings, false, {'deep', 'data'}, ...
             {'e05_noise', 'e06_train'}, [ex('e08_recordings'), base, pk('data', 'learn')], ...
             {'detectors', 'radar', 'recordings', 'learned'})
        step('e09_recordings_checks', @e09_recordings_checks, false, {'data'}, ...
             {'e08_recordings'}, [ex('e09_recordings_checks'), base, pk('data')], ...
             {'radar', 'recordings', 'learned'})
        step('e10_timing', @e10_timing, false, {'deep'}, {'e06_train'}, ...
             [ex('e10_timing'), pk('detect', 'learn', 'report')], {'detectors', 'learned'})
        step('e11_visuals', @e11_visuals, false, {}, ...
             {'e01_theory', 'e04_drift', 'e07_compare_sim', 'e08_recordings', ...
              'e09_recordings_checks'}, [ex('e11_visuals'), base, pk('data', 'learn')], ...
             {'detectors', 'radar', 'recordings'})
       ];
end

function s = step(name, run, quick, needs, after, code, config)
s = struct('name', name, 'run', run, 'quick', quick, 'needs', {needs}, 'after', {after}, ...
           'code', {code}, 'config', {config});
end

function r = designStep(mode)
T = design_calculations();
out = cfardet.report.outDir(mode, 'design');
writetable(T, fullfile(out, 'design_table.csv'));
det = cfardet.settings('detectors');
pick = @(section, quantity) T.value(strcmp(T.section, section) & strcmp(T.quantity, quantity));
n1 = pick('1-D window', 'training cells N (chosen)');
g1 = pick('guard cells', 'guard cells per side (chosen)');
n2 = pick('2-D window', 'training cells N');
n2Code = cfardet.detect.nTraining2d(det.two_d.guard, det.two_d.train);
checks = {
          'Design gives the 1-D training cells in config', isequal(n1, 2 * det.one_d.train), ...
          n1, 'cells', 'smallest N with CA-CFAR loss within 1 dB equals 2 x one_d.train'
          'Design gives the guard cells in config', isequal(g1, det.one_d.guard), g1, ...
          'cells', 'smallest guard with leakage below -30 dB equals one_d.guard'
          '2-D window size agrees', isequal(n2, n2Code), n2, 'cells', ...
          'design table and cfardet.detect.nTraining2d'
         };
r = cfardet.report.checkTable(checks, fullfile(out, 'checks.csv'));
end

function r = testStep(mode)
if strcmp(mode, 'quick')
    results = runTestSuite('base');
else
    results = runTestSuite('all');
end
names = {'test', 'passed', 'failed', 'incomplete', 'seconds'};
T = table({results.Name}.', [results.Passed].', [results.Failed].', ...
          [results.Incomplete].', [results.Duration].', 'VariableNames', names);
out = cfardet.report.outDir(mode, 'tests');
writetable(T, fullfile(out, 'test_results.csv'));
nFail = sum(T.failed);
nInc = sum(T.incomplete & ~T.failed);
checks = {'Unit tests', nFail == 0, height(T) - nFail - nInc, 'tests passed', ...
          sprintf('%d tests: %d passed, %d failed, %d not run (recordings or toolbox missing)', ...
                  height(T), height(T) - nFail - nInc, nFail, nInc)};
r = cfardet.report.checkTable(checks, fullfile(out, 'checks.csv'));
end

% ------------------------------------------------------------------ bookkeeping
function files = stepFiles(root, st)
% Every file whose content decides the step's result, in a fixed order.
files = {};
for i = 1:numel(st.code)
    p = fullfile(root, st.code{i});
    if isfolder(p)
        d = dir(fullfile(p, '**', '*.m'));
        files = [files, fullfile({d.folder}, {d.name})]; %#ok<AGROW>
    elseif isfile(p)
        files{end + 1} = p; %#ok<AGROW>
    end
end
d = dir(fullfile(root, 'src', '+cfardet', '*.m'));
files = [files, fullfile({d.folder}, {d.name})];
for i = 1:numel(st.config)
    f = fullfile(root, 'config', [st.config{i} '.json']);
    if isfile(f)
        files{end + 1} = f; %#ok<AGROW>
    end
end
files = unique(files);
end

function f = checkpointFile(runDir, mode, name)
f = fullfile(runDir, 'checkpoints', sprintf('%s_%s.txt', mode, name));
end

function txt = missingNeeds(st, have)
txt = '';
if any(strcmp(st.needs, 'deep')) && ~have.deep
    txt = 'needs the Deep Learning Toolbox';
elseif any(strcmp(st.needs, 'data')) && ~have.data
    txt = 'needs the recordings (data/README.md)';
end
end

function txt = blockedBy(st, everyStep, root, runDir, mode)
% A step waits for every step in its "after" list to have passed with today's code.
txt = '';
for i = 1:numel(st.after)
    dep = everyStep(strcmp({everyStep.name}, st.after{i}));
    ck = checkpointFile(runDir, mode, dep.name);
    fp = cfardet.report.fingerprint(stepFiles(root, dep), mode);
    if ~isfile(ck) || ~strcmp(strtrim(fileread(ck)), fp)
        txt = sprintf('waits for %s to pass', dep.name);
        return
    end
end
end

function logProgress(reportDir, name, mode, started, secs, status, value, unit, reason)
file = fullfile(reportDir, 'progress_log.csv');
isNew = ~isfile(file);
fid = fopen(file, 'a');
if fid < 0
    error('run_all:log', 'cannot write %s', file);
end
closer = onCleanup(@() fclose(fid));
if isNew
    fprintf(fid, 'step,mode,started,seconds,status,value,unit,reason\n');
end
fprintf(fid, '%s,%s,%s,%s,%s,%s,%s,%s\n', name, mode, char(started), num(secs), status, ...
        num(value), quoted(unit), quoted(reason));
end

function t = num(x)
if isnan(x)
    t = '';
else
    t = sprintf('%.6g', x);
end
end

function out = quoted(txt)
txt = regexprep(char(txt), '\s+', ' ');
out = ['"' strrep(strtrim(txt), '"', '""') '"'];
end

function writeEnvironment(reportDir, mode)
T = table({version('-release')}, {computer}, {mode}, ...
          {char(datetime('now', 'Format', 'yyyy-MM-dd HH:mm'))}, 'VariableNames', ...
          {'matlab_release', 'platform', 'mode', 'run_started'});
writetable(T, fullfile(reportDir, 'environment.csv'));
end

function writeText(file, txt)
fid = fopen(file, 'w');
fprintf(fid, '%s\n', txt);
fclose(fid);
end

function txt = errorText(err)
txt = err.message;
if ~isempty(err.stack)
    txt = sprintf('%s (in %s, line %d)', err.message, err.stack(1).name, err.stack(1).line);
end
end
