function n = halves2d(guard, train, splitAxis)
%HALVES2D Cells in each GO/SO half of the 2-D ring (both halves are equal).
%
%   splitAxis 1 splits along range (halves before and after the CUT in range), 2 along
%   Doppler; the cells level with the CUT on that axis belong to neither half.
if nargin < 3
    splitAxis = 1;
end
ax = splitAxis;
other = 3 - ax;
full = 2 * (guard(other) + train(other)) + 1;
inner = 2 * guard(other) + 1;
n = (guard(ax) + train(ax)) * full - guard(ax) * inner;
end
