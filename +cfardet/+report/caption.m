function caption(fig, text, heightFraction)
%CAPTION A caption under the plot, inside the figure, for frames shown without a page.
%   cfardet.report.caption(fig, text) writes text centred in the bottom 18 % of the figure;
%   cfardet.report.caption(fig, text, h) uses the bottom fraction h. Keep the axes above it.

if nargin < 3
    heightFraction = 0.18;
end
S = cfardet.report.figureStyle();
annotation(fig, 'textbox', [0.03 0.01 0.94 heightFraction], 'String', text, ...
           'EdgeColor', 'none', 'HorizontalAlignment', 'center', 'VerticalAlignment', 'middle', ...
           'FontSize', 11, 'Color', S.ink, 'Interpreter', 'none', 'FitBoxToText', 'off');
end
