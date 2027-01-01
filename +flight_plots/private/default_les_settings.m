function settings = default_les_settings(buildingBounds)
%DEFAULT_LES_SETTINGS Read the configured LES dataset and building bounds.
projectRoot = fileparts(fileparts(fileparts(mfilename('fullpath'))));
addpath(fullfile(projectRoot, 'config'));
settings = les_wind_config();
if ~isempty(buildingBounds) && ~isequal(buildingBounds, settings.buildingBounds)
    % Custom geometry needs an explicitly selected LES dataset.
    settings = [];
end
end
