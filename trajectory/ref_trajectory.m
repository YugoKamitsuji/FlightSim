function [R_d, V_d, psi, rates_ref, A_d] = ...
    ref_trajectory(t, tf_1, zf_1, tf_2, t_phase3, xdot_cruise, deltaT, ...
        startPosition, endPosition, decelDuration)
%REF_TRAJECTORY2 Evaluate the ascent, horizontal flight and descent at t.
%
% tf_1 and tf_2 mark the end of ascent and horizontal flight, respectively.
% zf_1 is the cruise z coordinate, with positive z down. t_phase3 is the
% descent duration. deltaT and decelDuration are the horizontal ramp times.
% With seven arguments, the flight starts at the origin and travels along x
% at xdot_cruise with equal acceleration and braking times.
% Position, velocity, acceleration and body rates are 3-by-numel(t).

narginchk(7, 10);
if nargin < 8
    startPosition = zeros(3, 1);
end
if nargin < 10
    decelDuration = deltaT;
end
horizontalDuration = tf_2 - tf_1;
effectiveCruiseTime = horizontalDuration - (deltaT + decelDuration)/2;
if nargin < 9
    endPosition = startPosition(:) + [xdot_cruise * effectiveCruiseTime; 0; 0];
end
startPosition = startPosition(:);
endPosition = endPosition(:);

t = t(:).';
N = numel(t);
R_d = repmat(startPosition, 1, N);
V_d = zeros(3, N);
A_d = zeros(3, N);

%% Ascent
ascent = t >= 0 & t < tf_1;
[R_d(3, ascent), V_d(3, ascent), A_d(3, ascent)] = ...
    vertical_motion(t(ascent), tf_1, startPosition(3), zf_1);

%% Horizontal flight
% Integrate the linear velocity ramps. Work backward from the last waypoint
% during braking so the path meets the descent position at zero speed.
horizontal = t >= tf_1 & t < tf_2;
R_d(3, horizontal) = zf_1;
if horizontalDuration > 0
    accelEnd = tf_1 + deltaT;
    brakingStart = max(accelEnd, tf_2 - decelDuration);
    startXY = startPosition(1:2);
    endXY = endPosition(1:2);
    cruiseVelocity = (endXY - startXY) / effectiveCruiseTime;

    accelerating = horizontal & t < accelEnd;
    elapsed = t(accelerating) - tf_1;
    acceleration = cruiseVelocity / deltaT;
    R_d(1:2, accelerating) = startXY + acceleration * (elapsed.^2/2);
    V_d(1:2, accelerating) = acceleration * elapsed;
    A_d(1:2, accelerating) = repmat(acceleration, 1, nnz(accelerating));

    cruising = horizontal & t >= accelEnd & t < brakingStart;
    elapsed = t(cruising) - accelEnd;
    R_d(1:2, cruising) = startXY + cruiseVelocity * (deltaT/2 + elapsed);
    V_d(1:2, cruising) = repmat(cruiseVelocity, 1, nnz(cruising));

    braking = horizontal & t >= brakingStart;
    remaining = tf_2 - t(braking);
    deceleration = cruiseVelocity / decelDuration;
    R_d(1:2, braking) = endXY - deceleration * (remaining.^2/2);
    V_d(1:2, braking) = deceleration * remaining;
    A_d(1:2, braking) = repmat(-deceleration, 1, nnz(braking));
end

%% Descent and final hold
atEndpoint = t >= tf_2;
R_d(:, atEndpoint) = repmat(endPosition, 1, nnz(atEndpoint));
descent = atEndpoint & t < tf_2 + t_phase3;
[R_d(3, descent), V_d(3, descent), A_d(3, descent)] = ...
    vertical_motion(t(descent) - tf_2, t_phase3, zf_1, endPosition(3));

%% Reference attitude
psi = zeros(1, N);
% Original:
% psi = sin(2*pi*t/80);

rates_ref = zeros(3, N);
end

function [z, velocity, acceleration] = vertical_motion(elapsed, duration, startZ, endZ)
% Use a quadratic velocity profile with zero speed at both ends.
u = elapsed / duration;
heightChange = endZ - startZ;
z = startZ + heightChange * u.^2 .* (3 - 2*u);
velocity = (6*heightChange/duration) * u .* (1 - u);
acceleration = (6*heightChange/duration^2) * (1 - 2*u);
end
