function root = repoRoot()
%REPOROOT Repository root folder (the folder that holds +cfardet, config/ and reports/).
root = fileparts(fileparts(mfilename('fullpath')));
end
