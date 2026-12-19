function x = strayThreshold(D, d, t, rate, edges)
%STRAYTHRESHOLD Lowest threshold whose stray detections per frame do not exceed rate.
%   x = cfardet.eval.strayThreshold(D, d, t, rate, edges), with D, d, t and edges as in
%   cfardet.eval.foundStray. x is a histogram edge: the lowest one at or above which at
%   most floor(rate x frames) stray statistics lie. NaN if none does.
c = zeros(numel(edges) - 1, 1);
frames = 0;
for i = 1:numel(D)
    c = c + double(D{i}.hist{d}(:, t));
    frames = frames + D{i}.frames;
end
above = flipud(cumsum(flipud(c)));          % stray statistics at or above each edge
i0 = find(above <= floor(rate * frames + 1e-9), 1);   % (k / n) * n can fall just below k
x = NaN;
if ~isempty(i0)
    x = edges(i0);
end
end
