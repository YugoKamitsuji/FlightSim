function varargout = inv_engine_new(rpm, varargin)
%#codegen
% Evaluate thrust error for inv_engine_new(rpm, V_rel_B, T).
% With three outputs, also return the trial speed and propeller torque.

if nargin == 3
    V_rel_B = varargin{1};
    T = varargin{2};
end

[T1, Q, ~] = Propeller(rpm, V_rel_B);
er = abs(T1 - T);
if T ~= 0
    er = er / abs(T);
end
varargout{1} = er;

if nargout == 3
    varargout{2} = rpm;
    varargout{3} = Q;
end

end
