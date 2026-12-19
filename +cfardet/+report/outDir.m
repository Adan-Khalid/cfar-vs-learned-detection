function d = outDir(mode, varargin)
%OUTDIR Output folder of a run step, made if missing.
%   d = cfardet.report.outDir('full', 'e01_theory') is reports/e01_theory;
%   d = cfardet.report.outDir('quick', 'e01_theory') is reports/quick/e01_theory, so a quick
%   run never overwrites the results of a full run.
switch lower(char(mode))
    case 'full'
        d = fullfile(cfardet.repoRoot(), 'reports', varargin{:});
    case 'quick'
        d = fullfile(cfardet.repoRoot(), 'reports', 'quick', varargin{:});
    otherwise
        error('cfardet:mode', 'mode must be ''quick'' or ''full'', not ''%s''', char(mode));
end
if ~isfolder(d)
    mkdir(d);
end
end
