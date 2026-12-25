% dng2tiff reads dng file into matlab as linear RGB.

% Status = raw2dng(rawPath) takes as input a dng image, performs steps 1-4
% of the pipeline from Karaimer & Brown code, and saves a tiff image.
%
% Modified from the toolbox released by Karaimer & Brown:
%
% Karaimer, Hakki Can, and Michael S. Brown. ECCV 2016
% "A software platform for manipulating the camera imaging pipeline."
%
% The mac version of dng_validate was written by Ben Singer from Princeton.
%
% Derya Akkaynak 2019 | deryaa@alum.mit.edu
%
% Optimized by Eythan Haimov under Derya Akkaynak 2026 for Underwater
% Colorimetry course in IUI.


function dng2tiff(dngPath, tiffSavePath,stage)
if nargin < 3
    stage = 4;
end

% Validate and normalize folders
dngPath = char(dngPath);
tiffSavePath = char(tiffSavePath);

if ~isfolder(dngPath)
    error('dng2tiff:noInput', 'Input folder not found: %s', dngPath);
end

if ~isfolder(tiffSavePath)
    [ok, msg] = mkdir(tiffSavePath);
    if ~ok
        error('dng2tiff:noOutput', 'Cannot create %s: %s', tiffSavePath, msg);
    end
end

% Absolute pathing
d = dir(dngPath);
dngPath      = d(1).folder;
d = dir(tiffSavePath);
tiffSavePath = d(1).folder;

% Pathing 
scriptDir = fileparts(mfilename('fullpath'));
saveFolder = fullfile(scriptDir, 'dngOneExeSDK');
exe = fullfile(saveFolder, 'dng_validate.exe');

writeTextFile(saveFolder,'wbAndGainSettings',[1 0 0 0]);%[1 0 0 0]
writeTextFile(saveFolder,'rwSettings',0);
writeTextFile(saveFolder,'stageSettings',stage);
writeTextFile(saveFolder,'cam_settings',0);
writeTextFile(saveFolder,'lastStage',stage);

% Setup
dngFiles = dir(fullfile(dngPath, '*.dng'));
n = numel(dngFiles);

if n == 0
    warning('dng2tiff:noFiles', 'No .dng files in %s', dngPath);
    return
end

inFiles = fullfile(dngPath, {dngFiles.name});
outFiles = fullfile(tiffSavePath, regexprep({dngFiles.name}, '\.dng$', '.tif', 'ignorecase'));
status   = nan(n, 1);
nWorkers = min(n, java.lang.Runtime.getRuntime().availableProcessors());

% Conversion
procs = {};
idx = [];
next = 1;

while next <= n || ~isempty(procs)
    % fill free slots
    while next <= n && numel(procs) < nWorkers
        fprintf('Converting %s\n', dngFiles(next).name);
        procs{end+1} = launchOne(exe, inFiles{next}, outFiles{next}, scriptDir); %#ok<AGROW>
        idx(end+1) = next; 
        next = next + 1;
    end
    % collect finished processes
    done = false(size(procs));
    for j = 1:numel(procs)
        if ~procs{j}.isAlive()
            status(idx(j)) = procs{j}.exitValue();
            done(j) = true;
        end
    end
    procs(done) = [];
    idx(done) = [];
    if ~any(done), pause(0.05); end
end

% Report failures
failed = find(status ~= 0);
for k = failed'
    fprintf(2, 'dng2tiff: failed to convert %s (exit code %d)\n', dngFiles(k).name, status(k));
end
    
end

% Starts one dng_validate conversion and returns without waiting for it
function p = launchOne(exe, inFile, outFile, workDir)
pb = java.lang.ProcessBuilder({exe, '-16', '-3', outFile, inFile});
pb.directory(java.io.File(workDir));
pb.redirectOutput(java.io.File('NUL'));
pb.redirectError(java.io.File('NUL'));
p = pb.start();
end