function settings = vehicle_config()
%VEHICLE_CONFIG Return the vehicle parameters for the flight model.

%% Mass and dimensions
settings.m = 1.035 * 4/6;    % Mass (kg)
settings.l = 0.225;          % Arm length (m)

%% Moments of inertia (kg m^2)
settings.Ix = 0.0469;
settings.Iy = 0.0358;
settings.Iz = 0.101 * 4/6;
settings.I_B = diag([settings.Ix, settings.Iy, settings.Iz]);
settings.I_r = 3.357e-5;     % Rotor moment of inertia
end
