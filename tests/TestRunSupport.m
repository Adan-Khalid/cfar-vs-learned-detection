classdef TestRunSupport < matlab.unittest.TestCase
    %TESTRUNSUPPORT Folders, checkpoint copies and the recordings archive
    %(cfardet.paths, cfardet.report.keepCopy and restoreCopies, cfardet.data.fetchRecordings,
    %source, listRecordings, openRecording and closeRecording).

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

        function fetchListsTheArchiveAndUnpacksOneRecording(tc)
            [ok, ~] = cfardet.data.shell('curl --version');
            tc.assumeEqual(ok, 0, 'needs curl');
            [ok, ~] = cfardet.data.shell('unzip -v');
            tc.assumeEqual(ok, 0, 'needs unzip');
            fx = tc.applyFixture(matlab.unittest.fixtures.TemporaryFolderFixture);
            work = fx.Folder;
            top = fullfile(work, 'archive', 'Automotive');
            fakeRecording(fullfile(top, '2019_04_09_a'), 2, true);
            fakeRecording(fullfile(top, '2019_05_09_b'), 1, false);
            zipFile = fullfile(work, 'fake.zip');
            zip(zipFile, 'Automotive', fullfile(work, 'archive'));
            d = dir(zipFile);
            dest = fullfile(work, 'data');
            args = {'url', fileUrl(zipFile), 'file', 'fake.zip', 'bytes', d.bytes, ...
                    'recordings', 2, 'radar_frames', 3};
            [s, info] = cfardet.data.fetchRecordings(dest, args{:});
            tc.verifyEqual(info.action, 'downloaded');
            tc.verifyEqual(info.radar_frames, 3);
            tc.verifyEqual(s.kind, 'archive');
            [names, days] = cfardet.data.listRecordings(s);
            tc.verifyEqual(names, {'2019_04_09_a', '2019_05_09_b'});
            tc.verifyEqual(days, {'2019-04-09', '2019-05-09'});

            % one recording on disk at a time, without the camera images
            a = cfardet.data.openRecording('2019_04_09_a', s);
            tc.verifyTrue(a.temporary);
            tc.verifyNumElements(cfardet.data.framePaths(a.folder), 2);
            tc.verifyTrue(isfile(fullfile(a.folder, 'text_labels', '0000000000.csv')));
            tc.verifyFalse(isfolder(fullfile(a.folder, 'images_0')));
            b = cfardet.data.openRecording('2019_05_09_b', s);
            tc.verifyFalse(isfolder(a.folder));
            tc.verifyNumElements(cfardet.data.framePaths(b.folder), 1);
            cfardet.data.closeRecording(b);
            tc.verifyFalse(isfolder(b.folder));

            [~, info2] = cfardet.data.fetchRecordings(dest, args{:});
            tc.verifyEqual(info2.action, 'present');
            args{6} = d.bytes + 1;
            args = [args, {'tries', 1}];
            tc.verifyError(@() cfardet.data.fetchRecordings(fullfile(work, 'other'), ...
                                                            args{:}), 'cfardet:fetch');
        end

        function quotaPageIsDeletedWithAClearReason(tc)
            % A download link out of quota serves a small web page with HTTP 200. The
            % fetch must say so and delete it, and must also delete such a page left from
            % an earlier run before resuming, or the archive would be appended to it.
            [ok, ~] = cfardet.data.shell('curl --version');
            tc.assumeEqual(ok, 0, 'needs curl');
            [ok, ~] = cfardet.data.shell('unzip -v');
            tc.assumeEqual(ok, 0, 'needs unzip');
            fx = tc.applyFixture(matlab.unittest.fixtures.TemporaryFolderFixture);
            page = ['<!DOCTYPE html><html><head><title>Quota exceeded</title></head>' ...
                    '<body>Too many users have downloaded this file recently.</body></html>'];
            pageFile = fullfile(fx.Folder, 'page.html');
            writeFile(pageFile, page);
            dest = fullfile(fx.Folder, 'data');
            args = {'url', fileUrl(pageFile), 'file', 'fake.zip', 'bytes', 1e6, ...
                    'recordings', 1, 'radar_frames', 1, 'tries', 2};
            err = [];
            try
                cfardet.data.fetchRecordings(dest, args{:});
            catch err
            end
            tc.assertNotEmpty(err);
            tc.verifyEqual(err.identifier, 'cfardet:fetch');
            tc.verifySubstring(err.message, 'quota');
            tc.verifyFalse(isfile(fullfile(dest, 'fake.zip')));

            % a page left from an earlier run is deleted before the real archive comes
            top = fullfile(fx.Folder, 'archive', 'Automotive');
            fakeRecording(fullfile(top, '2019_04_09_a'), 1, true);
            zipFile = fullfile(fx.Folder, 'real.zip');
            zip(zipFile, 'Automotive', fullfile(fx.Folder, 'archive'));
            d = dir(zipFile);
            writeFile(fullfile(dest, 'fake.zip'), page);
            args = {'url', fileUrl(zipFile), 'file', 'fake.zip', 'bytes', d.bytes, ...
                    'recordings', 1, 'radar_frames', 1, 'tries', 2};
            [s, info] = cfardet.data.fetchRecordings(dest, args{:});
            tc.verifyEqual(info.action, 'downloaded');
            tc.verifyEqual(s.kind, 'archive');
            fid = fopen(fullfile(dest, 'fake.zip'), 'r');
            first = fread(fid, 4, '*uint8').';
            fclose(fid);
            tc.verifyEqual(first, uint8([80 75 3 4]));
        end

        function unpackedFoldersAreUsedAsTheyAre(tc)
            fx = tc.applyFixture(matlab.unittest.fixtures.TemporaryFolderFixture);
            root = fullfile(fx.Folder, 'Automotive');
            fakeRecording(fullfile(root, '2019_04_30_c'), 1, false);
            s = cfardet.data.source(fx.Folder);
            tc.verifyEqual(s.kind, 'folders');
            tc.verifyEqual(cfardet.data.listRecordings(s), {'2019_04_30_c'});
            r = cfardet.data.openRecording('2019_04_30_c', s);
            tc.verifyFalse(r.temporary);
            cfardet.data.closeRecording(r);
            tc.verifyTrue(isfolder(r.folder));
        end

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

function writeFile(file, txt)
    fid = fopen(file, 'w');
    fprintf(fid, '%s', txt);
    fclose(fid);
end

function fakeRecording(folder, nFrames, withImages)
    mkdir(fullfile(folder, 'radar_raw_frame'));
    mkdir(fullfile(folder, 'text_labels'));
    adcData = complex(zeros(4, 3, 'single')); %#ok<NASGU>
    for k = 1:nFrames
        save(fullfile(folder, 'radar_raw_frame', sprintf('%06d.mat', k - 1)), 'adcData');
    end
    fclose(fopen(fullfile(folder, 'text_labels', '0000000000.csv'), 'w'));
    if withImages
        mkdir(fullfile(folder, 'images_0'));
        fclose(fopen(fullfile(folder, 'images_0', '0000000000.jpg'), 'w'));
    end
end
