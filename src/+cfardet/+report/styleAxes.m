function styleAxes(ax, withGrid)
%STYLEAXES The repository's look on one axes: light grey grid, no box, muted axis lines.
%   cfardet.report.styleAxes(ax) turns the major grid on, drawn behind the data;
%   styleAxes(ax, false) leaves it off and keeps the ticks above the data (range-Doppler maps
%   and pictures). Call it after the labels are set.

if nargin < 2
    withGrid = true;
end
S = cfardet.report.figureStyle();
ax.Box = 'off';
ax.LineWidth = 0.8;
ax.XColor = S.muted;
ax.YColor = S.muted;
ax.FontSize = S.fontSize;
ax.TitleFontWeight = 'normal';
ax.Title.Color = S.ink;
ax.XLabel.Color = S.ink;
ax.YLabel.Color = S.ink;
ax.XMinorGrid = 'off';
ax.YMinorGrid = 'off';
if withGrid
    ax.XGrid = 'on';
    ax.YGrid = 'on';
    ax.GridColor = S.grid;
    ax.GridAlpha = 1;
    ax.Layer = 'bottom';
else
    ax.XGrid = 'off';
    ax.YGrid = 'off';
    ax.Layer = 'top';
end
end
