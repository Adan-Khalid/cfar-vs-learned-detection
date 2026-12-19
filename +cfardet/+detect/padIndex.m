function idx = padIndex(n, h, edge)
%PADINDEX Source index (1-based) of each cell of an axis padded by h cells on each side.
%
%   idx has n + 2h entries; padded cell q comes from original cell idx(q), or from nowhere
%   (idx = 0, a zero) for 'truncate'.
%   'wrap'     circular
%   'reflect'  mirror without repeating the edge cell: ... 3 2 | 1 2 3 ...
%   'truncate' no padding cells exist (they are marked 0)
i = -h:(n + h - 1);                     % 0-based positions
switch lower(edge)
    case 'wrap'
        idx = mod(i, n) + 1;
    case 'reflect'
        if n <= h
            error('cfardet:edge', 'array too short for reflect padding; use wrap or truncate');
        end
        j = i;
        j(j < 0) = -j(j < 0);
        j(j >= n) = 2 * (n - 1) - j(j >= n);
        idx = j + 1;
    case 'truncate'
        idx = i + 1;
        idx(i < 0 | i >= n) = 0;
    otherwise
        error('cfardet:edge', 'unknown edge %s (wrap, reflect, truncate)', edge);
end
end
