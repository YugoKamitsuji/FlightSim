function bounds = default_building_bounds()
%DEFAULT_BUILDING_BOUNDS Read the building for the configured reference routes.
projectRoot = fileparts(fileparts(fileparts(mfilename('fullpath'))));
addpath(fullfile(projectRoot, 'config'));
[~, bounds] = reference_trajectory_config();
end
