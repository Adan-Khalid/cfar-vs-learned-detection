function h = fingerprint(files, extra)
%FINGERPRINT Short checksum of a list of files and a text, to tell whether a step must rerun.
%   h = cfardet.report.fingerprint(files, extra) returns 8 hexadecimal digits. files is a
%   cell array of paths (read as bytes, in the order given); extra is any text, for example
%   the run mode. Each part is an Adler-32 sum, computed with vector sums (exact in double
%   precision for files up to tens of megabytes), and the parts are summed once more.
if nargin < 2
    extra = '';
end
parts = cell(1, numel(files) + 1);
for i = 1:numel(files)
    fid = fopen(files{i}, 'r');
    if fid < 0
        error('cfardet:fingerprint', 'cannot read %s', files{i});
    end
    b = fread(fid, Inf, '*uint8');
    fclose(fid);
    parts{i} = sprintf('%08x', adler32(double(b)));
end
parts{end} = sprintf('%08x', adler32(double(uint8(char(extra)))));
h = sprintf('%08x', adler32(double(uint8([parts{:}]))));
end

function a = adler32(b)
m = 65521;
b = b(:);
n = numel(b);
s1 = mod(1 + sum(b), m);
s2 = mod(n + sum((n:-1:1).' .* b), m);
a = s2 * 65536 + s1;
end
