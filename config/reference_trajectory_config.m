function settings = reference_trajectory_config(dataset, routeNumber)
%REFERENCE_TRAJECTORY_CONFIG Select a route for BuildingFlow or QuadBuildingsFlow.
% Building geometry comes from les_wind_config.
% Pass [] as routeNumber to use the configured route for an explicit dataset.
if nargin < 2 || isempty(routeNumber)
    routeNumber = 4;  % Routes 1–6 for BuildingFlow or 1–7 for QuadBuildingsFlow.
end
if nargin < 1
    lesSettings = les_wind_config();
else
    lesSettings = les_wind_config(dataset);
end
buildingBounds = lesSettings.buildingBounds;
switch lesSettings.windDataset
    case 'BuildingFlow'
        settings = building_flow_route(routeNumber, buildingBounds);
    case 'QuadBuildingsFlow'
        settings = quad_buildings_route(routeNumber, buildingBounds);
end
end

function settings = building_flow_route(routeNumber, buildingBounds)
% Routes from Fig. 5 of 77_45.pdf.
validateattributes(routeNumber, {'numeric'}, {'real', 'scalar', 'integer', '>=', 1, '<=', 6});

% Paper coordinates in units of H: [start x, start y, end x, end y].
% The building footprint spans x = [-0.5, 0] and y = [-0.25, 0.25].
paperWaypoints = [ ...
    -1.00, -0.35,  1.50, -0.35; ...  % 1: side, downwind
     1.50,  0.35, -1.00,  0.35; ...  % 2: side, upwind
    -0.60, -1.25, -0.60,  1.25; ...  % 3: windward crossing
     0.10, -1.25,  0.10,  1.25; ...  % 4: leeward crossing
    -1.00,  0.00,  1.50,  0.00; ...  % 5: roof centerline, downwind
     1.50,  0.00, -1.00,  0.00];     % 6: roof centerline, upwind
% Shift the horizontal origin to the footprint center. Ground is z = 0.
buildingHeight = buildingBounds(6) - buildingBounds(5);
paperOrigin = [buildingBounds(2), mean(buildingBounds(3:4))];
waypoints = buildingHeight * paperWaypoints(routeNumber, :) + [paperOrigin, paperOrigin];
settings.startPosition = [waypoints(1:2).'; 0];
settings.endPosition = [waypoints(3:4).'; 0];

% The generator converts altitude above ground to a negative z coordinate.
settings.cruiseAltitude = 0.5 * buildingHeight;
settings.ascentDuration = 15;
if routeNumber >= 5
    settings.cruiseAltitude = 1.1 * buildingHeight;
    settings.ascentDuration = 60;
end
settings.descentDuration = settings.ascentDuration;

% Horizontal flight: 10 s accelerating, 40 s at 5 m/s, 10 s braking.
settings.horizontalDuration = 60;
settings.cruiseSpeed = 5;
settings.accelerationFraction = 10 / settings.horizontalDuration;
settings.decelerationFraction = 10 / settings.horizontalDuration;
settings.sampleTime = 0.01;
end

function settings = quad_buildings_route(routeNumber, buildingBounds)
validateattributes(routeNumber, {'numeric'}, {'real', 'scalar', 'integer', '>=', 1, '<=', 7});
baseline = les_wind_config('BuildingFlow');
singleBuilding = baseline.buildingBounds;
settings = building_flow_route(1, singleBuilding);

% Carry over route 1's offsets from the walls and its flight profile.
upstreamRun = singleBuilding(1) - settings.startPosition(1);
downstreamRun = settings.endPosition(1) - singleBuilding(2);
wallClearance = singleBuilding(3) - settings.startPosition(2);
accelTime = settings.horizontalDuration * settings.accelerationFraction;
brakeTime = settings.horizontalDuration * settings.decelerationFraction;

xmin = min(buildingBounds(:, 1));
xmax = max(buildingBounds(:, 2));
ymin = min(buildingBounds(:, 3));
ymax = max(buildingBounds(:, 4));
xStart = xmin - upstreamRun;
xEnd = xmax + downstreamRun;
yStart = ymin - upstreamRun;
yEnd = ymax + upstreamRun;
xGap = max(buildingBounds(buildingBounds(:, 2) < 0, 2)) + wallClearance;
yGap = max(buildingBounds(buildingBounds(:, 4) < 0, 4)) + wallClearance;
yOutside = ymin - wallClearance;

% [start x, start y, end x, end y]. Routes in opposite directions are
% separate flights, as in BuildingFlow.
waypoints = [ ...
    xStart, yOutside, xEnd, yOutside; ...                     % 1: outside, downwind
    xEnd, ymax + wallClearance, xStart, ymax + wallClearance; ... % 2: outside, upwind
    xmin - wallClearance, yStart, xmin - wallClearance, yEnd; ... % 3: windward crossing
    xmax + wallClearance, yStart, xmax + wallClearance, yEnd; ... % 4: leeward crossing
    xStart, yGap, xEnd, yGap; ...                             % 5: gap, downwind
    xEnd, -yGap, xStart, -yGap; ...                           % 6: gap, upwind
    xGap, yStart, xGap, yEnd];                                % 7: gap crossing
settings.startPosition(1:2) = waypoints(routeNumber, 1:2).';
settings.endPosition(1:2) = waypoints(routeNumber, 3:4).';
distance = norm(settings.endPosition - settings.startPosition);
settings.horizontalDuration = distance / settings.cruiseSpeed + (accelTime + brakeTime)/2;
settings.accelerationFraction = accelTime / settings.horizontalDuration;
settings.decelerationFraction = brakeTime / settings.horizontalDuration;
end
