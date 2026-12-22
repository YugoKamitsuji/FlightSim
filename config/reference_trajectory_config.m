function settings = reference_trajectory_config()
%REFERENCE_TRAJECTORY_CONFIG Set the waypoints, altitude and timing of the flight.

% Positions use the simulation coordinates in meters, with positive z down.
settings.startPosition = [0; 0; 0];
settings.endPosition = [135; 0; 0];
settings.cruiseAltitude = 10;    % Height above the origin in meters (z = -10)

% All durations are in seconds. Leave either the horizontal duration or
% the cruise speed (m/s) empty to derive it from the other settings.
settings.ascentDuration = 10;
settings.horizontalDuration = [];
settings.descentDuration = 10;
settings.cruiseSpeed = 3;

% Fractions of the horizontal phase spent accelerating and decelerating.
% The remaining fraction is flown at the cruise speed.
settings.accelerationFraction = 0.25;
settings.decelerationFraction = 0.25;
settings.sampleTime = 0.01;
end
