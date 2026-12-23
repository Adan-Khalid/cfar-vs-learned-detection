function run_all(mode, varargin)
%RUN_ALL Run the project in its engineering order; a stopped run picks up where it ended.
%   run_all('quick')   design calculations, the base tests and e01 to e04 with fewer
%                      trials, then a timing of the costly parts that predicts the length
%                      of the full run: minutes, no recordings. Results go to reports/quick/.
%   run_all('full')    every step at full size. The learned detector needs the Deep
%                      Learning Toolbox, and the recordings steps need the data (see
%                      data/README.md); without the data the simulation study still runs
%                      whole (training of the simulation networks, e07, the README
%                      pictures) and the recordings steps are skipped. Results go to
%                      reports/.
%   run_all('full', download=true)   also downloads the recordings archive (15.8 GB,
%                      cfardet.data.fetchRecordings) when a recordings step needs it and
%                      it is not in the data folder of config/paths.json. The archive is
%                      never unpacked whole: each step unpacks one recording at a time.
%   run_all(mode, {'e01_theory', 'e04_drift'})   only the named steps.
%   run_all('full', reuse=true)   keeps the partial results a step made before its code
%                      changed (see cfardet.report.partKey): for a fix in the last part of
%                      a step, so that training or the recordings are not run again. By
%                      default a code change makes them again.
%
%   A step that passed is skipped while its code, settings and mode are unchanged (a
%   checksum in run/checkpoints/). Training and the recordings steps also keep partial
%   results in run/ and models/, so a stopped run continues inside the step. Every start and
%   end of a step is a row of progress_log.csv (step, mode, start, seconds, status, value,
%   unit, reason), and summary.csv lists the steps of the last run. Printed output goes to
%   run/run_log_<mode>.txt. The last line printed is RESULT: PASS, FAIL or INCOMPLETE, and
%   cfar_<mode>_results.zip holds the results and the log.
%
%   In MATLAB Online the session's files are gone when it ends, so every finished step,
%   checksum, log and partial state is also copied to MATLAB Drive (checkpoint_copies in
%   config/paths.json), and a new run first restores what is missing. The results zip is
%   copied there too (results_copy). Delete the checkpoint copies folder to start afresh.
if nargin < 1
    mode = 'quick';
end
mode = lower(char(mode));
if ~any(strcmp(mode, {'quick', 'full'}))
    error('run_all:mode', 'mode must be ''quick'' or ''full'', not ''%s''', mode);
end
[steps, download, reuse] = parseOptions(varargin);
root = fileparts(mfilename('fullpath'));
addpath(root, fullfile(root, 'src'), fullfile(root, 'design'), fullfile(root, 'experiments'), ...
        fullfile(root, 'tests'));
restored = cfardet.report.restoreCopies();
runDir = fullfile(root, 'run');
if ~isfolder(fullfile(runDir, 'checkpoints'))
    mkdir(fullfile(runDir, 'checkpoints'));
end
reportDir = cfardet.report.outDir(mode);
logFile = fullfile(runDir, sprintf('run_log_%s.txt', mode));
diary(logFile);
diaryOff = onCleanup(@() diary('off'));

plan = stepTable();
plan = plan(cellfun(@(m) any(strcmp(m, mode)), {plan.modes}));
if ~isempty(steps)
    unknown = setdiff(steps, {plan.name});
    if ~isempty(unknown)
        error('run_all:step', 'unknown step for mode %s: %s', mode, strjoin(unknown, ', '));
    end
    plan = plan(ismember({plan.name}, steps));
end
have.deep = ~isempty(which('dlnetwork'));
dataSource = cfardet.data.source();
have.data = ~strcmp(dataSource.kind, 'none');
have.download = download;
writeEnvironment(reportDir, mode);
fprintf('run_all(''%s''): %d steps, MATLAB %s, %d threads\n', mode, numel(plan), ...
        version('-release'), maxNumCompThreads);
if restored > 0
    fprintf('Restored %d files from the checkpoint copies\n', restored);
end

everyStep = stepTable();
summary = cell(numel(plan), 7);
for i = 1:numel(plan)
    st = plan(i);
    started = datetime('now', 'Format', 'yyyy-MM-dd HH:mm:ss');
    tStep = tic;
    value = NaN;
    unit = '';
    fp = cfardet.report.fingerprint(stepFiles(root, st, everyStep), mode);
    ck = checkpointFile(runDir, mode, st.name);
    missing = missingNeeds(st, have);
    blocked = blockedBy(st, everyStep, root, runDir, mode);
    done = isfile(ck) && strcmp(strtrim(fileread(ck)), fp) && ...
        isfile(fullfile(reportDir, st.name, 'checks.csv'));
    % The recordings are fetched before the first step that reads them; in a full run that
    % is the tests step, whose Recordings-tagged test reads one recording.
    wantsData = any(strcmp(st.needs, 'data')) || ...
        (strcmp(st.name, 'tests') && strcmp(mode, 'full'));
    if ~done && isempty(blocked) && wantsData && ~have.data && have.download
        have.data = fetchData(reportDir, mode);
        have.download = false;            % one try per run
        missing = missingNeeds(st, have);
        tStep = tic;
    end
    if done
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
        % The step's partial results are keyed on the checksum of the code that makes them
        % (cfardet.report.partKey); reuse=true keeps the checksum they were made with.
        codeFile = fullfile(runDir, 'checkpoints', sprintf('%s_%s_partial.txt', mode, st.name));
        code = fp;
        if reuse && isfile(codeFile)
            code = strtrim(fileread(codeFile));
        else
            writeText(codeFile, fp);
            cfardet.report.keepCopy(codeFile);
        end
        setenv('CFAR_STEP_CODE', code);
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
        setenv('CFAR_STEP_CODE', '');
        close('all', 'force');
        if strcmp(status, 'PASS')
            writeText(ck, fp);
        else
            writeText(ck, status);        % overwrites an older pass, here and in the copies
        end
        cfardet.report.keepCopy(fullfile(reportDir, st.name), ck);
    end
    secs = toc(tStep);
    logProgress(reportDir, st.name, mode, started, secs, status, value, unit, reason);
    fprintf('%-7s %-24s %8.0f s  %s\n', status, st.name, secs, reason);
    cfardet.report.keepCopy(fullfile(reportDir, 'progress_log.csv'), logFile);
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
zipFile = fullfile(root, sprintf('cfar_%s_results.zip', mode));
zip(zipFile, [resultFolders(root, mode), {fullfile('run', sprintf('run_log_%s.txt', mode))}], ...
    root);
fprintf('Results and log: %s\n', zipFile);
cfardet.report.keepCopy(fullfile(reportDir, 'summary.csv'), fullfile(reportDir, ...
                                                                     'environment.csv'), logFile);
p = cfardet.paths();
if ~isempty(p.results)
    [~, name, ext] = fileparts(zipFile);
    copyfile(zipFile, fullfile(p.results, [name ext '.part']), 'f');
    movefile(fullfile(p.results, [name ext '.part']), fullfile(p.results, [name ext]), 'f');
    fprintf('Copied to %s\n', fullfile(p.results, [name ext]));
end
end

function [steps, download, reuse] = parseOptions(args)
% run_all(mode, steps, download=true, reuse=true): steps is a list of step names, optional.
steps = {};
download = false;
reuse = false;
if ~isempty(args) && (iscell(args{1}) || (isstring(args{1}) && ~isscalar(args{1})) || ...
                      ~any(strcmpi(char(args{1}), {'download', 'reuse'})))
    steps = cellstr(args{1});
    args = args(2:end);
end
if mod(numel(args), 2) ~= 0
    error('run_all:options', 'options come in pairs, for example download=true');
end
for i = 1:2:numel(args)
    switch lower(char(args{i}))
        case 'download'
            download = logical(args{i + 1});
        case 'reuse'
            reuse = logical(args{i + 1});
        otherwise
            error('run_all:options', 'unknown option %s', char(args{i}));
    end
end
end

function ok = fetchData(reportDir, mode)
% Download and list the recordings archive; a failure is logged and leaves the data steps
% skipped. Each step unpacks the recordings it reads one at a time.
started = datetime('now', 'Format', 'yyyy-MM-dd HH:mm:ss');
t0 = tic;
fprintf('\n=== fetch_data (%s), started %s ===\n', mode, char(started));
try
    [~, info] = cfardet.data.fetchRecordings();
    logProgress(reportDir, 'fetch_data', mode, started, toc(t0), 'PASS', info.recordings, ...
                'recordings', sprintf('%s; %d radar frames; download %.0f s, listing %.0f s', ...
                                      info.action, info.radar_frames, info.download_seconds, ...
                                      info.list_seconds));
    ok = true;
catch err
    fprintf(2, '%s\n', getReport(err, 'extended', 'hyperlinks', 'off'));
    logProgress(reportDir, 'fetch_data', mode, started, toc(t0), 'FAIL', NaN, '', ...
                errorText(err));
    ok = false;
end
end

function folders = resultFolders(root, mode)
% What the results zip holds: reports/quick for a quick run, the rest of reports/ for a
% full run.
if strcmp(mode, 'quick')
    folders = {fullfile('reports', 'quick')};
    return
end
d = dir(fullfile(root, 'reports'));
d = d(~ismember({d.name}, {'.', '..', 'quick'}));
folders = fullfile('reports', {d.name});
end

% ------------------------------------------------------------------ the steps
function plan = stepTable()
% One row per step, in the engineering order. modes: the run modes that include it;
% code: files and folders whose change makes the step run again; config: settings files
% it reads; needs: 'deep' (Deep Learning Toolbox) or 'data' (recordings); after: steps
% whose results it uses.
ex = @(name) {fullfile('experiments', [name '.m'])};
pk = @(varargin) strcat('src/+cfardet/+', varargin);
base = pk('theory', 'sim', 'clutter', 'detect', 'eval', 'report');
both = {'quick', 'full'};
quick = {'quick'};
full = {'full'};
plan = [
        step('design', @designStep, both, {}, {}, {'design/design_calculations.m'}, ...
             {'detectors'})
        step('tests', @testStep, both, {}, {}, {'src/+cfardet', 'tests'}, ...
             {'detectors', 'clutter'})
        step('e01_theory', @e01_theory_checks, both, {}, {}, ...
             [ex('e01_theory_checks'), {'design/design_calculations.m'}, base], ...
             {'detectors', 'theory'})
        step('e02_clutter', @e02_clutter_models, both, {}, {}, ...
             [ex('e02_clutter_models'), pk('clutter', 'eval', 'report')], {'clutter'})
        step('e03_edges', @e03_edges_masking, both, {}, {}, ...
             [ex('e03_edges_masking'), base], {'detectors', 'edges'})
        step('e04_drift', @e04_clutter_drift, both, {}, {}, ...
             [ex('e04_clutter_drift'), base], {'detectors', 'clutter'})
        step('budget', @run_budget, quick, {}, {}, ...
             [ex('run_budget'), ex('e01_theory_checks'), ex('e02_clutter_models'), ...
              ex('e03_edges_masking'), ex('e04_clutter_drift'), base, pk('learn', 'data')], ...
             {'learned', 'compare_sim', 'recordings', 'theory', 'clutter', 'edges'})
        step('e05_noise', @e05_measured_noise, full, {'data'}, {}, ...
             [ex('e05_measured_noise'), base, pk('data')], {'radar', 'recordings', 'learned'})
        step('e06_train', @(m) e06_train_cnn(m, 'sim'), full, {'deep'}, {}, ...
             [ex('e06_train_cnn'), base, pk('learn')], {'learned'})
        step('e07_compare_sim', @e07_compare_sim, full, {'deep'}, {'e06_train'}, ...
             [ex('e07_compare_sim'), base, pk('learn')], {'detectors', 'compare_sim', 'learned'})
        step('e06_train_radar', @(m) e06_train_cnn(m, 'radar'), full, {'deep', 'data'}, ...
             {'e05_noise'}, [ex('e06_train_cnn'), base, pk('learn')], {'learned', 'radar'})
        step('e08_recordings', @e08_recordings, full, {'deep', 'data'}, ...
             {'e05_noise', 'e06_train_radar'}, ...
             [ex('e08_recordings'), base, pk('data', 'learn')], ...
             {'detectors', 'radar', 'recordings', 'learned'})
        step('e09_recordings_checks', @e09_recordings_checks, full, {'data'}, ...
             {'e08_recordings'}, [ex('e09_recordings_checks'), base, pk('data')], ...
             {'radar', 'recordings', 'learned'})
        step('e10_timing', @e10_timing, full, {'deep', 'data'}, {'e06_train_radar'}, ...
             [ex('e10_timing'), pk('data', 'detect', 'learn', 'report')], ...
             {'detectors', 'learned', 'radar', 'recordings'})
        step('e11_visuals', @(m) e11_visuals(m, 'sim'), full, {}, ...
             {'e06_train', 'e07_compare_sim'}, [ex('e11_visuals'), pk('report')], ...
             {'compare_sim', 'learned'})
        step('e11_visuals_recordings', @(m) e11_visuals(m, 'recordings'), full, ...
             {'deep', 'data'}, {'e07_compare_sim', 'e08_recordings', ...
                                'e09_recordings_checks', 'e11_visuals'}, ...
             [ex('e11_visuals'), base, pk('data', 'learn')], ...
             {'detectors', 'radar', 'recordings', 'learned', 'compare_sim'})
       ];
end

function s = step(name, run, modes, needs, after, code, config)
s = struct('name', name, 'run', run, 'modes', {modes}, 'needs', {needs}, 'after', {after}, ...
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
function files = stepFiles(root, st, everyStep)
% Every file whose content decides the step's result, sorted: its code, the top-level
% package files and its settings files, and those of every step whose results it uses (so
% it runs again when one of them changes).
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
for i = 1:numel(st.after)
    dep = everyStep(strcmp({everyStep.name}, st.after{i}));
    files = [files, stepFiles(root, dep, everyStep)]; %#ok<AGROW>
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
    txt = 'needs the recordings: run_all(''full'', download=true), or data/README.md';
end
end

function txt = blockedBy(st, everyStep, root, runDir, mode)
% A step waits for every step in its "after" list to have passed with today's code.
txt = '';
for i = 1:numel(st.after)
    dep = everyStep(strcmp({everyStep.name}, st.after{i}));
    ck = checkpointFile(runDir, mode, dep.name);
    fp = cfardet.report.fingerprint(stepFiles(root, dep, everyStep), mode);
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
T = table({version('-release')}, {computer}, maxNumCompThreads, {mode}, ...
          {char(datetime('now', 'Format', 'yyyy-MM-dd HH:mm'))}, 'VariableNames', ...
          {'matlab_release', 'platform', 'threads', 'mode', 'run_started'});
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
