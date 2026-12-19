function results = runTestSuite(selection)
%RUNTESTSUITE Run the matlab.unittest tests of the repository.
%   results = runTestSuite('base')  tests that need no toolbox, no recordings and no long
%                                   run (the set the CI workflow runs on every push)
%   results = runTestSuite('all')   every test; tests whose recordings or toolbox are
%                                   missing are filtered by their assumptions
%   Tags: DeepLearning (needs the Deep Learning Toolbox), Recordings (needs the measured
%   data, see data/README.md), Slow (minutes).
if nargin < 1
    selection = 'base';
end
here = fileparts(mfilename('fullpath'));
addpath(fileparts(here), fullfile(fileparts(here), 'src'));
suite = matlab.unittest.TestSuite.fromFolder(here);
if strcmp(selection, 'base')
    import matlab.unittest.selectors.HasTag
    suite = suite.selectIf(~HasTag('DeepLearning') & ~HasTag('Recordings') & ~HasTag('Slow'));
end
runner = matlab.unittest.TestRunner.withTextOutput;
results = runner.run(suite);
end
