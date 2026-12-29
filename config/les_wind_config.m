function settings = les_wind_config(windDataset)
%LES_WIND_CONFIG Select an LES dataset, start time and building geometry.
if nargin == 0
    windDataset = 'QuadBuildingsFlow';  % 'BuildingFlow' or 'QuadBuildingsFlow'.
end
switch windDataset
    case 'BuildingFlow'
        startTime = 30;
        bounds = [-25, 25, -25, 25, 0, 100];
    case 'QuadBuildingsFlow'
        startTime = 60;
        bounds = [ ...
            -75, -25, -75, -25, 0, 100; ...
            -75, -25,  25,  75, 0, 100; ...
             25,  75, -75, -25, 0, 100; ...
             25,  75,  25,  75, 0, 100];
    otherwise
        error('FlightSim:WindDataset', 'Unknown LES dataset: %s.', windDataset);
end
projectRoot = fileparts(fileparts(mfilename('fullpath')));
settings.windDataset = windDataset;
settings.enabled = true;
settings.dataDirectory = fullfile(projectRoot, 'wind', [lower(char(windDataset)), '_les']);
settings.startTime = startTime;  % OpenFOAM time (s) at simulation t = 0.

% Use the exported geometry when available. Preview routes before exporting
% the LES grid with the corresponding case geometry above.
manifest = fullfile(settings.dataDirectory, 'grid.json');
if isfile(manifest)
    grid = jsondecode(fileread(manifest));
    bounds = grid.building_bounds;
    if isvector(bounds)
        bounds = bounds(:).';
    end
    validateattributes(bounds, {'double'}, {'real', 'finite', 'nonempty', '2d', 'ncols', 6});
end

% [xmin xmax ymin ymax hmin hmax] in model horizontal axes, with height up.
bounds(:, 3:4) = -bounds(:, [4, 3]);  % Model y is the opposite of OpenFOAM y.
settings.buildingBounds = sortrows(bounds, [1, 3]);
end
