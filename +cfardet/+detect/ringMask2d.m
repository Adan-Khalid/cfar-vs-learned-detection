function ring = ringMask2d(guard, train)
%RINGMASK2D Logical mask of the training ring, centred on the cell under test.
h = guard + train;
ring = true(2 * h(1) + 1, 2 * h(2) + 1);
ring(h(1) + 1 - guard(1):h(1) + 1 + guard(1), h(2) + 1 - guard(2):h(2) + 1 + guard(2)) = false;
end
