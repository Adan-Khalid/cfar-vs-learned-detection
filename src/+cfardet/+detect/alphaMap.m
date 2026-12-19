function a = alphaMap(method, pfaDesign, counts, looks, rankFraction, n1, n2)
%ALPHAMAP Threshold factor per cell when the number of training cells varies (truncate).
%
%   CA and OS: one factor per distinct count. GO and SO: one per distinct pair of half
%   sizes; a half that is empty leaves plain CA on the other half.
a = zeros(size(counts));
method = lower(method);
if any(strcmp(method, {'ca', 'os'}))
    u = unique(counts(:)).';
    for c = u
        if strcmp(method, 'os')
            r = cfardet.theory.defaultRank(c, rankFraction);
        else
            r = [];
        end
        a(counts == c) = cfardet.theory.alphaFor(method, pfaDesign, c, looks, r);
    end
    return
end
pairs = [round(n1(:)), round(n2(:))];
[u, ~, inv] = unique(pairs, 'rows');
vals = zeros(size(u, 1), 1);
for j = 1:size(u, 1)
    if u(j, 1) == 0 || u(j, 2) == 0
        vals(j) = cfardet.theory.alphaFor('ca', pfaDesign, max(u(j, :)), looks);
    else
        vals(j) = cfardet.theory.alphaFor(method, pfaDesign, sum(u(j, :)), looks, [], u(j, :));
    end
end
a(:) = vals(inv);
end
