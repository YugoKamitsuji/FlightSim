function pathFigure = reference(trajectory, buildingBounds)
%REFERENCE Plot reference signals and the flight path without running Simulink.
% Override the default building with bounds [xmin xmax ymin ymax hmin hmax]
% in meters, or supply [] to hide it.
if nargin < 2
    buildingBounds = default_building_bounds();
end
if nargin == 0 || isempty(trajectory)
    projectRoot = fileparts(fileparts(mfilename('fullpath')));
    addpath(fullfile(projectRoot, 'trajectory'));
    trajectory = generate_ref_trajectory();
end

signals = {'position', 'velocity', 'acceleration', 'yaw', 'rates'};
labels = {'Position (m)', 'Velocity (m/s)', 'Acceleration (m/s^2)', ...
    'Yaw (rad)', 'Body rates (rad/s)'};
legends = {{'x', 'y', 'z'}, {'v_x', 'v_y', 'v_z'}, {'a_x', 'a_y', 'a_z'}, ...
    {'\psi'}, {'p', 'q', 'r'}};

fig = figure('Name', 'Reference signals');
layout = tiledlayout(fig, 3, 2);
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
pathFigure = plot_flight_path(position, zeros(0, 3), buildingBounds);
end
