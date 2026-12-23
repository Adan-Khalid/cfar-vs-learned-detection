function result = e02_clutter_models(mode)
%E02_CLUTTER_MODELS Tails of the simulated K and Weibull clutter against the closed forms.
%   result = e02_clutter_models('full') or e02_clutter_models('quick')
%   Draws single-look clutter intensity for three K shapes and three Weibull shapes and
%   compares P(intensity > t) at a few levels t (in units of the mean) with the closed
%   forms of docs/01_theory.md, section 1.5. Also checks that the mean intensity is 1.
%   Passes when the family of tail values passes (cfardet.eval.familyPass) and every mean
%   lies within 5 standard errors of 1.
%   Writes reports/e02_clutter/ (reports/quick/e02_clutter/ in quick mode): tails.csv,
%   means.csv, checks.csv and clutter_tails.png.
if nargin < 1
    mode = 'full';
end
cfg = cfardet.settings('clutter');
sz = cfg.sizes.(mode);
out = cfardet.report.outDir(mode, 'e02_clutter');
rng(cfg.seed, 'twister');
n = sz.tail_samples;
ts = cfg.tail_points;
cases = cfg.tail_cases;
chunk = 1e6;
rows = {};
k = [];
p0 = [];
mrows = {};
for j = 1:numel(cases)
    kind = cases(j).clutter;
    sh = cases(j).shape;
    counts = zeros(1, numel(ts));
    total = 0;
    total2 = 0;
    for c0 = 1:chunk:n
        b = min(chunk, n - c0 + 1);
        z = abs(cfardet.clutter.clutterComplex(kind, sh, [b 1])).^2;
        counts = counts + sum(z > ts, 1);
        total = total + sum(z);
        total2 = total2 + sum(z.^2);
    end
    if strcmp(kind, 'k')
        theory = cfardet.clutter.kCcdf(ts, sh);
    else
        theory = cfardet.clutter.weibullCcdf(ts, sh);
    end
    for i = 1:numel(ts)
        rows(end + 1, :) = {kind, sh, ts(i), n}; %#ok<AGROW>
        k(end + 1, 1) = counts(i); %#ok<AGROW>
        p0(end + 1, 1) = theory(i); %#ok<AGROW>
    end
    mu = total / n;
    se = sqrt(max(total2 / n - mu^2, 0) / n);
    mrows(end + 1, :) = {kind, sh, n, mu, se, abs(mu - 1) / se}; %#ok<AGROW>
end
T = cell2table(rows, 'VariableNames', {'clutter', 'shape', 't', 'samples'});
T.count = k;
T.theory = p0;
T = cfardet.eval.checkRates(T, k, T.samples, p0);
writetable(T, fullfile(out, 'tails.csv'));
M = cell2table(mrows, 'VariableNames', {'clutter', 'shape', 'samples', 'mean', ...
                                        'standard_error', 'z'});
writetable(M, fullfile(out, 'means.csv'));
drawTails(T, cases, ts, n, out);

[ok, s] = cfardet.eval.familyPass(T);
checks = {
          'Clutter tails match the closed forms', ok, s.outside95, 'values outside 95 %', ...
          s.text
          'Mean clutter intensity is 1', all(M.z < 5), max(M.z), 'standard errors', ...
          'every mean within 5 standard errors of 1'
         };
result = cfardet.report.checkTable(checks, fullfile(out, 'checks.csv'));
end

function drawTails(T, cases, ts, n, out)
fig = cfardet.report.newFigure(960, 400);
tl = tiledlayout(fig, 1, 2, 'TileSpacing', 'compact', 'Padding', 'compact');
axK = nexttile(tl);
axW = nexttile(tl);
colours = lines(3);
iK = 0;
iW = 0;
for j = 1:numel(cases)
    kind = cases(j).clutter;
    sh = cases(j).shape;
    if strcmp(kind, 'k')
        ax = axK;
        iK = iK + 1;
        c = colours(iK, :);
        label = sprintf('\\nu = %g', sh);
        tf = logspace(log10(min(ts)), log10(max(ts)), 100);
        curve = cfardet.clutter.kCcdf(tf, sh);
    else
        ax = axW;
        iW = iW + 1;
        c = colours(iW, :);
        label = sprintf('c = %g', sh);
        tf = logspace(log10(min(ts)), log10(max(ts)), 100);
        curve = cfardet.clutter.weibullCcdf(tf, sh);
    end
    sel = strcmp(T.clutter, kind) & T.shape == sh;
    hold(ax, 'on');
    plot(ax, tf, curve, '-', 'Color', c, 'DisplayName', [label ', closed form']);
    plot(ax, T.t(sel), max(T.measured(sel), 0.5 / n), 'o', 'Color', c, 'LineStyle', 'none', ...
         'DisplayName', [label ', simulated']);
end
for ax = [axK axW]
    ax.XScale = 'log';
    ax.YScale = 'log';
    xlabel(ax, 'Intensity over its mean, t');
    ylabel(ax, 'P(intensity > t)');
    cfardet.report.styleAxes(ax);
    legend(ax, 'Location', 'southwest', 'Box', 'off');
end
title(axK, 'K-distributed clutter');
title(axW, 'Weibull clutter');
txt = sprintf(['Simulated clutter (%s samples per shape) against the closed-form tails; ' ...
               'a level no sample exceeded is drawn at half a count'], ...
              cfardet.report.thousands(n));
title(tl, txt, 'FontSize', 11);
cfardet.report.saveFigure(fig, fullfile(out, 'clutter_tails.png'));
close(fig);
end
