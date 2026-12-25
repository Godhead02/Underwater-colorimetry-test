    % June 8, 2023 modified January 22, 2024
% Modified November 2026
% Underwater Colorimetry Course @ IUI Eilat

%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%
%%%                                Lab 1                                %%%
%%%      RAW Image Manipulation Exercises and Basic Image Formation     %%%
%%%                                                                     %%%
%%%     - Exercise 1: Convert RAW images                                %%%
%%%     - Exercise 2: Check sensor linearity                            %%%
%%%     - Exercise 3: Simulate a photo                                  %%%
%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%

% Run the Setup section first, then run one section at a time (Ctrl+Enter).
% Lines marked ">>> EDIT" are the ones you change.

%% Setup
%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%
%%%                              Setup                                  %%%
%%%                      Run this section first                         %%%
%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%
clear; close all; clc;

% Locates the course folder (the folder of this script) and adds the support functions
% if you launch this code from any folder other than the main course's
% repository folder, use the following function instead:
% courseFolder = uigetdir;
courseFolder = fileparts(mfilename('fullpath'));

if isempty(courseFolder) || ~isfolder(fullfile(courseFolder, 'Support'))
    courseFolder = fileparts(matlab.desktop.editor.getActiveFilename);
end
addpath(genpath(fullfile(courseFolder, 'Support')))
setFigureStyle   % all figures open big, with readable text (see Support/setFigureStyle.m)

userFolder = fullfile(courseFolder, 'UserData');
outputFolder = fullfile(courseFolder, 'Outputs', 'Lab1');

disp('Setup complete. Continue to the next section.')

%% Exercise 1
%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%
%%%                              Exercise 1                             %%%
%%%                          Convert RAW images                         %%%
%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%

%% Exercise 1, Part 1 - Convert RAW images to linear images
% Converts every DNG image in UserData/dng (your images and the two samples) to:
%   - a full-size linear .tif in UserData/tiff
%   - a smaller linear .png in UserData/png

% For our scripts, folder paths are set, you can use uigetdir or manually
% edit for setting different paths

dngPath  = fullfile(userFolder, 'dng');
tiffPath = fullfile(userFolder, 'tiff');
pngPath  = fullfile(userFolder, 'png');

% Convert all .dng files to linear .tif files   
dng2tiff(dngPath, tiffPath);

% Convert the .tif to compressed PNGs 
% Use this function instead if you installed the parallel computing toolbox
% to save time:
% tiff2png_par(pngPath, tiffPath);
tiff2png(pngPath, tiffPath);


%% Exercise 1, Part 2 - Compare linear and non-linear images
% Shows your linear image next to the camera's JPG of the same shot.

linearImage = 'group_photo.png';       % >>> EDIT: your converted .png (in UserData/png)
jpgImage    = 'group_photo.JPG';       % >>> EDIT: the camera's JPG (in UserData/jpg)
B = 2;                                 % >>> EDIT: display brightness; Try different values to see which looks best

I_linear     = imread(fullfile(userFolder, 'png', linearImage));
I_Not_linear = imread(fullfile(userFolder, 'jpg', jpgImage));

% Display the two images next to each other.
% Linear images look dark: both are multiplied by B for display only (never save brightened values)
montage({B*I_linear, B*I_Not_linear})
ex1image = print(gcf, '-RGBImage'); 


%% Exercise 2
%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%
%%%                              Exercise 2                             %%%
%%%                        Check sensor linearity                       %%%
%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%

%% Exercise 2, Step 1 - Load a linear image with a color chart
imageFolder = 'png';           % >>> EDIT: 'png' for your linear image, 'jpg' for the camera's JPG
imageName   = 'group_photo.png';     % >>> EDIT: your image with a color chart (or NikonImage.png / CanonImage.png)

I = im2double(imread(fullfile(courseFolder, 'UserData', imageFolder, imageName)));

B = 2;       % Edit to your liking; display only
figure; imshow(I*B)
title('Linear image', 'fontsize', 20)  % >>> EDIT: change to 'Non-linear image' for the JPG


%% Exercise 2, Step 2 - Load the color chart data
% This example is given for a Macbeth ColorChecker. 
% If you use a different chart, swap the dataset accordingly
chartFolder = fullfile(courseFolder, 'CourseData', 'ColorCharts'); 
load(fullfile(chartFolder, 'MacbethColorCheckerData.mat'))

% Location of grey patches in Macbeth ColorChecker:
neutralPatches = [4 1; 4 2; 4 3; 4 4; 4 5; 4 6];

% Y value of grey patches of a Macbeth ColorChecker:
neutralTarget  = [89.57 57.76 35.15 19.44 9.08 3.43]./100;

% Modify these to work for your color chart, if different
% than a Macbeth ColorChecker.


%% Exercise 2, Step 3 - Mark the patches
% 1. Click the 4 corners of the chart, starting from the top left corner, clockwise.
% 2. Click the center of each patch, row by row, left to right.
% Backspace or right-click undoes the last click. The display is brightened (3).
masks = clickChartMask(I, colors, 3, 0.25);   % 3 = display brightness only; 0.25 = averaging window size

% The masks are saved to UserData/masks_struct.mat
save(fullfile(courseFolder, 'UserData', 'masks_struct.mat'), 'masks');


%% Exercise 2, Step 4 - Plot RGB vs. Y of the gray patches
% If the sensor is linear, each channel lies on a straight line.
% getPatchValues averages the pixels inside the mask of
% each gray patch, separately for R, G and B. (quick self check: why?)
neutralValues = getPatchValues(I, masks, neutralPatches, colors);   % 3 x 6: R, G, B of each gray patch

figure;
plot(neutralTarget, neutralValues(1,:), 'or', 'LineWidth', 2)
hold on;
plot(neutralTarget, neutralValues(2,:), 'og', 'LineWidth', 2)
plot(neutralTarget, neutralValues(3,:), 'ob', 'LineWidth', 2)
title('Camera sensor linearity check')
xlabel('Y values')
ylabel('RGB values')
legend('Red channel', 'Green channel', 'Blue channel', Location='northwest')
ex2image = print(gcf, '-RGBImage');

%% Exercise 2, Step 5 - Save the figure
% Saved to Outputs, named after image file format
save_path_ex2  = fullfile(outputFolder, sprintf('Ex2_Linearity_figure_%s.png', imageFolder));
imwrite(ex2image, save_path_ex2);
fprintf('Figure saved to %s\n', save_path_ex2);


%% Exercise 3
%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%
%%%                             Exercise 3                              %%%
%%%                        Simulating a Photo                           %%%
%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%


%% Exercise 3, Part 1 - Simulate a Macbeth ColorChecker
%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%
%   In this part we simulate the ColorChecker as "photographed" by one    %
%   camera under one light, before and after white balancing.             %
%   Run it for all four camera/illuminant combinations.                   %
%                                                                         %
%   Use the function importdata to read the csv files.                    %
%                                                                         %
%   The importdata function will create a struct with fields:             %
%     - data                                                              %
%     - textdata                                                          %
%     - rowheaders                                                        %
%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%


%% Step 1 - Choose the scenario %%
%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%
% Start with Nikon under D65. Then change these two lines and rerun the
% exercise for the other three combinations.
cameraFile       = 'Nikon_D90_estimated.csv';         % >>> EDIT: 'Nikon_D90_estimated.csv' or 'Canon_1Ds-Mk-II_estimated.csv'
Illuminant_index = 1;                                 % >>> EDIT: 1 = D65 (daylight), 2 = A (incandescent)

%% Step 2 - Load the reflectances %%
%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%
% The data will be 25 x 81, where 1st row is wavelength (in nm) and
% rows 2-25 are the 24 patches of the ColorChecker.
refl = importdata(fullfile(courseFolder, 'CourseData', 'ColorCharts', 'MacbethColorCheckerReflectances.csv'));

% Inspect the data — pay attention that the wavelength range is 380:5:780.
% This command will print out the wavelength range so you can confirm.
refl.data(1,:)


%% Step 3 - Load the relevant camera's curves %%
%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%
% The camera is chosen by cameraFile above. Column 1 is wavelength and
% columns 2-4 are the R, G and B sensitivities.
cam = importdata(fullfile(courseFolder, 'CourseData', 'Cameras', cameraFile));

% Again, inspect the wavelength range, this dataset is 400:10:700.
% This command will print out the wavelength range:
cam.data(:,1)


%% Step 4 - Load the light data %%
%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%
% Load illuminant D65 as Illuminant_D65 (daylight-like spectrum)
Illuminant_D65 = importdata(fullfile(courseFolder, 'CourseData', 'Illuminants', 'illuminant-D65.csv'));

% Inspect the wavelength range. This dataset is 300:5:830 nm.
Illuminant_D65.data(:,1)

% Load illuminant A as Illuminant_A (incandescent, tungsten-like spectrum)
Illuminant_A = importdata(fullfile(courseFolder, 'CourseData', 'Illuminants', 'illuminant-A.csv'));


%% Step 5 - Interpolating wavelength to 400:10:700 %%
%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%
% Why interpolate? Each dataset reports different wavelength samples.
% To multiply spectra element-wise, everything must share the same
% wavelength grid. We choose 400:10:700 because it matches the cameras.
WL = 400:10:700;
refl_spectra      = (interp1(refl.data(1,:)', refl.data(2:end,:)', WL))';

% Interpolate values for light
light_spectra_D65 = interp1(Illuminant_D65.data(:,1), Illuminant_D65.data(:,2), WL);
light_spectra_A   = interp1(Illuminant_A.data(:,1), Illuminant_A.data(:,2), WL);

%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%
% Both illuminants D-65 and A: %
%    - Row 1 = D65             %
%    - Row 2 = A               %
%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%
light_spectra     = [light_spectra_D65; light_spectra_A];


%% Step 6 - Calculate radiance for the ColorChecker %%
%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%
% This calculation is for a given illuminant and a given camera!!!        %
% getradiance (a course function) computes the radiance of each patch     %
% (reflectance x light), then the camera's response to it: for each       %
% channel, radiance x sensitivity summed over wavelength.                 %
% The result is a 24 x 3 matrix of raw RGB values, one triplet per patch. %
%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%
rgb = getradiance(refl_spectra, light_spectra(Illuminant_index,:), cam.data(:,2:end));


%% Step 7 - White balancing %%
%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%
% Select an achromatic (gray) patch with which to white balance.
% Let's pick the 23rd patch (Neutral 3.5, 9% reflectance), but experiment
% with different gray patches!
wbpatch = rgb(23,:);

% Perform simple white balancing by scaling each channel so the chosen
% gray patch maps to 9% reflectance. If you pick another patch, replace
% 0.09 with that patch's reflectance. Experiment with other patches to
% see how the white balance pivot affects the overall look.
rgb_wb  = 0.09*rgb./repmat(wbpatch, [size(rgb,1), 1]);


%% Step 8 - Visualize the resulting colors %%
%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%
% Illuminant names, used in the figure title
illuminantNames = {'D65', 'A'};

% visualizeColorChecker (a course function) arranges the 24 RGB triplets as
% an image of the chart.
% mat2gray stretches the raw RGB to [0,1] for display. The white balanced
% values are already scaled, so they are shown as they are.
mcc    = visualizeColorChecker(mat2gray(rgb));
mcc_wb = visualizeColorChecker(rgb_wb);

% Display the chart before (left) and after (right) white balancing
figure;
tiledlayout(1, 2, 'TileSpacing', 'loose', 'Padding', 'compact');

% Color chart under the chosen illuminant
nexttile
imshow(mcc)
title(['Color chart under illuminant ' illuminantNames{Illuminant_index}], 'FontSize', 15)

% White balanced image of the color chart
nexttile
imshow(mcc_wb)
title('White balanced image of the color chart', 'FontSize', 15)

% Capture the figure as an image so it can be saved or reused later
ex3image = print(gcf, '-RGBImage');

%% Exercise 3, Part 2 - Save the figure
% Saved to Outputs, named after the camera and light, e.g. Macbeth_Nikon_D65.png
cameraName = strtok(cameraFile, '_');
save_path_ex3  = fullfile(outputFolder, sprintf('Ex3_Macbeth_%s_%s.png', cameraName, illuminantNames{Illuminant_index}));
imwrite(ex3image, save_path_ex3);
fprintf('Figure saved to %s\n', save_path_ex3);
