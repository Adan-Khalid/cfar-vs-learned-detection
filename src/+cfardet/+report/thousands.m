function s = thousands(n)
%THOUSANDS A whole number written with thousands separators, for figure titles.
%   s = cfardet.report.thousands(10000128) gives '10,000,128'; negative numbers keep their sign.

s = sprintf('%d', round(abs(n)));
k = numel(s) - 3;
while k > 0
    s = [s(1:k) ',' s(k + 1:end)];
    k = k - 3;
end
if n < 0
    s = ['-' s];
end
end
