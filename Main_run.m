% Quad-copter simulation setup.
% Written by Behdad Davoudi, Computational Aeroscience Lab
% Aerospace Engineering Department, University of Michigan
% 2018

%% Initialize the workspace
% Simulink reads the variables created by this script.
clearvars -except U
clc
projectRoot = fileparts(mfilename('fullpath'));
addpath(projectRoot, fullfile(projectRoot, 'config'), ...
    fullfile(projectRoot, 'trajectory'), fullfile(projectRoot, 'wind'), ...
    fullfile(projectRoot, 'aerodynamics'));

%% Environment and wind
g = 9.81;       % Gravitational acceleration (m/s^2)
cbar = 0.04;    % Drag coefficient

% LES snapshots are optional. Load them once after clearing the workspace.
% global U
% load(fullfile(projectRoot, 'wind', 'U.mat'));

% Simulink evaluates these block parameters when it compiles the model.
windSettings = wind_config();
wind_table = windSettings.wind_table;
Wind_dir = windSettings.Wind_dir;
Angle_wind_at6m = windSettings.Angle_wind_at6m;
V_wind_at6m = windSettings.V_wind_at6m;
Dryden_min_speed = windSettings.Dryden_min_speed;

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
clear projectRoot windSettings vehicle aerodynamics controller

%% Reference trajectory
trajectory = generate_ref_trajectory(reference_trajectory_config());

%% Initial states
R_i = trajectory.position.Data(1, :).';
V_i = trajectory.velocity.Data(1, :).';
Omega_i = trajectory.rates.Data(1, :).';
InitialEulerAngles = [trajectory.yaw.Data(1), 0.0, 0.0];


%% Run and plot the simulation
simOut = sim('M_6DoF_BS_Full_backup_11_25_2018', ...
    'StopTime', num2str(trajectory.position.Time(end), 17), ...
    'ReturnWorkspaceOutputs', 'on', 'SaveTime', 'on', 'TimeSaveName', 'tout', ...
    'LimitDataPoints', 'off');

flight_plots.results(simOut);
