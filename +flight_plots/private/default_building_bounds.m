function bounds = default_building_bounds()
%DEFAULT_BUILDING_BOUNDS Read the buildings for the configured LES dataset.
projectRoot = fileparts(fileparts(fileparts(mfilename('fullpath'))));
addpath(fullfile(projectRoot, 'config'));
lesSettings = les_wind_config();
bounds = lesSettings.buildingBounds;
end
