function settings = controller_config()
%CONTROLLER_CONFIG Return the controller parameters for the flight model.

%% Position control gains
settings.Kp = diag([1, 1, 1]);
settings.Kd = diag([2, 2, 2]);
settings.Ki = diag([0.01, 0.01, 0.01]);

%% Attitude control gains
settings.Tbar = diag([15, 15, 15]);
settings.Gama1 = diag([3, 3, 3]);
settings.Gama2 = diag([0.1, 0.1, 0.1]);
settings.Lambda = diag([10, 10, 10]);
end
