function root = repoRoot()
%REPOROOT Repository root folder (the folder that holds src/, config/ and reports/).
root = fileparts(fileparts(fileparts(mfilename('fullpath'))));
end
