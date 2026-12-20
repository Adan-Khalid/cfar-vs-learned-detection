# Data

Two kinds of data are used. Neither goes into git.

## 1. Simulated scenes (made by the code)

Every simulated scene (noise, clutter, targets) is drawn from a fixed seed in `config/` by `src/+cfardet`, so nothing has to be downloaded and every number can be made again. Trained networks go to `models/` and run state to `run/` (both git-ignored).

## 2. Measured radar recordings (University of Washington, TI AWR1843)

"Raw ADC Data of 77GHz MMWave radar for Automotive Object Detection", Gao, Luo, Xing, Roy, Liu, IEEE DataPort, 2022, doi [10.21227/xm40-jx59](https://doi.org/10.21227/xm40-jx59), licence CC BY 4.0. Facts and checks: [docs/DATA_CARD.md](../docs/DATA_CARD.md).

### Getting them

The run fetches them itself:

```matlab
run_all('full', download=true)          % fetches the recordings when a step first needs them
cfardet.data.fetchRecordings()          % or fetch them on their own
```

`cfardet.data.fetchRecordings` downloads `Automotive.zip` (15,798,165,115 bytes) from the Google Drive link given in the dataset's tools repository, https://github.com/Xiangyu-Gao/Raw_ADC_radar_dataset_for_automotive_object_detection, into the data folder, checks the exact size, and reads the archive's table of contents to check that it lists 22 recordings and 19,754 radar frames (the list is saved as `Automotive.zip.contents.json`). A second call finds the archive in place and returns at once; a download cut short is resumed.

Google Drive limits how often a shared file can be downloaded. When that limit is used up, the link serves a small "quota exceeded" web page instead of the archive. `fetchRecordings` checks that the file starts like a zip archive, deletes such a page and stops with the message "quota exceeded ... try again later". The limit usually resets within a day; run the same command again then.

The archive is never unpacked as a whole. Each step that reads the recordings unpacks one recording at a time, only its `radar_raw_frame` and `text_labels` folders (about 1 GB), into `.unpacked/` in the data folder, and deletes it before the next one (`cfardet.data.openRecording` and `closeRecording`). The disk then holds about 17 GB at most: the archive and one recording. This needs the `unzip` program, which MATLAB Online and Linux have.

The data folder is `data_root` in [config/paths.json](../config/paths.json): `{tempdir}/radar_data` by default, which suits MATLAB Online, where `tempdir` has the room and is emptied each time MATLAB Online closes. To use a copy you already have, set the environment variable `CFAR_DATA_ROOT` to the folder that holds the recording folders (or a folder above it), for example `setenv('CFAR_DATA_ROOT', 'D:\radar\Automotive')` in MATLAB.

### Layout

Inside the archive:

```text
Automotive/
  2019_04_09_bms1000/
    radar_raw_frame/000000.mat ... (variable adcData, 128 x 255 x 4 x 2, complex)
    text_labels/0000000000.csv ... (uid, class, px, py, wid, len)
    images_0/                      (camera images, not used and never unpacked)
  2019_04_09_cms1000/
  ...
```

In the data folder while a step runs:

```text
<data_root>/
  Automotive.zip
  Automotive.zip.contents.json       (recordings and frame counts, from the archive)
  .unpacked/
    2019_04_09_bms1000.complete      (this recording is fully unpacked)
    Automotive/2019_04_09_bms1000/   (radar_raw_frame and text_labels of one recording)
```

A local copy named by `CFAR_DATA_ROOT` has the archive's layout, unpacked: one folder per recording, each with `radar_raw_frame/` and `text_labels/`.

The recordings of 2019-04-09 and 2019-04-30 are used for every choice, and those of 2019-05-09 and 2019-05-29 once, for the final scores (`config/recordings.json`).
