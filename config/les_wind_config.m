function settings = les_wind_config()
%LES_WIND_CONFIG Select the BuildingFlow dataset and simulation start time.
projectRoot = fileparts(fileparts(mfilename('fullpath')));
settings.enabled = true;
settings.dataDirectory = fullfile(projectRoot, 'wind', 'buildingflow_les');
settings.startTime = 30;  % OpenFOAM time (s) at simulation t = 0.
end
