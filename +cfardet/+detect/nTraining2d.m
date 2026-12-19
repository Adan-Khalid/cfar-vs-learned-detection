function n = nTraining2d(guard, train)
%NTRAINING2D Number of training cells in the 2-D ring (guard and train: [range Doppler]).
outer = prod(2 * (guard + train) + 1);
inner = prod(2 * guard + 1);
n = outer - inner;
end
