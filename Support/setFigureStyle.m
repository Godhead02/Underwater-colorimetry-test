function setFigureStyle()
% setFigureStyle  The default look of all the figures in the course.
%
% Called once, in the Setup section of each lab script. From then on, and
% until MATLAB is closed, every new figure opens big enough for its
% titles, labels and legends, on a white background and with readable text.
% Anything a script or a function sets by itself (for example the font size
% of a title) stays as it is.

% Figure size: 1200 x 700 pixels, centered. Smaller on a small screen.
screenSize = get(groot, 'ScreenSize');           % [left bottom width height]
figWidth   = min(1200, 0.85*screenSize(3));
figHeight  = min(700,  0.75*screenSize(4));
figLeft    = (screenSize(3) - figWidth)/2;
figBottom  = (screenSize(4) - figHeight)/2;

try
    set(groot, 'defaultFigurePosition', [figLeft figBottom figWidth figHeight], ...
               'defaultFigureColor',    'w', ...
               'defaultAxesFontSize',   13, ...
               'defaultLineLineWidth',  1.5)
catch err
    % The labs still run without it, the figures just keep MATLAB's own look
    warning('The figure style was not set: %s', err.message)
end
end
