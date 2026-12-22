function V = wind_time(x, y, z, t) %codegen
% Interpolate wind at (x, y, z) and time t using the global LES snapshots.
global U
% u = 0;
% v = 0;
% w = 0;

% U is a cell array of 100 snapshots. Each snapshot contains the u2, v2
% and w2 velocity arrays for the entire mesh.

%% Select adjacent snapshots, wrapping at the end of the series
a = 100;    % Snapshot interval used for interpolation (s)

lim=floor(t/(100*a));

if lim>0
    t=t-lim*100*a;
end

it=floor(t/a)+1;
itn=it+1;

if it==100
    itn=1;
end

%% Sample the wind at each snapshot
ut1= U{it}.u2;
vt1= U{it}.v2;
wt1= U{it}.w2;
ut2= U{itn}.u2;
vt2= U{itn}.v2;
wt2= U{itn}.w2;


V1=wind_mex(x,y,z,ut1,vt1,wt1);
u1 = V1(1,1);
v1 = V1(1,2);
w1 = V1(1,3);
   

V2=wind_mex(x,y,z,ut2,vt2,wt2);
u2 = V2(1,1);
v2 = V2(1,2);
w2 = V2(1,3);

%% Interpolate between snapshots
u= u1*(a*it-t)/a ...
   + u2*(a-a*it+t)/a ;
v= v1*(a*it-t)/a ...
   + v2*(a-a*it+t)/a;
w= w1*(a*it-t)/a ...
   + w2*(a-a*it+t)/a ;

% Apply the model's coordinate convention.
V = [u;-v;-w];
end
