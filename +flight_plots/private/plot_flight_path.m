function fig = plot_flight_path(reference, actual, buildingBounds)
%PLOT_FLIGHT_PATH Draw three orthographic projections with positive altitude up.
if isempty(buildingBounds)
    buildingBounds = zeros(0, 6);
end
validateattributes(buildingBounds, {'numeric'}, {'real', 'finite', '2d', 'ncols', 6});
buildingMin = buildingBounds(:, 1:2:end);
buildingMax = buildingBounds(:, 2:2:end);
if any(buildingMin >= buildingMax, 'all')
    error('FlightSim:InvalidBuildingBounds', ...
        'Each building minimum must be smaller than its corresponding maximum.');
end

% Share the limits for each spatial coordinate across all views.
points = [reference; actual; buildingMin; buildingMax];
points = points(all(isfinite(points), 2), :);
limits = repmat([-1; 1], 1, 3);
if ~isempty(points)
    lower = min(points, [], 1);
    upper = max(points, [], 1);
    span = upper - lower;
    padding = max(0.05 * span, 0.5);
    limits = [lower - padding; upper + padding];
end

fig = figure('Name', 'Flight path', 'Color', 'white', ...
    'Units', 'centimeters', 'Position', [2, 2, 20, 13]);
layout = tiledlayout(fig, 2, 2, 'TileSpacing', 'compact', 'Padding', 'compact');
views = [1 2; 1 3; 2 3];
tiles = [1, 3, 4];
titles = {'(a) Plan view', '(b) X–altitude view', '(c) Y–altitude view'};
labels = {'x (m)', 'y (m)', 'Altitude (m)'};

for i = 1:size(views, 1)
    ax = nexttile(layout, tiles(i));
    horizontal = views(i, 1);
    vertical = views(i, 2);
    hold(ax, 'on');
    for b = 1:size(buildingBounds, 1)
        x = [buildingMin(b, horizontal), buildingMax(b, horizontal)];
        y = [buildingMin(b, vertical), buildingMax(b, vertical)];
        buildingLine = patch(ax, x([1 2 2 1]), y([1 1 2 2]), ...
            [0.83 0.83 0.83], 'EdgeColor', [0.48 0.48 0.48]);
    end

    if ~isempty(actual)
        actualLine = plot(ax, actual(:, horizontal), actual(:, vertical), ...
            '-', 'Color', [0.78 0.29 0.07], 'LineWidth', 2, 'DisplayName', 'Actual');
    end
    referenceLine = plot(ax, reference(:, horizontal), reference(:, vertical), ...
        '--', 'Color', [0.05 0.27 0.52], 'LineWidth', 1.4, 'DisplayName', 'Reference');
    hold(ax, 'off');

    ax.Color = 'white';
    ax.XColor = [0.18 0.18 0.18];
    ax.YColor = ax.XColor;
    ax.FontSize = 9;
    ax.GridColor = [0.25 0.25 0.25];
    ax.GridAlpha = 0.15;
    grid(ax, 'on');
    box(ax, 'on');
    daspect(ax, [1 1 1]);
    xlim(ax, limits(:, horizontal).');
    ylim(ax, limits(:, vertical).');
    xlabel(ax, labels{horizontal});
    ylabel(ax, labels{vertical});
    title(ax, titles{i}, 'Color', ax.XColor, 'FontWeight', 'normal');

    if i == 1
        legendEntries = gobjects(1, 1 + ~isempty(actual) + ~isempty(buildingBounds));
        legendEntries(1) = referenceLine;
        if ~isempty(actual)
            legendEntries(2) = actualLine;
        end
        if ~isempty(buildingBounds)
            buildingLine.DisplayName = 'Building';
            legendEntries(end) = buildingLine;
        end
        key = legend(ax, legendEntries, 'Box', 'off', 'TextColor', ax.XColor);
        key.Layout.Tile = 2;
    end
end
end
