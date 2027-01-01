function pathFigure = reference(trajectory, buildingBounds, lesSettings)
%REFERENCE Plot reference signals and the flight path without running Simulink.
% Supply one [xmin xmax ymin ymax hmin hmax] row per building in meters,
% or [] to hide the building footprints.
% Supply les_wind_config(dataset) for another wind dataset, or [] to hide wind.
if nargin < 2
    buildingBounds = [];
end
if nargin < 3
    lesSettings = default_les_settings(buildingBounds);
end
if nargin < 2
    buildingBounds = lesSettings.buildingBounds;
end
if nargin == 0 || isempty(trajectory)
    projectRoot = fileparts(fileparts(mfilename('fullpath')));
    addpath(fullfile(projectRoot, 'trajectory'), fullfile(projectRoot, 'config'));
    if isempty(lesSettings)
        trajectory = generate_ref_trajectory();
    else
        routeSettings = reference_trajectory_config(lesSettings.windDataset);
        trajectory = generate_ref_trajectory(routeSettings);
    end
end

signals = {'position', 'velocity', 'acceleration', 'yaw', 'rates'};
labels = {'Position (m)', 'Velocity (m/s)', 'Acceleration (m/s^2)', ...
    'Yaw (rad)', 'Body rates (rad/s)'};
legends = {{'x', 'y', 'z'}, {'v_x', 'v_y', 'v_z'}, {'a_x', 'a_y', 'a_z'}, ...
    {'\psi'}, {'p', 'q', 'r'}};

pathFigure = figure('Name', 'Reference trajectory', 'Color', 'white', ...
    'Units', 'pixels', 'Position', [60, 60, 1180, 800]);
tabs = uitabgroup(pathFigure);
pathTab = uitab(tabs, 'Title', 'Flight path');
signalsTab = uitab(tabs, 'Title', 'Reference signals');
layout = tiledlayout(signalsTab, 3, 2);
for i = 1:numel(signals)
    ax = nexttile(layout);
    [time, values] = signal_samples(trajectory.(signals{i}), []);
    if i <= 3
        % The simulation stores vertical translation with positive z down.
        values(:, 3) = -values(:, 3);
    end
    plot(ax, time, values);
    grid(ax, 'on');
    ylabel(ax, labels{i});
    legend(ax, legends{i}, 'Location', 'best');
end
xlabel(layout, 'Time (s)');

[~, position] = signal_samples(trajectory.position, []);
position(:, 3) = -position(:, 3);
plot_flight_path(pathTab, position, zeros(0, 3), buildingBounds, lesSettings);
end
