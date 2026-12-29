function plot_flight_path(parent, reference, actual, buildingBounds)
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

% Share coordinate limits across views and leave room around nearly straight paths.
points = [reference; actual; buildingMin; buildingMax];
points = points(all(isfinite(points), 2), :);
limits = repmat([-5; 5], 1, 3);
if ~isempty(points)
    lower = min(points, [], 1);
    upper = max(points, [], 1);
    center = (lower + upper) / 2;
    halfSpan = max(0.56 * (upper - lower), 5);
    limits = [center - halfSpan; center + halfSpan];
end

layout = tiledlayout(parent, 2, 2, 'TileSpacing', 'loose', 'Padding', 'compact');
views = [1 2; 1 3; 2 3];
titles = {'Plan view', 'X–altitude view', 'Y–altitude view'};
labels = {'x (m)', 'y (m)', 'Altitude (m)'};

axesByView = gobjects(1, 3);
axesByView(1) = nexttile(layout, 1, [1 2]);
axesByView(2) = nexttile(layout, 3);
axesByView(3) = nexttile(layout, 4);
for i = 1:size(views, 1)
    ax = axesByView(i);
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
            '-', 'Color', [0.80 0.28 0.07], 'LineWidth', 4, 'DisplayName', 'Actual');
    end
    referenceLine = plot(ax, reference(:, horizontal), reference(:, vertical), ...
        '--', 'Color', [0.05 0.23 0.46], 'LineWidth', 2.5, 'DisplayName', 'Reference');
    hold(ax, 'off');

    ax.Color = 'white';
    ax.XColor = [0.18 0.18 0.18];
    ax.YColor = ax.XColor;
    ax.FontSize = 13;
    ax.TickDir = 'out';
    ax.GridColor = [0.25 0.25 0.25];
    ax.GridAlpha = 0.15;
    grid(ax, 'on');
    box(ax, 'off');
    % Let each projection fill its tile, including routes with nearly constant x or y.
    xlim(ax, limits(:, horizontal).');
    ylim(ax, limits(:, vertical).');
    xlabel(ax, labels{horizontal});
    ylabel(ax, labels{vertical});
    title(ax, titles{i}, 'Color', ax.XColor);

    if i == 1
        legendEntries = gobjects(1, 1 + ~isempty(actual) + ~isempty(buildingBounds));
        legendEntries(1) = referenceLine;
        if ~isempty(actual)
            legendEntries(2) = actualLine;
        end
        if ~isempty(buildingBounds)
            buildingLine.DisplayName = 'Building';
            if size(buildingBounds, 1) > 1
                buildingLine.DisplayName = 'Buildings';
            end
            legendEntries(end) = buildingLine;
        end
        key = legend(ax, legendEntries, 'Box', 'off', 'TextColor', ax.XColor, ...
            'FontSize', 13, 'Orientation', 'horizontal');
        key.Layout.Tile = 'north';
    end
end
end
