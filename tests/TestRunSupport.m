classdef TestRunSupport < matlab.unittest.TestCase
    %TESTRUNSUPPORT Folders, checkpoint copies and the recordings download
    %(cfardet.paths, cfardet.report.keepCopy and restoreCopies, cfardet.data.fetchRecordings).

    methods (Test)

        function pathsFillTempdirAndHonourOverrides(tc)
            import matlab.unittest.fixtures.EnvironmentVariableFixture
            tc.applyFixture(EnvironmentVariableFixture('CFAR_DATA_ROOT', ''));
            tc.applyFixture(EnvironmentVariableFixture('CFAR_CHECKPOINT_COPIES', ''));
            p = cfardet.paths();
            tc.verifyTrue(startsWith(p.data, fileparts(fullfile(tempdir, 'x'))));
            tc.verifyFalse(contains(p.data, '{'));
            tc.verifyEqual(p.recordings.bytes, 15798165115);
            tc.applyFixture(EnvironmentVariableFixture('CFAR_DATA_ROOT', 'somewhere'));
            tc.applyFixture(EnvironmentVariableFixture('CFAR_CHECKPOINT_COPIES', 'copies'));
            p = cfardet.paths();
            tc.verifyEqual(p.data, 'somewhere');
            tc.verifyEqual(p.checkpoints, 'copies');
        end

        function copiesComeBackAfterTheFilesAreGone(tc)
            import matlab.unittest.fixtures.EnvironmentVariableFixture
            fx = tc.applyFixture(matlab.unittest.fixtures.TemporaryFolderFixture);
            copies = fx.Folder;
            tc.applyFixture(EnvironmentVariableFixture('CFAR_CHECKPOINT_COPIES', copies));
            [~, name] = fileparts(tempname());
            name = ['test_copies_' name];
            local = fullfile(cfardet.repoRoot(), 'run', name);
            mkdir(local);
            tc.addTeardown(@() rmdir(local, 's'));
            fid = fopen(fullfile(local, 'a.txt'), 'w');
            fprintf(fid, 'checkpoint');
            fclose(fid);
            fclose(fopen(fullfile(local, 'empty.txt'), 'w'));
            n = cfardet.report.keepCopy(local);
            tc.verifyEqual(n, 2);
            tc.verifyTrue(isfile(fullfile(copies, 'run', name, 'a.txt')));
            tc.verifyEmpty(dir(fullfile(copies, '**', '*.part')));
            delete(fullfile(local, '*.txt'));
            n = cfardet.report.restoreCopies();
            tc.verifyEqual(n, 1);              % the empty file is not restored
            tc.verifyEqual(fileread(fullfile(local, 'a.txt')), 'checkpoint');
            tc.verifyFalse(isfile(fullfile(local, 'empty.txt')));
            tc.verifyEqual(cfardet.report.restoreCopies(), 0);  % present files are kept
        end

        function noCopiesFolderMeansNoCopies(tc)
            import matlab.unittest.fixtures.EnvironmentVariableFixture
            tc.applyFixture(EnvironmentVariableFixture('CFAR_CHECKPOINT_COPIES', ''));
            p = cfardet.paths();
            if isempty(p.checkpoints)
                tc.verifyEqual(cfardet.report.keepCopy(fullfile(cfardet.repoRoot(), ...
                                                                'README.md')), 0);
            end
        end

        function fetchDownloadsOnceThenFindsTheData(tc)
            [ok, ~] = system(curlCommand());
            tc.assumeEqual(ok, 0, 'needs curl');
            fx = tc.applyFixture(matlab.unittest.fixtures.TemporaryFolderFixture);
            work = fx.Folder;
            src = fullfile(work, 'archive', 'Automotive', '2019_04_09_test');
            mkdir(fullfile(src, 'radar_raw_frame'));
            mkdir(fullfile(src, 'text_labels'));
            adcData = complex(zeros(4, 3, 'single')); %#ok<NASGU>
            save(fullfile(src, 'radar_raw_frame', '000000.mat'), 'adcData');
            save(fullfile(src, 'radar_raw_frame', '000001.mat'), 'adcData');
            fclose(fopen(fullfile(src, 'text_labels', '0000000000.csv'), 'w'));
            zipFile = fullfile(work, 'fake.zip');
            zip(zipFile, 'Automotive', fullfile(work, 'archive'));
            d = dir(zipFile);
            url = fileUrl(zipFile);
            dest = fullfile(work, 'data');
            args = {'url', url, 'file', 'fake.zip', 'bytes', d.bytes, 'recordings', 1, ...
                    'radar_frames', 2};
            [root, info] = cfardet.data.fetchRecordings(dest, args{:});
            tc.verifyEqual(info.action, 'downloaded and unpacked');
            tc.verifyEqual(info.radar_frames, 2);
            tc.verifyEqual(cfardet.data.listRecordings(root), {'2019_04_09_test'});
            [root2, info2] = cfardet.data.fetchRecordings(dest, args{:});
            tc.verifyEqual(info2.action, 'present');
            tc.verifyEqual(root2, root);
            args{6} = d.bytes + 1;
            args = [args, {'tries', 1}];
            tc.verifyError(@() cfardet.data.fetchRecordings(fullfile(work, 'other'), ...
                                                            args{:}), 'cfardet:fetch');
        end

    end
end

function cmd = curlCommand()
    if isunix
        cmd = 'env -u LD_LIBRARY_PATH curl --version';
    else
        cmd = 'curl --version';
    end
end

function url = fileUrl(file)
    file = strrep(file, '\', '/');
    if startsWith(file, '/')
        url = ['file://' file];
    else
        url = ['file:///' file];
    end
end
