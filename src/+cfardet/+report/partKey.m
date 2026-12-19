function key = partKey(settingsText)
%PARTKEY Key of a step's partial results: its settings and, under run_all, its code.
%   key = cfardet.report.partKey(settingsText) is a checksum (cfardet.report.fingerprint)
%   of settingsText and of the CFAR_STEP_CODE environment variable. While a step runs,
%   run_all sets CFAR_STEP_CODE to the step's checksum (its code and settings files, and
%   those of the steps whose results it uses), so partial results saved by older code have
%   another key and are made again rather than mixed into a new run.
%   run_all(mode, reuse=true) sets it to the checksum the step started with last time, so
%   the partial results made then are reused: this saves the time of a step after a fix
%   that does not change how they are made (for example in the tables at the end of a
%   step). Outside run_all the variable is empty and the key depends on the settings only.
key = cfardet.report.fingerprint({}, [char(settingsText) '|' getenv('CFAR_STEP_CODE')]);
end
