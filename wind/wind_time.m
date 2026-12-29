function V = wind_time(x, y, z, t)
% Sample OpenFOAM wind at (x, y, z up) and return it in model inertial axes.
% wind_time(settings) initializes the dataset and returns its available duration.
persistent grid frameIds frames
lookAhead = 5;

if nargin == 1
    settings = x;
    grid = [];
    frameIds = zeros(1, lookAhead + 2);
    frames = cell(size(frameIds));
    V = 0;
    if ~settings.enabled
        return
    end

    manifest = fullfile(settings.dataDirectory, 'grid.json');
    if ~isfile(manifest)
        error('LES:MissingGrid', ...
            'LES data not found at %s. Prepare the selected dataset with wind/prepare_les.py (see README).', ...
            manifest);
    end
    data = jsondecode(fileread(manifest));
    validateattributes(data.times, {'double'}, {'vector', 'finite', 'increasing'});
    validateattributes(data.origin, {'double'}, {'numel', 3, 'finite'});
    validateattributes(data.dimensions, {'double'}, {'numel', 3, 'integer', '>=', 2});
    validateattributes(data.spacing, {'double'}, {'scalar', 'finite', 'positive'});
    if isvector(data.building_bounds)
        % The original BuildingFlow manifest stores one flat, six-element array.
        data.building_bounds = data.building_bounds(:).';
    end
    validateattributes(data.building_bounds, {'double'}, {'2d', 'ncols', 6, 'finite'});
    validateattributes(settings.startTime, {'double'}, ...
        {'scalar', 'finite', '>=', data.times(1), '<', data.times(end)});
    data.directory = settings.dataDirectory;
    data.startTime = settings.startTime;
    [dx, dy, dz] = ndgrid(0:1, 0:1, 0:1);
    data.corners = [dx(:), dy(:), dz(:)].';
    data.strides = [1, data.dimensions(1), prod(data.dimensions(1:2))];
    data.offsets = data.strides * data.corners;
    grid = data;
    V = data.times(end) - data.startTime;
    return
end

V = zeros(3, 1);
if isempty(grid) || z <= 0
    return
end

position = [x; y; z];
index = (position - grid.origin) / grid.spacing + 1;
if any(~isfinite(index) | index < 1 | index > grid.dimensions)
    error('LES:OutsideGrid', ...
        'LES grid does not cover (%.3f, %.3f, %.3f) m at simulation time %.3f s.', ...
        x, y, z, t);
end
walls = grid.building_bounds;
if any(all(position.' >= walls(:, 1:2:end) & position.' <= walls(:, 2:2:end), 2))
    return
end

time = min(max(grid.startTime + t, grid.times(1)), grid.times(end));
current = find(grid.times <= time, 1, 'last');
last = numel(grid.times);
required = current;
if current < last
    % Include the previous sample so adjacent intervals share the same knot slope.
    required = max(1, current - 1):min(last, current + lookAhead);
end

% Keep a shared frame when advancing or when the solver revisits a time.
stale = ~ismember(frameIds, required);
frames(stale) = {[]};
frameIds(stale) = 0;

% VTK and MATLAB both vary x fastest when the dimensions are [nx ny nz].
lower = min(floor(index), grid.dimensions - 1);
f = index - lower;
neighbors = 1 + grid.strides * (lower - 1) + grid.offsets;
weights = prod(1 - abs(f - grid.corners), 1);
samples = zeros(3, numel(required));

for i = 1:numel(required)
    frame = required(i);
    slot = find(frameIds == frame, 1);
    if isempty(slot)
        slot = find(frameIds == 0, 1);
        frames{slot} = read_frame(grid, frame);
        frameIds(slot) = frame;
    end
    samples(:, i) = double(frames{slot}(:, neighbors)) * weights.';
end

if current == last
    U = samples;
else
    U = pchip(grid.times(required), samples, time);
end
% The LES block maps inertial position (x,y,z) to (x,-y,-z) before this call.
V = [U(1); -U(2); -U(3)];
end

function U = read_frame(grid, frame)
filename = fullfile(grid.directory, sprintf('U_%04d.bin', frame));
points = prod(grid.dimensions);
info = dir(filename);
if isempty(info) || info.bytes ~= 3 * points * 4
    error('LES:InvalidFrame', 'Missing or invalid LES snapshot: %s', filename);
end
fid = fopen(filename, 'rb', 'ieee-le');
if fid < 0
    error('LES:InvalidFrame', 'Cannot open LES snapshot: %s', filename);
end
closeFile = onCleanup(@() fclose(fid));
[U, count] = fread(fid, [3, points], '*single');
if count ~= 3 * points
    error('LES:InvalidFrame', 'Incomplete LES snapshot: %s', filename);
end
end
