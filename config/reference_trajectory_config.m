function [settings, buildingBounds] = reference_trajectory_config(routeNumber)
%REFERENCE_TRAJECTORY_CONFIG Select a flight route from Fig. 5 of 77_45.pdf.
% buildingBounds is in meters [xmin xmax ymin ymax hmin hmax], with height up.
if nargin == 0
    routeNumber = 1;
end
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
buildingHeight = 100;  % m
halfWidthOverHeight = 0.25;
buildingBounds = buildingHeight * [-halfWidthOverHeight, halfWidthOverHeight, ...
    -halfWidthOverHeight, halfWidthOverHeight, 0, 1];
% Shift the horizontal origin to the footprint center. Ground is z = 0.
waypoints = buildingHeight * (paperWaypoints(routeNumber, :) + ...
    [halfWidthOverHeight, 0, halfWidthOverHeight, 0]);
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
