function p = pfaOsK1(alpha, nTrain, rank)
%PFAOSK1 OS-CFAR, one look: prod_{i<k} (N - i) / (N - i + alpha).
a = reshape(alpha, 1, []);
i = (0:rank - 1).';
p = reshape(exp(sum(log(nTrain - i) - log(nTrain - i + a), 1)), size(alpha));
end
