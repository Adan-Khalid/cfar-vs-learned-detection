function m = localMaxima2d(power, edge)
%LOCALMAXIMA2D Cells that are the largest of their 3 x 3 neighbourhood.
%
%   edge: {range edge, Doppler edge}, default {'reflect', 'wrap'}; 'truncate' treats cells
%   outside the map as minus infinity.
if nargin < 2
    edge = {'reflect', 'wrap'};
end
if ischar(edge) || isstring(edge)
    edge = {char(edge), char(edge)};
end
[nr, nd] = size(power);
ir = cfardet.detect.padIndex(nr, 1, edge{1});
id = cfardet.detect.padIndex(nd, 1, edge{2});
Xp = -Inf(nr + 2, nd + 2);
Xp(ir > 0, id > 0) = power(ir(ir > 0), id(id > 0));
M = -Inf(nr, nd);
for dr = -1:1
    for dd = -1:1
        M = max(M, Xp((2:nr + 1) + dr, (2:nd + 1) + dd));
    end
end
m = power >= M;
end
