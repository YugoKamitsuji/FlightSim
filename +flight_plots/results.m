function pathFigure = results(simOut, buildingBounds, lesSettings)
%RESULTS Plot logged simulation signals from a Simulink.SimulationOutput.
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
pathFigure = gobjects(0);
names = {'Pos', 'Vel', 'Angles', 'Omega', 'Torques', 'Rpms', 'Rpms_fixed', 'Wind'};
channelCounts = [6, 6, 3, 3, 3, 4, 4, 3];
available = who(simOut);
arrayTime = [];
if ismember('tout', available)
    arrayTime = simOut.get('tout');
end

logs = struct();
missing = {};
for i = 1:numel(names)
    name = names{i};
    [time, values] = read_log(simOut, available, name, arrayTime);
    if strcmp(name, 'Rpms') && isempty(time)
        [time, values] = read_log(simOut, available, 'Rpms_raw', arrayTime);
    end
    if ~isempty(time) && size(values, 2) == channelCounts(i)
        logs.(name) = struct('time', time, 'values', values);
    else
        missing{end + 1} = name;
    end
end

if ~isempty(missing)
    warning('FlightSim:MissingPlotLogs', ...
        'Skipping missing or unaligned simulation logs: %s.', strjoin(missing, ', '));
end
if isempty(fieldnames(logs))
    return
end

fig = figure('Name', 'Simulation results', 'Color', 'white', ...
    'Units', 'pixels', 'Position', [60, 60, 1180, 800]);
tabs = uitabgroup(fig);

if isfield(logs, 'Pos')
    logs.Pos.values(:, [3, 6]) = -logs.Pos.values(:, [3, 6]);
    pathTab = uitab(tabs, 'Title', 'Flight path');
    plot_flight_path(pathTab, logs.Pos.values(:, 1:3), ...
        logs.Pos.values(:, 4:6), buildingBounds, lesSettings);
    pathFigure = fig;
    compare_components(tabs, logs.Pos, 'Position tracking', {'x (m)', 'y (m)', 'z (m)'});
end
if isfield(logs, 'Vel')
    logs.Vel.values(:, [3, 6]) = -logs.Vel.values(:, [3, 6]);
    compare_components(tabs, logs.Vel, 'Velocity tracking', {'v_x (m/s)', 'v_y (m/s)', 'v_z (m/s)'});
end

plot_attitude(tabs, logs);
plot_rotor_speed(tabs, logs);

if isfield(logs, 'Wind')
    logs.Wind.values(:, 3) = -logs.Wind.values(:, 3);
    plot_wind(tabs, logs.Wind);
end
end

function [time, values] = read_log(simOut, available, name, arrayTime)
time = [];
values = [];
if ismember(name, available)
    [time, values] = signal_samples(simOut.get(name), arrayTime);
end
end

function compare_components(tabs, log, name, labels)
tab = uitab(tabs, 'Title', name);
layout = tiledlayout(tab, 3, 1);
for i = 1:3
    ax = nexttile(layout);
    plot(ax, log.time, log.values(:, i), '--b', log.time, log.values(:, i+3), 'r');
    ylabel(ax, labels{i});
    grid(ax, 'on');
    if i == 1
        legend(ax, 'Reference', 'Actual', 'Location', 'best');
    end
end
xlabel(layout, 'Time (s)');
end

function plot_attitude(tabs, logs)
names = {'Angles', 'Omega', 'Torques'};
available = isfield(logs, names);
if ~any(available)
    return
end

labels = {'Angles (deg)', 'Body rates (rad/s)', 'Torque (N m)'};
legends = {{'\psi', '\theta', '\phi'}, {'p', 'q', 'r'}, {'\tau_x', '\tau_y', '\tau_z'}};
tab = uitab(tabs, 'Title', 'Attitude and torque');
layout = tiledlayout(tab, nnz(available), 1);
for i = find(available)
    ax = nexttile(layout);
    log = logs.(names{i});
    plot(ax, log.time, log.values);
    ylabel(ax, labels{i});
    legend(ax, legends{i}, 'Location', 'best');
    grid(ax, 'on');
end
xlabel(layout, 'Time (s)');
end

function plot_rotor_speed(tabs, logs)
names = {'Rpms', 'Rpms_fixed'};
available = isfield(logs, names);
if ~any(available)
    return
end

tab = uitab(tabs, 'Title', 'Rotor speeds');
ax = axes('Parent', tab);
hold(ax, 'on');
styles = {'--', '-'};
legendText = {'Before correction', 'After correction'};
for i = find(available)
    log = logs.(names{i});
    ax.ColorOrderIndex = 1;
    lines = plot(ax, log.time, log.values * 60/(2*pi), styles{i});
    for rotor = 1:numel(lines)
        lines(rotor).DisplayName = sprintf('%s %d', legendText{i}, rotor);
    end
end
hold(ax, 'off');
grid(ax, 'on');
xlabel(ax, 'Time (s)');
ylabel(ax, 'Rotor speed (rpm)');
legend(ax, 'Location', 'best');
end

function plot_wind(tabs, log)
tab = uitab(tabs, 'Title', 'Wind');
layout = tiledlayout(tab, 2, 1);
ax = nexttile(layout);
plot(ax, log.time, log.values);
grid(ax, 'on');
ylabel(ax, 'Wind speed (m/s)');
legend(ax, 'w_x', 'w_y', 'w_z', 'Location', 'best');

horizontalSpeed = hypot(log.values(:, 1), log.values(:, 2));
nonzero = horizontalSpeed > 0;
ratio = nan(size(horizontalSpeed));
ratio(nonzero) = log.values(nonzero, 3) ./ horizontalSpeed(nonzero);
ax = nexttile(layout);
plot(ax, log.time, ratio);
grid(ax, 'on');
ylabel(ax, '$w_z / \sqrt{w_x^2 + w_y^2}$', 'Interpreter', 'latex');
xlabel(layout, 'Time (s)');
end
