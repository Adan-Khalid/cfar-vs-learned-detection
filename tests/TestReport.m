classdef TestReport < matlab.unittest.TestCase
    %TESTREPORT Settings, output folders, checksums and GIF writing (+cfardet, +cfardet/+report).

    methods (TestClassSetup)

        function addRepository(~)
            addpath(fileparts(fileparts(mfilename('fullpath'))));
        end

    end

    methods (Test)

        function settingsListsAreRows(tc)
            s = cfardet.settings('detectors');
            tc.verifyEqual(s.methods, {'ca', 'go', 'so', 'os'});
            tc.verifyEqual(s.two_d.guard, [2 2]);
            tc.verifyEqual(s.two_d.edge, {'truncate', 'wrap'});
            c = cfardet.settings('clutter');
            tc.verifyEqual(size(c.tail_cases), [1 6]);
        end

        function fingerprintFollowsContent(tc)
            fx = tc.applyFixture(matlab.unittest.fixtures.TemporaryFolderFixture);
            folder = fx.Folder;
            f = fullfile(folder, 'a.txt');
            writelines("first", f);
            h1 = cfardet.report.fingerprint({f}, 'quick');
            tc.verifyEqual(h1, cfardet.report.fingerprint({f}, 'quick'));
            tc.verifyNotEqual(h1, cfardet.report.fingerprint({f}, 'full'));
            writelines("second", f);
            tc.verifyNotEqual(h1, cfardet.report.fingerprint({f}, 'quick'));
            tc.verifyEqual(numel(h1), 8);
        end

        function gifKeepsEveryFrame(tc)
            fx = tc.applyFixture(matlab.unittest.fixtures.TemporaryFolderFixture);
            folder = fx.Folder;
            file = fullfile(folder, 'test.gif');
            frames = cell(1, 3);
            colours = uint8([200 30 30; 30 200 30; 30 30 200]);
            for i = 1:3
                frames{i} = repmat(reshape(colours(i, :), 1, 1, 3), 40, 60);
                frames{i}(:, 1:10, :) = 255;   % two colours per frame
            end
            cfardet.report.writeGif(frames, file, 0.5);
            info = imfinfo(file);
            tc.verifyEqual(numel(info), 3);
            tc.verifyEqual(double([info(1).Width info(1).Height]), [60 40]);  % uint16 in R2026b
        end

        function checkTableSumsUp(tc)
            fx = tc.applyFixture(matlab.unittest.fixtures.TemporaryFolderFixture);
            folder = fx.Folder;
            rows = {'first', true, 1.5, 'dB', 'rule one'; 'second', false, 2, '', 'rule two'};
            r = cfardet.report.checkTable(rows, fullfile(folder, 'checks.csv'));
            tc.verifyEqual(r.status, 'FAIL');
            tc.verifyEqual(r.value, 1.5);
            tc.verifySubstring(r.reason, 'second');
            T = readtable(fullfile(folder, 'checks.csv'), 'TextType', 'string');
            tc.verifyEqual(T.status, ["PASS"; "FAIL"]);
        end

        function thousandsSeparators(tc)
            tc.verifyEqual(cfardet.report.thousands(0), '0');
            tc.verifyEqual(cfardet.report.thousands(999), '999');
            tc.verifyEqual(cfardet.report.thousands(9457), '9,457');
            tc.verifyEqual(cfardet.report.thousands(1e6), '1,000,000');
            tc.verifyEqual(cfardet.report.thousands(10000128), '10,000,128');
            tc.verifyEqual(cfardet.report.thousands(-1234), '-1,234');
        end

    end
end
