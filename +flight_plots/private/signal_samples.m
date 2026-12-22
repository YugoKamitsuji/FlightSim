function [time, values] = signal_samples(signal, arrayTime)
% Read the timestamps stored with a log, or use tout for sample-aligned arrays.
if isa(signal, 'timeseries')
    time = signal.Time;
    values = signal.Data;
    if ~signal.IsTimeFirst
        values = permute(values, [ndims(values), 1:ndims(values)-1]);
    end
elseif isstruct(signal)
    time = signal.time;
    values = signal.signals.values;
else
    time = arrayTime;
    values = signal;
end

time = time(:);
if isempty(time) || size(values, 1) ~= numel(time)
    time = [];
    values = [];
    return
end
values = reshape(values, numel(time), []);
end
