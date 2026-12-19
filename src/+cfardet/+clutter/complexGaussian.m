function x = complexGaussian(sz)
%COMPLEXGAUSSIAN Circular complex Gaussian samples with unit power, array of size sz.
x = (randn(sz) + 1i * randn(sz)) * sqrt(0.5);
end
