classdef (TestTags = {'Recordings'}) TestRecordingsData < matlab.unittest.TestCase
    %TESTRECORDINGSDATA One recording read from the measured data (see data/README.md).
    %Tagged, and left out where the recordings are not there.

    methods (TestClassSetup)

        function addRepository(tc)
            root = fileparts(fileparts(mfilename('fullpath')));
            addpath(root, fullfile(root, 'src'));
            s = cfardet.data.source();
            tc.assumeFalse(strcmp(s.kind, 'none'), 'needs the recordings');
        end

    end

    methods (Test)

        function firstRecordingReadsAsMaps(tc)
            s = cfardet.data.source();
            names = cfardet.data.listRecordings(s);
            tc.verifyGreaterThanOrEqual(numel(names), 22);
            rec = cfardet.data.openRecording(names{1}, s);
            tc.addTeardown(@() cfardet.data.closeRecording(rec));
            [files, ids] = cfardet.data.framePaths(rec.folder);
            tc.verifyNotEmpty(files);
            tc.verifyEqual(ids, sort(ids));
            P = cfardet.data.rangeDopplerPower(cfardet.data.loadFrame(files{1}));
            tc.verifyEqual(size(P), [128 255]);
            tc.verifyTrue(all(P(:) > 0));
            % A few frames have no label file, so look at the first 20: most must have one
            % under the name the reader expects, and it must read as the six columns.
            labelFile = @(k) fullfile(rec.folder, 'text_labels', sprintf('%010d.csv', k));
            first = arrayfun(labelFile, ids(1:min(20, numel(ids))), 'UniformOutput', false);
            have = cellfun(@isfile, first);
            tc.assertGreaterThanOrEqual(sum(have), 10);
            L = cfardet.data.loadLabels(first{find(have, 1)});
            tc.verifyEqual(L.Properties.VariableNames, {'uid', 'cls', 'px', 'py', 'wid', ...
                                                        'len'});
        end

    end
end
