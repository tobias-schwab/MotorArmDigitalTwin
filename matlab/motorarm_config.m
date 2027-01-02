function cfg = motorarm_config()
%MOTORARM_CONFIG  Every design choice and starting guess, in SI units.
%
%  Angles are measured from straight down, so 90 deg is horizontal.
%  Positive voltage, current and speed all mean "lifting".

    cfg.root      = fileparts(fileparts(mfilename('fullpath')));
    cfg.gravity   = 9.81;                       % [m/s^2]
    cfg.time_step = 0.005;                      % control and logging period [s]


    %% Arm geometry (must match the Fusion parameters)

    cfg.hook_radius = 0.130;                    % shaft to pickup hook [m]
    cfg.bolt_radius = 0.100;                    % shaft to bolt-on weight [m]

    cfg.angle.stops  = deg2rad([10 150]);       % printed hard stops
    cfg.angle.travel = deg2rad([15 140]);       % range used by the moves
    cfg.angle.stands = deg2rad([45 75 105]);    % pickup angle of each stand
    cfg.angle.pickup = deg2rad(75);             % stand used by default


    %% Arm mass (from Fusion when the export exists)

    cfg.arm = arm_mass_properties(cfg.root);


    %% Weights: replace with weighed values

    cfg.weight.bolted = 0.0216;                 % M5 x 20 bolt, nut, 3 washers, weighed [kg]
    cfg.weight.pickup = 0.0436;                 % spool, bolt, 3 washers a side, weighed [kg]


    %% Motion

    cfg.move.speed      = deg2rad(90);          % target speed [rad/s]
    cfg.move.ramp_time  = 0.25;                 % time to reach that speed [s]
    cfg.move.hold_time  = 0.30;                 % pause at the top [s]
    cfg.move.press_time = 0.40;                 % press on the lower stop [s]
    cfg.move.press_volts = -1.2;                % gentle push into the stop [V]


    %% Current-only control (reflex mode)

    cfg.reflex.fast        = 0.7;               % share of the correction given at once
    cfg.reflex.settle_time = 0.05;              % time to give the rest [s]


    %% Weighing a pickup: friction while lifting
    %  Fitted to every clean sweep and swing except the 105 degree stand: 0 to
    %  60 g, 60 to 210 deg/s. Frozen January 1, 2027, before the blind test.

    cfg.weigh.Tc = 0.0114;                      % [N.m]
    cfg.weigh.b  = 0.00014;                     % [N.m.s/rad]
    cfg.weigh.mu = 0.773;


    %% Learning from one lift to the next

    cfg.learn.rate      = 0.6;                  % share of the miss fixed each time
    cfg.learn.lead_time = 0.020;                % push this much early [s]
    cfg.learn.max_volts = 2;                    % most it may add [V]


    %% Encoder and motor driver

    cfg.encoder_counts   = 540*4;               % 12 pulses x 45:1, times 4 edges
    cfg.ripple_per_turn  = 6*45;                % brush ripple: 6 per motor turn
    cfg.driver.max_volts = 12;
    cfg.driver.pwm_steps = 800;                 % 20 kHz on the Nano's Timer1


    %% Current sensor: INA240A2 on 5 V, read by the Nano

    cfg.sensor.gain         = 50;               % [V/V]
    cfg.sensor.shunt        = 0.1;              % resistor on the board [ohm]
    cfg.sensor.zero_volts   = 2.5;              % output with no current [V]
    cfg.sensor.output_range = [0.2 4.8];        % usable output [V]
    cfg.sensor.adc_step     = 5/1023;           % one 10-bit step [V]
    cfg.sensor.readings     = 8;                % averaged every time step

    cfg.sensor.volts_per_amp = cfg.sensor.gain*cfg.sensor.shunt;

    cfg.sensor.current_range = ...              % about -0.46 to +0.46 A
        (cfg.sensor.output_range - cfg.sensor.zero_volts)/cfg.sensor.volts_per_amp;


    %% Real rig: measure these with a multimeter

    cfg.bench.supply_volts = 12.12;             % 12 V adapter, Dec 31 [V]
    cfg.bench.usb_volts    = 4.69;              % Nano's 5 V rail, Dec 31 [V]

    cfg.bench.pwm_hz              = 4000;       % at 20 kHz the driver drops everything below 1.1 V
    cfg.bench.press_ohms          = 9.56;       % read on the lower stop at -1.2 V, motor cold
    cfg.bench.lifting_counts_down = false;      % true if the encoder counts backwards


    %% Starting guess for the motor (fit_motor replaces it)
    %  These names match the symbols in the README equations.

    cfg.motor_guess = struct( ...
        'R0',    8.5, ...                       % winding resistance at T0 [ohm]
        'T0',    25, ...                        % reference temperature [C]
        'K',     0.83, ...                      % motor constant [N.m/A = V.s/rad]
        'Vd',    0.1, ...                       % brush voltage drop [V]
        'Tc',    0.035, ...                     % constant friction [N.m]
        'b',     0.0025, ...                    % viscous friction [N.m.s/rad]
        'mu_up', 0.50, ...                      % load friction, lifting
        'mu_dn', 0.40, ...                      % load friction, lowering
        'Jr',    1.5e-3, ...                    % rotor and gearbox inertia [kg.m^2]
        'Rth',   15, ...                        % thermal resistance [C/W]
        'Cth',   40, ...                        % thermal capacity [J/C]
        'alpha', 0.00393);                      % copper resistance change [1/C]
end


function arm = arm_mass_properties(root)
% Read the Fusion export, or fall back to an estimate.

    file = fullfile(root, 'cad', 'mass_properties.json');

    if isfile(file)
        fusion = jsondecode(fileread(file));

        arm.mass      = fusion.arm_mass_kg;
        arm.cg_radius = fusion.arm_cg_radius_m;
        arm.inertia   = fusion.arm_inertia_about_shaft_kgm2;
        arm.source    = 'Fusion';
    else
        arm.mass      = 0.022;                  % [kg]
        arm.cg_radius = 0.060;                  % [m]
        arm.inertia   = 1.4e-4;                 % about the shaft [kg.m^2]
        arm.source    = 'estimate';
    end
end
