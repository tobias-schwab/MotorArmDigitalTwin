function rig = hidden_motor()
%HIDDEN_MOTOR  Stand-in for the real motor, used only to make fake test data.
%
%  The twin never reads this file. The values differ from motorarm_config,
%  and some effects are ones the twin does not model, so a good fit has to
%  be earned.

    % Same terms as the twin's model, different values
    rig.R0    = 9.3;
    rig.T0    = 25;
    rig.K     = 0.865;
    rig.Vd    = 0.16;
    rig.Tc    = 0.041;
    rig.b     = 0.0031;
    rig.mu_up = 0.42;
    rig.mu_dn = 0.33;
    rig.Jr    = 1.9e-3;
    rig.Rth   = 18;
    rig.Cth   = 34;
    rig.alpha = 0.00393;

    % Motor effects the twin does not know about
    rig.L               = 4e-3;                 % winding inductance [H]
    rig.stribeck        = 0.012;                % extra friction near zero speed [N.m]
    rig.stribeck_speed  = 0.15;                 % where it fades out [rad/s]
    rig.ripple          = 0.003;                % gear ripple [N.m]
    rig.ripple_per_turn = 45;

    % Power supply
    rig.supply_scale      = 0.995;              % delivered / commanded voltage
    rig.supply_resistance = 0.12;               % sag under load [ohm]

    % Current sensor errors, at the sensor output
    rig.sensor_noise  = 0.015;                  % per reading [V]
    rig.sensor_offset = 0.008;                  % [V]
    rig.sensor_gain   = 1.005;
    rig.sensor_curve  = 0.002;                  % slight non-linearity [1/V]
end
