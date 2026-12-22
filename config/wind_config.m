function settings = wind_config()
%WIND_CONFIG Return the horizontal wind profile and Dryden model parameters.

projectRoot = fileparts(fileparts(mfilename('fullpath')));
profile = load(fullfile(projectRoot, 'wind', 'wind_table.mat'), 'wind_table');
settings.wind_table = profile.wind_table;
settings.Wind_dir = 180 + 60;  % Clockwise from north (deg)
settings.Angle_wind_at6m = 180 + 90 - atan(1.728/2.932)*180/pi;
settings.V_wind_at6m = sqrt(2.932^2 + 1.728^2);  % m/s
settings.Dryden_min_speed = 0.001;  % Filter input speed floor (m/s)
end
