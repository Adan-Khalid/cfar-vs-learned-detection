function T = rateTable(T, k, n)
%RATETABLE Add count, trials, rate and its 95 % Clopper-Pearson interval to a table.
%   T = cfardet.eval.rateTable(T, k, n), with k and n one entry per row of T.
k = double(k(:));
n = double(n(:)) + zeros(size(k));
T.count = k;
T.trials = n;
T.rate = k ./ n;
[T.ci95_low, T.ci95_high] = cfardet.eval.clopperPearson(k, n, 0.95);
end
