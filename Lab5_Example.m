% January 2026
% Modified December 2026
% Underwater Colorimetry Course @ IUI Eilat

%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%
%%%                                Lab 5                                %%%
%%%       Estimating Kd from an Underwater Light Profile - Example      %%%
%%%                                                                     %%%
%%%     - Step 1: Load a light cast                                     %%%
%%%     - Step 2: Filter the light profile                              %%%
%%%     - Step 3: Estimate Kd                                           %%%
%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%

% Run the Setup section first, then run one section at a time (Ctrl+Enter).
% Lines marked ">>> EDIT" are the ones you change.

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

disp('Setup complete. Continue to the next section.')


%% Step 1 - Load a light cast
% Each cast holds the depth, the roll and pitch of the two sensors, and the
% downwelling irradiance at the surface (Ed0) and at depth (Edz), at 19
% wavelengths.
castFile = 'UWC_morning_cruise_CAST_003_260115_090944_URC.csv';   % >>> EDIT: the light cast to use

Sample_Dataset = importdata(fullfile(courseFolder, 'CourseData', 'LightCasts', castFile));

% Wavelength range in which Kd is estimated
wl = 400:10:700;


%% Step 2 - Filter the light profile
% LightFiltrFunc (a course function) keeps only the samples in which both
% sensors were tilted less than Deg_filter, and gives ln(Ed0/Edz) for each
% depth and wavelength.
depth_start_for_eval = 1;    % >>> EDIT: first depth to use (meters)
depth_end_for_eval   = 80;   % >>> EDIT: last depth to use (meters)
Deg_filter           = 5;    % >>> EDIT: largest roll and pitch allowed (degrees)

[filtered_depth, filtered_Light_profile] = LightFiltrFunc(Sample_Dataset.data, depth_start_for_eval, depth_end_for_eval, Deg_filter);

% Plot the light profile: one curve for each wavelength
plot_uw_light_profile(filtered_Light_profile, filtered_depth)


%% Step 3 - Estimate Kd
% Estimate_Kd (a course function) fits a polynomial to the light profile of
% each wavelength, and takes its slope at the chosen depth as Kd. Kd is
% estimated at the 19 wavelengths of the sensor, and interpolated to wl.
close all; clc;

depth_for_evaluating_Kd = 5;    % >>> EDIT: depth at which Kd is estimated (meters)
poly_deg                = 18;   % >>> EDIT: degree of the fitted polynomial

Kd_from_COPS = Estimate_Kd(filtered_Light_profile, filtered_depth, depth_for_evaluating_Kd, wl, poly_deg);

% Kd at every depth, shown as a depth-wavelength surface
KdVz(filtered_Light_profile, filtered_depth, wl, poly_deg);
