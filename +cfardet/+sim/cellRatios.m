function r = cellRatios(nTrain, trials, opts)
%CELLRATIOS Monte Carlo on independent cells.
%
%   r = cfardet.sim.cellRatios(nTrain, trials, Name=Value) returns a struct with one field per
%   detector holding z0 / Z for every trial, so Pfa or Pd at a threshold factor alpha is
%   mean(r.(method) > alpha). Cells 1..n1 form the first GO/SO half, the next n2 the
%   second; any remaining cells count for CA and OS only.
%   Options: methods {'ca','go','so','os'}, looks 1, halves [N/2 N/2], rankFraction 0.75,
%   snrDb [] (noise only), swerling 1, chunk 2e6 (cells drawn at a time).
arguments
    nTrain (1, 1) double
    trials (1, 1) double
    opts.methods cell = {'ca', 'go', 'so', 'os'}
    opts.looks (1, 1) double = 1
    opts.halves double = []
    opts.rankFraction (1, 1) double = 0.75
    opts.snrDb double = []
    opts.swerling (1, 1) double = 1
    opts.chunk (1, 1) double = 2e6
end
halves = opts.halves;
if isempty(halves)
    halves = [floor(nTrain / 2), floor(nTrain / 2)];
end
n1 = halves(1);
n2 = halves(2);
k = cfardet.theory.defaultRank(nTrain, opts.rankFraction);
for m = 1:numel(opts.methods)
    r.(opts.methods{m}) = zeros(trials, 1);
end
step = max(1, floor(opts.chunk / (nTrain + 1)));
K = opts.looks;
for s = 1:step:trials
    m_ = min(step, trials - s + 1);
    tr = cfardet.clutter.gammaRnd(K, 1, [m_ nTrain]);
    z0 = drawCut(m_, K, opts.snrDb, opts.swerling);
    rows = s:s + m_ - 1;
    if isfield(r, 'ca')
        r.ca(rows) = z0 ./ mean(tr, 2);
    end
    if isfield(r, 'go') || isfield(r, 'so')
        a = mean(tr(:, 1:n1), 2);
        b = mean(tr(:, n1 + 1:n1 + n2), 2);
        if isfield(r, 'go')
            r.go(rows) = z0 ./ max(a, b);
        end
        if isfield(r, 'so')
            r.so(rows) = z0 ./ min(a, b);
        end
    end
    if isfield(r, 'os')
        srt = sort(tr, 2);
        r.os(rows) = z0 ./ srt(:, k);
    end
end
end

function z0 = drawCut(m, K, snrDb, swerling)
if isempty(snrDb)
    z0 = cfardet.clutter.gammaRnd(K, 1, [m 1]);
    return
end
snr = 10^(snrDb / 10);
if swerling == 1
    z0 = -log(rand(m, 1)) * (1 + snr);
else
    ph = 2 * pi * rand(m, K);
    nz = cfardet.clutter.complexGaussian([m K]);
    z0 = sum(abs(sqrt(snr) * exp(1i * ph) + nz).^2, 2);
end
end
