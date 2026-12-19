function p = pfa(method, alpha, nTrain, looks, rank, halves)
%PFA False-alarm probability of a CFAR detector with threshold factor alpha.
%
%   p = cfardet.theory.pfa(method, alpha, nTrain, looks, rank, halves); method 'ca', 'go', 'so'
%   or 'os'. Closed forms for one look (and CA at any K), numerical integration otherwise.
if nargin < 4 || isempty(looks)
    looks = 1;
end
if nargin < 5
    rank = [];
end
if nargin < 6
    halves = [];
end
method = lower(method);
if strcmp(method, 'ca')
    p = cfardet.theory.pfaCa(alpha, nTrain, looks);
    return
end
if strcmp(method, 'os') && isempty(rank)
    rank = cfardet.theory.defaultRank(nTrain);
end
if any(strcmp(method, {'go', 'so'})) && isempty(halves)
    halves = [nTrain / 2, nTrain / 2];
end
if looks == 1
    if strcmp(method, 'os')
        p = cfardet.theory.pfaOsK1(alpha, nTrain, rank);
        return
    end
    if halves(1) == halves(2)
        if strcmp(method, 'go')
            p = cfardet.theory.pfaGoK1(alpha, halves(1));
        else
            p = cfardet.theory.pfaSoK1(alpha, halves(1));
        end
        return
    end
end
p = cfardet.theory.expectOverBackground(@(z) gammainc(alpha * z, looks, 'upper'), method, ...
                                        nTrain, looks, rank, halves);
p = min(max(p, 0), 1);
end
