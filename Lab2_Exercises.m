% June 8, 2023 modified January 22, 2024
% Modified December 2026
% Underwater Colorimetry Course @ IUI Eilat

%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%
%%%                                Lab 2                                %%%
%%%                     Basic Colorimetry Exercises                     %%%
%%%                                                                     %%%
%%%     - Exercise 1: Quantitative color comparison                     %%%
%%%     - Exercise 2: Camera RGB to XYZ transformation                  %%%
%%%     - Exercise 3: White point coordinates                           %%%
%%%     - Exercise 4: XYZ to sRGB transformation                        %%%
%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%

% Run the Setup section first, then run one section at a time (Ctrl+Enter).
% Lines marked ">>> EDIT" are the ones you change.
% Lines marked ">>> ADD" are where you add the code for your third camera.

%% Setup
%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%
%%%                                Setup                                %%%
%%%                        Run this section first                       %%%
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

outputFolder = fullfile(courseFolder, 'Outputs', 'Lab2');

disp('Setup complete. Continue to the next section.')

%% Exercise 1
%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%
%%%                              Exercise 1                             %%%
%%%                    Quantitative color comparison                    %%%
%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%

%% Exercise 1, Step 1 - Load the data
illuminantFile = 'illuminant-A.csv';   % >>> EDIT: 'illuminant-D65.csv' (daylight) or 'illuminant-A.csv' (incandescent)

% Reflectances of the Macbeth ColorChecker: 1st row is wavelength (in nm)
% and rows 2-25 are the 24 patches.
refl  = importdata(fullfile(courseFolder, 'CourseData', 'ColorCharts', 'MacbethColorCheckerReflectances.csv'));

% Camera sensitivities of the Nikon and the Canon. Column 1 is wavelength
% and columns 2-4 are the R, G and B sensitivities.
nikon = importdata(fullfile(courseFolder, 'CourseData', 'Cameras', 'Nikon_D90_estimated.csv'));
canon = importdata(fullfile(courseFolder, 'CourseData', 'Cameras', 'Canon_1Ds-Mk-II_estimated.csv'));

% >>> ADD: load the sensitivities of your third camera

% Light data
light = importdata(fullfile(courseFolder, 'CourseData', 'Illuminants', illuminantFile));


%% Exercise 1, Step 2 - Interpolating wavelength to 400:10:700
% Everything must share the wavelength grid of the cameras.
WL = 400:10:700;
refl_spectra  = (interp1(refl.data(1,:)', refl.data(2:end,:)', WL))';
light_spectra = interp1(light.data(:,1), light.data(:,2), WL);


%% Exercise 1, Step 3 - Calculate the RGB values
% As in Lab 1, getradiance (a course function) gives a 24 x 3 matrix of raw
% RGB values for each camera, one triplet per patch.
rgb_nikon = getradiance(refl_spectra, light_spectra, nikon.data(:,2:end));
rgb_canon = getradiance(refl_spectra, light_spectra, canon.data(:,2:end));

% >>> ADD: get the RGB values of the third camera you added


%% Exercise 1, Step 4 - Plot the RGB values of each patch
% This plot includes only the Nikon and the Canon.
figure;

% Red channel
subplot(3,1,1)
plot(rgb_nikon(:,1), 'o')
hold on
plot(rgb_canon(:,1), '*')
title('R channel')
legend('Nikon data', 'Canon data')
xlabel('Patch #')
ylabel('Intensity')

% Green channel
subplot(3,1,2)
plot(rgb_nikon(:,2), 'o')
hold on
plot(rgb_canon(:,2), '*')
title('G channel')
legend('Nikon data', 'Canon data')
xlabel('Patch #')
ylabel('Intensity')

% Blue channel
subplot(3,1,3)
plot(rgb_nikon(:,3), 'o')
hold on
plot(rgb_canon(:,3), '*')
title('B channel')
legend('Nikon data', 'Canon data')
xlabel('Patch #')
ylabel('Intensity')

sgtitle('Camera RGB values of each patch')

% >>> ADD: add the third camera to each subplot, with a different marker.
% Don't forget to add it to the legends!

ex1image = print(gcf, '-RGBImage');

%% Exercise 1, Step 5 - Save the figure
% Saved to Outputs, named after the light
illuminantName = erase(illuminantFile, {'illuminant-', '.csv'});
save_path_ex1  = fullfile(outputFolder, sprintf('Ex1_RGB_comparison_%s.png', illuminantName));
imwrite(ex1image, save_path_ex1);
fprintf('Figure saved to %s\n', save_path_ex1);


%% Exercise 2
%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%
%%%                              Exercise 2                             %%%
%%%                   Camera RGB to XYZ transformation                  %%%
%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%

%% Exercise 2, Step 1 - Load the standard observer curves
stdobs = importdata(fullfile(courseFolder, 'CourseData', 'StandardObserver', 'CIEStandardObserver.csv'));

% Interpolate data to wavelength range
stdobs_spectra = interp1(stdobs(:,1), stdobs(:,2:4), WL);


%% Exercise 2, Step 2 - Get the XYZ values
% XYZ values of the 24 patches
XYZ = getradiance(refl_spectra, light_spectra, stdobs_spectra);

% In this case we assume the reflectance is a perfect white
XYZ_light = getradiance(ones(1,numel(WL)), light_spectra, stdobs_spectra);
xy_light  = XYZ_light./sum(XYZ_light,2);

% Recall that we also want the XYZ to be white balanced.
XYZ_wb = XYZ./XYZ_light;


%% Exercise 2, Step 3 - Camera space RGB to XYZ transformation
%%%%%%%%%
% Canon %
%%%%%%%%%
% Select an achromatic (gray) patch with which to white balance.
% Let's pick the 23rd patch (9% reflectance), but experiment with
% different patches!
wbpatch = rgb_canon(23,:);

% Perform simple white balancing for rgb. If you pick another patch,
% replace 0.09 with that patch's reflectance.
rgb_wb_canon = 0.09*rgb_canon./repmat(wbpatch, [size(rgb_canon,1), 1]);

% Derive the 3x3 transform, and use it to get XYZ from the camera's RGB
T_canon         = XYZ_wb'*pinv(rgb_wb_canon)';
xyz_image_canon = (T_canon*rgb_wb_canon')';

% Obtain the xy coordinates
xy_image_canon = xyz_image_canon./sum(xyz_image_canon,2);

%%%%%%%%%
% Nikon %
%%%%%%%%%
% Select an achromatic (gray) patch with which to white balance.
wbpatch = rgb_nikon(23,:);

% Perform simple white balancing for rgb
rgb_wb_nikon = 0.09*rgb_nikon./repmat(wbpatch, [size(rgb_nikon,1), 1]);

% Derive the 3x3 transform, and use it to get XYZ from the camera's RGB
T_nikon         = XYZ_wb'*pinv(rgb_wb_nikon)';
xyz_image_nikon = (T_nikon*rgb_wb_nikon')';

% Obtain the xy coordinates
xy_image_nikon = xyz_image_nikon./sum(xyz_image_nikon,2);

% >>> ADD: the same calculation for the third camera


%% Exercise 2, Step 4 - Plot the chromaticity diagram
% In this plot the Nikon and the Canon are included.
% Hold this figure open, as it will be used in the next exercise
% plotChromaticity (a MATLAB function) draws the CIE chromaticity diagram.

figure
plotChromaticity
hold on
plot(xy_image_nikon(:,1), xy_image_nikon(:,2), 'go', 'linewidth', 4, 'MarkerSize', 10)
plot(xy_image_canon(:,1), xy_image_canon(:,2), 'bs', 'linewidth', 2, 'MarkerSize', 10)
formatFigure
title('Canon and Nikon Chromaticity plot', 'FontSize', 20, 'FontWeight', 'bold')   % >>> EDIT: add the third camera to the title

% >>> ADD: add the third camera to the plot, with a different color or marker

ex2image = print(gcf, '-RGBImage');

%% Exercise 2, Step 5 - Save the figure
% Saved to Outputs, named after the light
save_path_ex2  = fullfile(outputFolder, sprintf('Ex2_Chromaticity_%s.png', illuminantName));
imwrite(ex2image, save_path_ex2);
fprintf('Figure saved to %s\n', save_path_ex2);


%% Exercise 3
%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%
%%%                              Exercise 3                             %%%
%%%                       White point coordinates                       %%%
%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%

%% Exercise 3, Step 1 - Plot the white point
% We are plotting the white point (xy_light, from Exercise 2) on top of the
% chromaticity diagram we drew in Exercise 2. Keep that figure open!
% Remember to add your selected camera's name to the legend
hold on
plot(xy_light(:,1), xy_light(:,2), 'k^', 'markersize', 10, 'linewidth', 3)
legend({'', 'Nikon', 'Canon', 'White point'}, ...   % >>> EDIT: add the third camera to the legend
       'FontSize', 15, 'Location', 'southeast', 'Box', 'on')
ex3image = print(gcf, '-RGBImage');

%% Exercise 3, Step 2 - Save the figure
% Saved to Outputs, named after the light used
save_path_ex3  = fullfile(outputFolder, sprintf('Ex3_White_point_%s.png', illuminantName));
imwrite(ex3image, save_path_ex3);
fprintf('Figure saved to %s\n', save_path_ex3);


%% Exercise 4
%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%
%%%                              Exercise 4                             %%%
%%%                      XYZ to sRGB transformation                     %%%
%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%

%% Exercise 4, Step 1 - XYZ to sRGB transformation
% xyz2rgb calculates sRGB from the camera's XYZ
sRGB_canon = xyz2rgb(xyz_image_canon);
sRGB_nikon = xyz2rgb(xyz_image_nikon);

% >>> ADD: the xyz2rgb() transformation for the XYZ values of the third camera


%% Exercise 4, Step 2 - Show the simulated color charts
figure

% Color chart as "photographed" by the Nikon
nexttile;
imshow(visualizeColorChecker(sRGB_nikon));
title('Nikon Color Checker', 'FontSize', 14, 'Color', 'k');

% Color chart as "photographed" by the Canon
nexttile;
imshow(visualizeColorChecker(sRGB_canon));
title('Canon Color Checker', 'FontSize', 14, 'Color', 'k');

% >>> ADD: don't forget to simulate the third camera!

ex4image_charts = print(gcf, '-RGBImage');


%% Exercise 4, Step 3 - Plot the sRGB values of each patch
% As in Exercise 1.
figure

% Red channel
subplot(3,1,1)
plot(sRGB_nikon(:,1), 'o')
hold on
plot(sRGB_canon(:,1), '*')
title('R channel')
legend('Nikon data', 'Canon data')
xlabel('Patch #')
ylabel('Intensity')

% Green channel
subplot(3,1,2)
plot(sRGB_nikon(:,2), 'o')
hold on
plot(sRGB_canon(:,2), '*')
title('G channel')
legend('Nikon data', 'Canon data')
xlabel('Patch #')
ylabel('Intensity')

% Blue channel
subplot(3,1,3)
plot(sRGB_nikon(:,3), 'o')
hold on
plot(sRGB_canon(:,3), '*')
title('B channel')
legend('Nikon data', 'Canon data')
xlabel('Patch #')
ylabel('Intensity')

sgtitle('sRGB values of each patch (after the XYZ transformation)')

% >>> ADD: add the third camera to each subplot, with a different marker.
% Don't forget to add it to the legends!

ex4image_plot = print(gcf, '-RGBImage');

%% Exercise 4, Step 4 - Save the figures
% Saved to Outputs, named after the light
save_path_ex4_charts = fullfile(outputFolder, sprintf('Ex4_sRGB_charts_%s.png', illuminantName));
save_path_ex4_plot   = fullfile(outputFolder, sprintf('Ex4_sRGB_comparison_%s.png', illuminantName));
imwrite(ex4image_charts, save_path_ex4_charts);
imwrite(ex4image_plot, save_path_ex4_plot);
fprintf('Figures saved to %s\n', outputFolder);
