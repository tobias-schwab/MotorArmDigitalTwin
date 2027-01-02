function rig = fitted_rig(motor, version)
%FITTED_RIG  Simulated rig that behaves like the real one, for virtual tests.
%
%  hidden_motor is an invented motor. This one uses the values measured on the
%  real rig, so its results are predictions that the real rig can check.
%
%  version
%    "first"     bench tests only. Made the predictions for the 75 degree stand.
%    "improved"  also learned from real pickups at the 75 degree stand: a hook
%                that gives, the driver's dead zone, and friction at high load.

    arguments
        motor   struct
        version (1,1) string {mustBeMember(version, ["first" "improved"])} = "improved"
    end

    rig = motor;

    % Not measured: typical value for this size of motor
    rig.L = 4e-3;                               % winding inductance [H]

    % Left out, because the bench tests did not need them
    rig.stribeck        = 0;
    rig.stribeck_speed  = 0.15;
    rig.ripple          = 0;                    % gear ripple [N.m]
    rig.ripple_per_turn = 45;

    % Supply and current sensor, as seen on the real rig
    rig.supply_scale      = 1;
    rig.supply_resistance = 0;
    rig.sensor_noise      = 0.002;              % per reading [V]
    rig.sensor_offset     = 0;
    rig.sensor_gain       = 1;
    rig.sensor_curve      = 0;

    if version == "first"
        return
    end


    %% Learned from real pickups of 43.6 g at the 75 degree stand

    % Refitted with the sweeps plus the steady part of the real swings. The
    % bolted weights reach only half the load of a pickup.
    rig.mu_up = 0.694;
    rig.mu_dn = 0.483;
    rig.Tc    = 0.0126;

    % The driver drops pulses shorter than about 5 us
    rig.dead_zone = [0.2 0.4];                  % nothing below, everything above [V]

    % How the weight comes onto the hook, tuned at 30, 75 and 120 deg/s
    rig.hook.late      = deg2rad(3.05);         % contact this far past the stand angle
    rig.hook.stiffness = 10500;                 % force per stretch squared [N/m^2]
    rig.hook.damping   = 550;                   % [N.s/m^2]
end
