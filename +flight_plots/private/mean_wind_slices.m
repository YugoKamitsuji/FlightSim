function slices = mean_wind_slices(settings, views, fixedCoordinates, components)
%MEAN_WIND_SLICES Time-average only the requested planes of the LES dataset.
slices = repmat(struct('horizontal', [], 'vertical', [], 'speed', []), size(views, 1), 1);
if isempty(settings) || ~settings.enabled
    return
end
manifest = fullfile(settings.dataDirectory, 'grid.json');
if ~isfile(manifest)
    return
end

grid = jsondecode(fileread(manifest));
dimensions = grid.dimensions(:).';
pointCount = prod(dimensions);
strides = [1, dimensions(1), prod(dimensions(1:2))];
coordinates = cell(1, 3);
for axis = 1:3
    coordinates{axis} = grid.origin(axis) + grid.spacing * (0:dimensions(axis) - 1);
end
% x and height-up z match OpenFOAM. Model y runs in the opposite direction.
coordinates{2} = -fliplr(coordinates{2});
gridIndices = {0:dimensions(1) - 1, dimensions(2) - 1:-1:0, 0:dimensions(3) - 1};
componentSign = [1, -1, 1];

sampleIndices = cell(size(slices));
sliceWeights = zeros(size(slices));
for i = 1:numel(slices)
    horizontal = views(i, 1);
    vertical = views(i, 2);
    normal = 6 - horizontal - vertical;
    plane = fixedCoordinates(normal);
    if plane < coordinates{normal}(1) || plane > coordinates{normal}(end)
        continue
    end

    index = (plane - coordinates{normal}(1)) / grid.spacing;
    lower = min(floor(index), dimensions(normal) - 2);
    sliceWeights(i) = index - lower;
    [horizontalIndex, verticalIndex] = meshgrid(gridIndices{horizontal}, gridIndices{vertical});
    offsets = horizontalIndex * strides(horizontal) + verticalIndex * strides(vertical);
    lowerOffset = offsets + gridIndices{normal}(lower + 1) * strides(normal);
    upperOffset = offsets + gridIndices{normal}(lower + 2) * strides(normal);
    sampleIndices{i} = 3 * [lowerOffset(:), upperOffset(:)] + components(i);
    slices(i).horizontal = coordinates{horizontal};
    slices(i).vertical = coordinates{vertical};
    slices(i).speed = zeros(size(horizontalIndex));
end
active = find(~cellfun(@isempty, sampleIndices)).';
if isempty(active)
    return
end

% Exported LES times need not be uniformly spaced. Integrate by trapezoids.
intervals = diff(grid.times(:));
frameWeights = ([0; intervals] + [intervals; 0]) / (2 * sum(intervals));
for frame = 1:numel(frameWeights)
    filename = fullfile(settings.dataDirectory, sprintf('U_%04d.bin', frame));
    info = dir(filename);
    if isempty(info) || info.bytes ~= 3 * pointCount * 4
        warning('FlightSim:InvalidWindFrame', ...
            'Skipping mean wind contours because the LES frame is missing or invalid: %s.', filename);
        slices = repmat(struct('horizontal', [], 'vertical', [], 'speed', []), size(slices));
        return
    end
    % The export stores interleaved little-endian singles with x varying fastest.
    snapshot = memmapfile(filename, 'Format', 'single', 'Repeat', 3 * pointCount);
    for i = active
        neighbors = double(snapshot.Data(sampleIndices{i}));
        speed = neighbors * [1 - sliceWeights(i); sliceWeights(i)];
        slices(i).speed = slices(i).speed + frameWeights(frame) * ...
            componentSign(components(i)) * reshape(speed, size(slices(i).speed));
    end
end
end
