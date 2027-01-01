% Quad-copter simulation setup.
% Written by Behdad Davoudi, Computational Aeroscience Lab
% Aerospace Engineering Department, University of Michigan
% 2018

%% Initialize the workspace
% Simulink reads the variables created by this script.
clearvars
clc
projectRoot = fileparts(mfilename('fullpath'));
addpath(projectRoot, ...
    fullfile(projectRoot, 'config'), ...
    fullfile(projectRoot, 'trajectory'), ...
    fullfile(projectRoot, 'wind'), ...
    fullfile(projectRoot, 'aerodynamics') ...
);

%% Environment and wind
g = 9.81;       % Gravitational acceleration (m/s^2)
cbar = 0.04;    % Drag coefficient

lesSettings = les_wind_config();
buildingBounds = lesSettings.buildingBounds;
routeSettings = reference_trajectory_config(lesSettings.windDataset);
lesDuration = wind_time(lesSettings);

%% Vehicle, aerodynamics and controller parameters
% Keep the workspace names used by Simulink blocks.
vehicle = vehicle_config();
m = vehicle.m;
l = vehicle.l;
I_B = vehicle.I_B;
I_r = vehicle.I_r;

aerodynamics = aerodynamics_config();
b = aerodynamics.b;
k = aerodynamics.k;
geometry2 = aerodynamics.geometry2;
geometry = aerodynamics.geometry;

controller = controller_config();
Kp = controller.Kp;
Kd = controller.Kd;
Ki = controller.Ki;
Tbar = controller.Tbar;
Gama1 = controller.Gama1;
Gama2 = controller.Gama2;
Lambda = controller.Lambda;
clear projectRoot vehicle aerodynamics controller

%% Reference trajectory
trajectory = generate_ref_trajectory(routeSettings);
flightDuration = trajectory.position.Time(end);
if lesSettings.enabled && flightDuration > lesDuration
    warning('LES:EndOfSeries', ...
        'LES covers %.1f s of this %.1f s flight. The final wind field will be held thereafter.', ...
        lesDuration, flightDuration);
end

%% Initial states
R_i = trajectory.position.Data(1, :).';
V_i = trajectory.velocity.Data(1, :).';
Omega_i = trajectory.rates.Data(1, :).';
InitialEulerAngles = [trajectory.yaw.Data(1), 0.0, 0.0];


%% Run and plot the simulation
model = 'M_6DoF_BS_Full_backup_11_25_2018';
simOut = sim( model, 'SimulationMode', 'normal', ...
    'StopTime', num2str(flightDuration, 17), ...
    'ReturnWorkspaceOutputs', 'on', ...
    'SaveTime', 'on', ...
    'TimeSaveName', 'tout', ...
    'LimitDataPoints', 'off' ...
);

flight_plots.results(simOut, buildingBounds, lesSettings);
