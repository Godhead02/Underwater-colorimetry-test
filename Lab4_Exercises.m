% January 12, 2025
% Modified December 2026
% Underwater Colorimetry Course @ IUI Eilat

%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%
%%%                                Lab 4                                %%%
%%%                 Underwater Image Formation Exercises                %%%
%%%                                                                     %%%
%%% - Exercise 1: Simulating a DGK color chart underwater               %%%
%%% - Exercise 2: Direct signal (Dc) and Backscatter (Bc)               %%%
%%% - Exercise 3: Optical comparison of different water types (Jerlov)  %%%
%%% - Exercise 4: RGB values (Ic) as a function of viewing distance (z) %%%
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

outputFolder = fullfile(courseFolder, 'Outputs', 'Lab4');

% Loading the data used in all of the exercises

% Wavelength range: 400-700[nm]
WL = 400:10:700;

% Loading reflectances of DGK color chart (18 patches)
load(fullfile(courseFolder, 'CourseData', 'ColorCharts', 'DGKColorChart.mat'))
Refl_spectra_DGK = importdata(fullfile(courseFolder, 'CourseData', 'ColorCharts', 'DGKcolorchart_reflectances.csv'));

% Loading the b, Kd and c coefficients of the 8 Jerlov water types
% (one column for each water type)
Jerlov_b  = importdata(fullfile(courseFolder, 'CourseData', 'WaterTypes', 'Jerlov_b.csv'));
Jerlov_Kd = importdata(fullfile(courseFolder, 'CourseData', 'WaterTypes', 'Jerlov_Kd.csv'));
Jerlov_c  = importdata(fullfile(courseFolder, 'CourseData', 'WaterTypes', 'Jerlov_c.csv'));

% Loading camera spectral sensitivities
Cannon_Sc = importdata(fullfile(courseFolder, 'CourseData', 'Cameras', 'Canon_1Ds-Mk-II_measured.csv'));

% Loading light spectrum, and interpolating it to the wavelength range
light_D65         = importdata(fullfile(courseFolder, 'CourseData', 'Illuminants', 'illuminant-D65.csv'));
light_spectra_D65 = interp1(light_D65.data(:,1), light_D65.data(:,2), WL);

disp('Setup complete. Continue to the next section.')


%% Exercise 1
%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%
%%%                              Exercise 1                             %%%
%%%               Simulating a DGK color chart underwater               %%%
%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%

%% Exercise 1, Step 1 - Choose the scenario
% Start with these values. Then change these three lines and rerun the
% exercise for your other combinations.
Water_Type = 3;     % >>> EDIT: Jerlov water type: 1 is the clearest, 8 is the most turbid
Depth      = 15;    % >>> EDIT: vertical depth D: color chart depth below the sea surface (meters)
Distance   = 10;    % >>> EDIT: viewing distance z: distance between the observer and color chart (meters)


%% Exercise 1, Step 2 - Simulate the color chart
% Coefficients of the chosen water type
Kd = Jerlov_Kd(:,Water_Type);
c  = Jerlov_c(:,Water_Type);
b  = Jerlov_b(:,Water_Type);

% Scaling: a "white patch" reference at the surface (D = 0 and z = 0).
% Dividing by it normalizes the brightness of the simulated values.
RGB_scale = get_UW_radiance(Refl_spectra_DGK.data(:,2:end)', light_spectra_D65, Kd, 0, c, 0, b, Cannon_Sc.data(:,2:end));
white_scaling_value = RGB_scale(3,:);

% Simulating RGB values given water type and viewing geometry.
% get_UW_radiance calculates the image formation model
% from the lab instructions, in its matrix form: the direct signal (Dc),
% the backscatter (Bc) and their sum, the underwater image (Ic).
% Ic and Dc are 18 x 3, one RGB triplet per patch. Bc is 1 x 3, the same
% for all patches.
[Ic, Dc, Bc] = get_UW_radiance(Refl_spectra_DGK.data(:,2:end)', light_spectra_D65, Kd, Depth, c, Distance, b, Cannon_Sc.data(:,2:end));

% The same, at the surface (no depth, no viewing distance)
[IcRef, DcRef, BcRef] = get_UW_radiance(Refl_spectra_DGK.data(:,2:end)', light_spectra_D65, Kd, 0, c, 0, b, Cannon_Sc.data(:,2:end));

% Scaling the simulated RGB values
Ic_scaled    = Ic./white_scaling_value;
IcRef_scaled = IcRef./white_scaling_value;


%% Exercise 1, Step 3 - Reference image at the surface
% visualizeDGK arranges the 18 RGB triplets as an image
% of the chart. mat2gray stretches the values to [0,1] for display.
figure;
imshow(visualizeDGK(mat2gray(IcRef_scaled)), 'InitialMagnification', 'fit')   % 'fit' keeps the figure big, so the title is not cut off
formattedTitle = sprintf('Simulated reference image of DGK color chart');
title(formattedTitle, 'FontSize', 18);
subtitleText = sprintf('Depth and viewing distance are equal to zero');
text(0.5, -0.05, subtitleText, 'Units', 'normalized', 'HorizontalAlignment', 'center', 'FontSize', 20);
ex1image_reference = print(gcf, '-RGBImage');


%% Exercise 1, Step 4 - Underwater image
figure;
imshow(visualizeDGK(mat2gray(Ic_scaled)), 'InitialMagnification', 'fit')
formattedTitle = sprintf('Simulated image of DGK color chart at depth %d[m] viewed from distance %d[m] away', Depth, Distance);
title(formattedTitle, 'FontSize', 18);
subtitleText = sprintf('Water type is: Jerlov %d', Water_Type);
text(0.5, -0.05, subtitleText, 'Units', 'normalized', 'HorizontalAlignment', 'center', 'FontSize', 20);
ex1image_underwater = print(gcf, '-RGBImage');


%% Exercise 1, Step 5 - Plot Kd and c
figure;
set(gcf, 'Color', 'w');

% Kd vs. wavelength
subplot(1, 2, 1)
plot(WL, Kd, 'o--', 'LineWidth', 2)

xlabel('$\mathrm{\lambda\ [nm]}$', 'Interpreter', 'latex', 'FontSize', 18)
ylabel('$\mathrm{Attenuation\ [m^{-1}]}$', 'Interpreter', 'latex', 'FontSize', 18)
title({'$\mathrm{Diffuse\ downwelling\ attenuation}$', '$\mathrm{coefficient\ -\ } K_d(\lambda)$'}, ...
      'Interpreter', 'latex', 'FontSize', 20)
set(gca, 'Color', 'w');

% c vs. wavelength
subplot(1, 2, 2)
plot(WL, c, 'o--', 'LineWidth', 2)

xlabel('$\mathrm{\lambda [nm]}$', 'Interpreter', 'latex', 'FontSize', 18)
ylabel('$\mathrm{Attenuation\ [m^{-1}]}$', 'Interpreter', 'latex', 'FontSize', 18)
title({'$\mathrm{Beam\ attenuation}$', '$\mathrm{coefficient\ -\ } c(\lambda)$'}, ...
      'Interpreter', 'latex', 'FontSize', 20)
set(gca, 'Color', 'w');
ex1image_coefficients = print(gcf, '-RGBImage');


%% Exercise 1, Step 6 - Save the figures
% Saved to Outputs, named after the scenario
scenario = sprintf('Jerlov%d_D%g_z%g', Water_Type, Depth, Distance);
imwrite(ex1image_reference, fullfile(outputFolder, 'Ex1_Reference.png'));
imwrite(ex1image_underwater, fullfile(outputFolder, sprintf('Ex1_Underwater_%s.png', scenario)));
imwrite(ex1image_coefficients, fullfile(outputFolder, sprintf('Ex1_Kd_c_Jerlov%d.png', Water_Type)));
fprintf('Figures saved to %s\n', outputFolder);


%% Exercise 2
%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%
%%%                              Exercise 2                             %%%
%%%               Direct signal (Dc) and Backscatter (Bc)               %%%
%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%

%% Exercise 2, Step 1 - Show Ic, Dc and the reference
% This step uses the results of Exercise 1: choose the scenario there and
% rerun Exercise 1 first.
figure;
figurePosition = get(gcf, 'Position');
Dc_scaled = Dc./white_scaling_value;
montage({visualizeDGK(mat2gray(Ic_scaled)), ...
    visualizeDGK(mat2gray(Dc_scaled)), ...
    visualizeDGK(mat2gray(IcRef_scaled))}, ...
    'Size', [3 1])
set(gcf, 'Position', figurePosition)   % montage shrinks the figure: this restores its size, so the text is not cut off

formattedTitle = '$\mathrm{Top\ to\ Bottom:}\ I_c,\ D_c,\ \mathrm{Reference}$';
title(formattedTitle, 'Interpreter', 'latex', 'FontSize', 15);

subtitleText = sprintf('Water type is: Jerlov %d, Depth = %d[m], Viewing distance = %d[m]', Water_Type, Depth, Distance);
text(0.5, -0.04, subtitleText, 'Units', 'normalized', 'HorizontalAlignment', 'center', 'FontSize', 15);
ex2image = print(gcf, '-RGBImage');

%% Exercise 2, Step 2 - Save the figure
% Saved to Outputs, named after the scenario
save_path_ex2  = fullfile(outputFolder, sprintf('Ex2_Ic_Dc_Jerlov%d_D%g_z%g.png', Water_Type, Depth, Distance));
imwrite(ex2image, save_path_ex2);
fprintf('Figure saved to %s\n', save_path_ex2);


%% Exercise 3
%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%
%%%                              Exercise 3                             %%%
%%%         Optical comparison of different water types (Jerlov)        %%%
%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%

%% Exercise 3, Step 1 - Choose the viewing geometry
% The same depth and distance are used for all 8 water types.
CompDepth    = 5;   % >>> EDIT: depth of the color chart (meters)
CompDistance = 2;   % >>> EDIT: viewing distance (meters)


%% Exercise 3, Step 2 - Simulate the color chart in the 8 water types
% Cell arrays to store the 8 images of the total signal (Ic) and of the
% direct signal (Dc)
Ic_array = cell(1, 8);
Dc_array = cell(1, 8);

for i = 1:8
    Water_Type = i;

    % Extract water type parameters
    Kd = Jerlov_Kd(:, Water_Type);
    c  = Jerlov_c(:, Water_Type);
    b  = Jerlov_b(:, Water_Type);

    % Compute the underwater radiance
    [Ic, Dc, Bc] = get_UW_radiance(Refl_spectra_DGK.data(:, 2:end)', ...
        light_spectra_D65, Kd, CompDepth, c, CompDistance, ...
        b, Cannon_Sc.data(:, 2:end));

    % Normalize the radiance values
    Ic_scaled = Ic./ white_scaling_value;
    Dc_scaled = Dc./ white_scaling_value;

    % Visualize and store the resulting image in the array
    Ic_array{i} = visualizeDGK(mat2gray(Ic_scaled));
    Dc_array{i} = visualizeDGK(mat2gray(Dc_scaled));
end

% Convert the cell array to a 4D array for montage
Ic_montage = cat(4, Ic_array{:});
Dc_montage = cat(4, Dc_array{:});


%% Exercise 3, Step 3 - Display the total signal Ic
figure;
montage(Ic_montage, 'Size', [2 4]);
title('Comparison of $I_c$ in 8 optically different water types from Jerlov''s dataset', ...
    'Interpreter', 'latex', 'FontSize', 15);
text(0.5, -0.05, 'Up left - clearest waters ; Bottom right - most turbid waters', ...
    'Units', 'normalized', 'HorizontalAlignment', 'center', 'FontSize', 15)
ex3image_Ic = print(gcf, '-RGBImage');


%% Exercise 3, Step 4 - Display the direct signal Dc
figure;
montage(Dc_montage, 'Size', [2 4]);
title('Comparison of $D_c$ in 8 optically different water types from Jerlov''s dataset', ...
    'Interpreter', 'latex', 'FontSize', 15);
text(0.5, -0.05, 'Up left - clearest waters ; Bottom right - most turbid waters', ...
    'Units', 'normalized', 'HorizontalAlignment', 'center', 'FontSize', 15)
ex3image_Dc = print(gcf, '-RGBImage');


%% Exercise 3, Step 5 - Save the figures
% Saved to Outputs, named after the viewing geometry
geometry = sprintf('D%g_z%g', CompDepth, CompDistance);
imwrite(ex3image_Ic, fullfile(outputFolder, sprintf('Ex3_Ic_%s.png', geometry)));
imwrite(ex3image_Dc, fullfile(outputFolder, sprintf('Ex3_Dc_%s.png', geometry)));
fprintf('Figures saved to %s\n', outputFolder);


%% Exercise 4
%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%
%%%                              Exercise 4                             %%%
%%%        RGB values (Ic) as a function of viewing distance (z)        %%%
%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%

%% Exercise 4, Step 1 - Choose the scenario
Water_Type = 2;   % >>> EDIT: Jerlov water type: 1 is the clearest, 8 is the most turbid
Depth      = 5;   % >>> EDIT: color chart depth below the sea surface (meters)
patch      = 3;   % >>> EDIT: patch of the DGK chart to track (1-18); 1 is the white patch, 3 is a gray


%% Exercise 4, Step 2 - Plot Dc, Bc and Ic vs. viewing distance
% The loop sweeps the viewing distance z from 0 to 50 m.
Kd = Jerlov_Kd(:, Water_Type);
c  = Jerlov_c(:, Water_Type);
b  = Jerlov_b(:, Water_Type);

figure;
set(gcf, 'Color', 'w');
for z = 0:50
    [Ic, Dc, Bc] = get_UW_radiance(Refl_spectra_DGK.data(:, 2:end)', light_spectra_D65, Kd, Depth, c, z, b, Cannon_Sc.data(:, 2:end));

    %%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%
    %%% Subplot for Red Channel %%%
    %%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%
    subplot(3, 1, 1)

    plot(z, Dc(patch, 1), 'xk', 'LineWidth', 2)
    hold on;
    plot(z, Bc(1, 1), '.m', 'MarkerSize', 12)
    plot(z, Ic(patch, 1), 'or', 'LineWidth', 2)
    legend('$\mathrm{D_c}$', '$\mathrm{B_c}$', '$\mathrm{I_c}$', ...
           'Interpreter', 'latex', 'Location', 'best', 'FontSize', 14)
    xlabel('$\mathrm{Viewing\ distance\ z\ [m]}$', 'Interpreter', 'latex', 'FontSize', 14)
    ylabel('$\mathrm{Pixel\ Intensity}$', 'Interpreter', 'latex', 'FontSize', 14)
    title('$\mathrm{I_c,\ D_c,\ and\ B_c\ -\ Red\ channel\ as\ function\ of\ viewing\ distance\ (z)}$', ...
          'Interpreter', 'latex', 'FontSize', 16)
    set(gca, 'Color', 'w');

    %%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%
    %%% Subplot for Green Channel %%%
    %%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%
    subplot(3, 1, 2)

    plot(z, Dc(patch, 2), 'xk', 'LineWidth', 2)
    hold on;
    plot(z, Bc(1, 2), '.m', 'MarkerSize', 12)
    plot(z, Ic(patch, 2), 'og', 'LineWidth', 2)
    legend('$\mathrm{D_c}$', '$\mathrm{B_c}$', '$\mathrm{I_c}$', ...
           'Interpreter', 'latex', 'Location', 'best', 'FontSize', 14)
    xlabel('$\mathrm{Viewing\ distance\ z\ [m]}$', 'Interpreter', 'latex', 'FontSize', 14)
    ylabel('$\mathrm{Pixel\ Intensity}$', 'Interpreter', 'latex', 'FontSize', 14)
    title('$\mathrm{I_c,\ D_c,\ and\ B_c\ -\ Green\ channel\ as\ function\ of\ viewing\ distance\ (z)}$', ...
          'Interpreter', 'latex', 'FontSize', 16)
    set(gca, 'Color', 'w');

    %%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%
    %%% Subplot for Blue Channel %%%
    %%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%
    subplot(3, 1, 3)

    plot(z, Dc(patch, 3), 'xk', 'LineWidth', 2)
    hold on;
    plot(z, Bc(1, 3), '.m', 'MarkerSize', 12)
    plot(z, Ic(patch, 3), 'ob', 'LineWidth', 2)
    legend('$\mathrm{D_c}$', '$\mathrm{B_c}$', '$\mathrm{I_c}$', ...
           'Interpreter', 'latex', 'Location', 'best', 'FontSize', 14)
    xlabel('$\mathrm{Viewing\ distance\ z\ [m]}$', 'Interpreter', 'latex', 'FontSize', 14)
    ylabel('$\mathrm{Pixel\ Intensity}$', 'Interpreter', 'latex', 'FontSize', 14)
    title('$\mathrm{I_c,\ D_c,\ and\ B_c\ -\ Blue\ channel\ as\ function\ of\ viewing\ distance\ (z)}$', ...
          'Interpreter', 'latex', 'FontSize', 16)
    set(gca, 'Color', 'w');
end
ex4image = print(gcf, '-RGBImage');

%% Exercise 4, Step 3 - Save the figure
% Saved to Outputs, named after the scenario
save_path_ex4  = fullfile(outputFolder, sprintf('Ex4_RGB_vs_distance_Jerlov%d_D%g_patch%d.png', Water_Type, Depth, patch));
imwrite(ex4image, save_path_ex4);
fprintf('Figure saved to %s\n', save_path_ex4);
