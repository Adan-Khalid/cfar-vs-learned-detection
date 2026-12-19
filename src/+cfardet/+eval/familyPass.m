function [ok, s] = familyPass(T)
%FAMILYPASS Pass rule for a family of measured rates compared with theory.
%   [ok, s] = cfardet.eval.familyPass(T) for a table made by cfardet.eval.checkRates, with
%   one row per comparison. With n comparisons and correct code, the number of values
%   outside their 95 % interval is Binomial(n, 0.05). The family passes when
%     1. that number is no larger than the 99.9 % point of Binomial(n, 0.05), and
%     2. no value lies outside its family-wise 99.9 % interval, that is the interval of
%        confidence 1 - 0.001 / n (Bonferroni), which a correct family breaks with
%        probability below 0.001 however the comparisons are correlated.
%   (docs/01_theory.md, section 1.8.) s holds comparisons, outside95, allowed95,
%   outside999 (values outside the family-wise interval), maxAbsZ and text, a one-line
%   summary for the checks table.
n = height(T);
s.comparisons = n;
s.outside95 = sum(~T.inside95);
s.allowed95 = chanceLimit(n, 0.05, 0.999);
s.outside999 = sum(T.p_value < 0.001 / max(n, 1));
s.maxAbsZ = max(abs(T.z));
ok = s.outside95 <= s.allowed95 && s.outside999 == 0;
s.text = sprintf(['%d values, %d outside 95 %% (limit %d), %d outside the family-wise ' ...
                  '99.9 %% interval (limit 0), max |z| %.2f'], n, s.outside95, s.allowed95, ...
                 s.outside999, s.maxAbsZ);
end

function m = chanceLimit(n, p, level)
% Smallest m with P(X <= m) >= level for X ~ Binomial(n, p).
j = (0:n).';
logPmf = gammaln(n + 1) - gammaln(j + 1) - gammaln(n - j + 1) + j * log(p) + ...
    (n - j) * log1p(-p);
m = find(cumsum(exp(logPmf)) >= level, 1) - 1;
if isempty(m)
    m = n;
end
end
