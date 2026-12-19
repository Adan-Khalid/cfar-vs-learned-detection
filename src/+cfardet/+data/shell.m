function [status, out] = shell(cmd)
%SHELL Run a system command without MATLAB's library path.
%   [status, out] = cfardet.data.shell(cmd). On Linux, MATLAB's own libraries break the
%   system curl and unzip, so the command runs under env -u LD_LIBRARY_PATH. out holds what
%   the command printed (standard output and errors).
if isunix
    cmd = ['env -u LD_LIBRARY_PATH ' cmd];
end
[status, out] = system(cmd);
end
