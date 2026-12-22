function reference(trajectory)
%REFERENCE Plot reference signals and the flight path without running Simulink.
if nargin == 0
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
fig = figure('Name', 'Reference trajectory');
ax = axes('Parent', fig);
plot3(ax, position(:, 1), position(:, 2), -position(:, 3), 'LineWidth', 2);
grid(ax, 'on');
equal_3d_axes(ax);
xlabel(ax, 'x (m)');
ylabel(ax, 'y (m)');
zlabel(ax, 'Altitude (m)');
end
