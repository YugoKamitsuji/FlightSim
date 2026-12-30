function trajectory = generate_ref_trajectory(settings)
%GENERATE_REF_TRAJECTORY Build the timeseries used by Simulink From Workspace blocks.
% Supply settings from reference_trajectory_config to override the defaults.

if nargin == 0
    projectRoot = fileparts(fileparts(mfilename('fullpath')));
    addpath(fullfile(projectRoot, 'config'));
    settings = reference_trajectory_config();
end

validateattributes(settings.startPosition, {'numeric'}, {'real', 'finite', 'vector', 'numel', 3});
validateattributes(settings.endPosition, {'numeric'}, {'real', 'finite', 'vector', 'numel', 3});
validateattributes(settings.cruiseAltitude, {'numeric'}, {'real', 'finite', 'scalar'});
validateattributes(settings.ascentDuration, {'numeric'}, {'real', 'finite', 'scalar', 'positive'});
validateattributes(settings.descentDuration, {'numeric'}, {'real', 'finite', 'scalar', 'positive'});
validateattributes(settings.sampleTime, {'numeric'}, {'real', 'finite', 'scalar', 'positive'});
validateattributes(settings.accelerationFraction, {'numeric'}, {'real', 'finite', 'scalar', 'positive'});
validateattributes(settings.decelerationFraction, {'numeric'}, {'real', 'finite', 'scalar', 'positive'});

startPosition = double(settings.startPosition(:));
endPosition = double(settings.endPosition(:));
cruiseZ = -double(settings.cruiseAltitude);
if cruiseZ > min(startPosition(3), endPosition(3))
    error('FlightSim:CruiseAltitude', ...
        'cruiseAltitude must be at or above both waypoints.');
end

accelFraction = double(settings.accelerationFraction);
decelFraction = double(settings.decelerationFraction);
if accelFraction + decelFraction > 1
    error('FlightSim:RampFractions', ...
        'The acceleration and deceleration fractions must add up to at most one.');
end

distance = norm(endPosition(1:2) - startPosition(1:2));
speedFraction = 1 - (accelFraction + decelFraction)/2;
[horizontalDuration, cruiseSpeed] = horizontal_timing(settings, distance, speedFraction);
accelDuration = horizontalDuration * accelFraction;
decelDuration = horizontalDuration * decelFraction;

ascentEnd = double(settings.ascentDuration);
horizontalEnd = ascentEnd + horizontalDuration;
descentDuration = double(settings.descentDuration);
flightEnd = horizontalEnd + descentDuration;
rampEnd = ascentEnd + accelDuration;
brakingStart = max(rampEnd, horizontalEnd - decelDuration);
t = sample_times([0, ascentEnd, rampEnd, brakingStart, horizontalEnd, flightEnd], ...
    double(settings.sampleTime));

[R_d, V_d, psi, rates_ref, A_d] = ref_trajectory(t, ascentEnd, cruiseZ, ...
    horizontalEnd, descentDuration, cruiseSpeed, accelDuration, ...
    startPosition, endPosition, decelDuration);

trajectory.position = timeseries(R_d.', t);
trajectory.velocity = timeseries(V_d.', t);
trajectory.acceleration = timeseries(A_d.', t);
trajectory.yaw = timeseries(psi.', t);
trajectory.rates = timeseries(rates_ref.', t);
end

function [duration, speed] = horizontal_timing(settings, distance, speedFraction)
duration = settings.horizontalDuration;
speed = settings.cruiseSpeed;
if isempty(duration) && isempty(speed)
    error('FlightSim:HorizontalTiming', 'Set cruiseSpeed or horizontalDuration.');
end

if ~isempty(duration)
    validateattributes(duration, {'numeric'}, {'real', 'finite', 'scalar', 'nonnegative'});
    duration = double(duration);
end
if ~isempty(speed)
    validateattributes(speed, {'numeric'}, {'real', 'finite', 'scalar', 'positive'});
    speed = double(speed);
end

if distance == 0
    if isempty(duration)
        duration = 0;
    end
    speed = 0;
elseif isempty(duration)
    duration = distance / speed / speedFraction;
elseif isempty(speed) && duration > 0
    speed = distance / duration / speedFraction;
else
    plannedDistance = speed * duration * speedFraction;
    if duration == 0 || abs(plannedDistance - distance) > 1e-10 * distance
        error('FlightSim:HorizontalTiming', ...
            ['The waypoints require %.6g m of horizontal travel. Leave cruiseSpeed or ' ...
             'horizontalDuration empty, or set both to match the distance.'], distance);
    end
end
end

function t = sample_times(boundaries, sampleTime)
% Include the exact phase boundaries even when they fall between regular samples.
boundaries = unique(boundaries, 'stable');
segments = cell(1, numel(boundaries) - 1);
for i = 1:numel(segments)
    steps = ceil((boundaries(i+1) - boundaries(i)) / sampleTime);
    samples = linspace(boundaries(i), boundaries(i+1), steps + 1);
    segments{i} = samples(1:end-1);
end
t = [segments{:}, boundaries(end)].';
end
