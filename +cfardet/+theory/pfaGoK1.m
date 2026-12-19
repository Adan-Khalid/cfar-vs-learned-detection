function p = pfaGoK1(alpha, n)
%PFAGOK1 GO-CFAR with two equal sides of n cells, one look: 2 (1+T)^-n - P_SO(T).
p = 2 * (1 + alpha / n).^(-n) - cfardet.theory.pfaSoK1(alpha, n);
end
