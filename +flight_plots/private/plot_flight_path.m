function plot_flight_path(parent, reference, actual, buildingBounds, lesSettings)
%PLOT_FLIGHT_PATH Overlay flight projections on planes of the mean LES flow.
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

% Use the cruise altitude for the plan view and route midpoints for side views.
validReference = reference(all(isfinite(reference), 2), :);
fixedCoordinates = [0, 0, 0];
headingAxis = 1;
if ~isempty(validReference)
    lower = min(validReference, [], 1);
    upper = max(validReference, [], 1);
    fixedCoordinates = [(lower(1:2) + upper(1:2))/2, upper(3)];
    [~, headingAxis] = max(upper(1:2) - lower(1:2));
end

% Keep the coordinate limits consistent across views.
points = [reference; actual; buildingMin; buildingMax];
points = points(all(isfinite(points), 2), :);
limits = repmat([-5; 5], 1, 3);
if ~isempty(points)
    lower = min(points, [], 1);
    upper = max(points, [], 1);
    center = (lower + upper) / 2;
    halfSpan = max(0.55 * (upper - lower), 5);
    limits = [center - halfSpan; center + halfSpan];
end

views = [1 2; 1 3; 2 3];
components = [3 - headingAxis, 3, 3];
slices = mean_wind_slices(lesSettings, views, fixedCoordinates, components);
componentLimits = ones(1, 3);
for component = unique(components)
    speeds = [slices(components == component).speed];
    if ~isempty(speeds)
        componentLimits(component) = max(0.1, max(abs(speeds), [], 'all'));
    end
end

layout = tiledlayout(parent, 2, 2, 'TileSpacing', 'loose', 'Padding', 'compact');
axesByView = [nexttile(layout, 1, [2 1]), nexttile(layout, 2), nexttile(layout, 4)];
coordinateNames = {'x', 'y', 'z'};
for i = 1:size(views, 1)
    ax = axesByView(i);
    horizontal = views(i, 1);
    vertical = views(i, 2);
    normal = 6 - horizontal - vertical;
    plane = fixedCoordinates(normal);
    ax.Color = [0.86 0.89 0.91];
    ax.FontSize = 12;
    ax.TickDir = 'out';
    ax.Layer = 'top';
    ax.SortMethod = 'childorder';
    hold(ax, 'on');

    slice = slices(i);
    if ~isempty(slice.speed)
        speed = slice.speed;
        surface(ax, slice.horizontal, slice.vertical, zeros(size(speed)), speed, ...
            'FaceColor', 'interp', 'EdgeColor', 'none', 'HandleVisibility', 'off');
        colormap(ax, turbo(256));
        clim(ax, componentLimits(components(i)) * [-1, 1]);
        scale = colorbar(ax, 'northoutside');
        scale.Label.String = sprintf('Mean w_{%s} (m/s)', coordinateNames{components(i)});
        scale.TickDirection = 'out';
    end

    buildingsInPlane = find(plane >= buildingMin(:, normal) & plane <= buildingMax(:, normal));
    for b = buildingsInPlane.'
        x = [buildingMin(b, horizontal), buildingMax(b, horizontal)];
        y = [buildingMin(b, vertical), buildingMax(b, vertical)];
        buildingLine = patch(ax, x([1 2 2 1]), y([1 1 2 2]), ...
            [0.48 0.48 0.48], 'EdgeColor', [0.32 0.32 0.32], 'DisplayName', 'Building');
    end

    plot(ax, reference(:, horizontal), reference(:, vertical), ...
        'Color', [0.25 0.25 0.25], 'LineWidth', 3.4, 'HandleVisibility', 'off');
    referenceLine = plot(ax, reference(:, horizontal), reference(:, vertical), ...
        'w-', 'LineWidth', 2.4, 'DisplayName', 'Reference');
    if ~isempty(actual)
        actualLine = plot(ax, actual(:, horizontal), actual(:, vertical), ...
            'k-', 'LineWidth', 1.3, 'DisplayName', 'Actual');
    end
    if i == 1
        draw_arrow(ax, validReference(:, 1:2));
    end

    hold(ax, 'off');
    view(ax, 2);
    daspect(ax, [1 1 1]);
    box(ax, 'on');
    xlim(ax, limits(:, horizontal).');
    ylim(ax, limits(:, vertical).');
    xlabel(ax, sprintf('%s (m)', coordinateNames{horizontal}));
    ylabel(ax, sprintf('%s (m)', coordinateNames{vertical}));
    title(ax, sprintf('%s-%s plane at %s = %.1f m', coordinateNames{horizontal}, ...
        coordinateNames{vertical}, coordinateNames{normal}, plane));

    if i == 1
        legendEntries = referenceLine;
        if ~isempty(actual)
            legendEntries(end + 1) = actualLine;
        end
        if ~isempty(buildingsInPlane)
            legendEntries(end + 1) = buildingLine;
        end
        key = legend(ax, legendEntries, 'Color', ax.Color, 'EdgeColor', 'none', ...
            'FontSize', 12, 'Orientation', 'horizontal');
        key.Layout.Tile = 'south';
    end
end
end

function draw_arrow(ax, path)
% Mark the direction of travel directly on the nominal plan-view path.
delta = diff(path, 1, 1);
distance = [0; cumsum(hypot(delta(:, 1), delta(:, 2)))];
if distance(end) == 0
    return
end
segmentEnd = find(distance >= 0.65 * distance(end), 1);
front = path(segmentEnd, :);
direction = delta(segmentEnd - 1, :) / (distance(segmentEnd) - distance(segmentEnd - 1));
arrowLength = 0.035 * distance(end);
rear = front - arrowLength * direction;
side = 0.4 * arrowLength * [-direction(2), direction(1)];
vertices = [front; rear + side; rear - side];
patch(ax, vertices(:, 1), vertices(:, 2), 'w', ...
    'EdgeColor', [0.25 0.25 0.25], 'HandleVisibility', 'off');
end
