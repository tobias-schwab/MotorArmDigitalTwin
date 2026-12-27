function make_sim_tests(cfg, folder)
%MAKE_SIM_TESTS  Write fake bench tests in the same CSV format as real ones.

    if ~isfolder(folder)
        mkdir(folder)
    end

    rng(1)
    rig  = hidden_motor();
    zero = sensor_zero(cfg, rig);

    for_seconds = @(volts, t) repelem(volts, round(t/cfg.time_step))';
    manifest    = table();


    %% Arm pressed gently against the lower stop: gives R and Vd

    volts = for_seconds([-0.6 -1.0 -1.5 -2.0 -2.5], 0.8);
    add_test("stall", "fit", 0, run_open_loop(cfg, rig, zero, volts, true))


    %% Arm removed, several voltages: gives K, Tc and b

    volts = for_seconds([2 4 6 8 10 12 -2 -4 -6 -8 -10 -12], 1);
    add_test("noload", "fit", 0, run_open_loop(cfg, rig, zero, volts, false))


    %% Arm removed, ten voltage ramps to 6 V: gives the rotor inertia

    one_ramp = [zeros(60,1); linspace(0.1, 6, 60)'; 6*ones(30,1)];
    volts    = repmat(one_ramp, 10, 1);
    add_test("step", "fit", 0, run_open_loop(cfg, rig, zero, volts, false))


    %% Long press against the stop: gives the heating

    add_test("warm", "fit", 0, run_long_press(cfg, rig, zero, -2.5, 900))


    %% Steady sweeps, speed held with the encoder: gives the load friction
    %  Weights are bolted on, because the hook cannot hold one below 45 deg.

    for bolted = [0 0.020 0.040]
        for speed = deg2rad([60 120])
            add_test("sweep", "fit", bolted, run_sweep(cfg, rig, zero, speed, bolted))
        end
    end


    %% Sweeps kept out of the fit, to check it

    for bolted = [0.010 0.025 0.035]
        add_test("sweep", "check", bolted, run_sweep(cfg, rig, zero, cfg.move.speed, bolted))
    end

    writetable(manifest, fullfile(folder, 'manifest.csv'))


    function add_test(type, use, bolted, data)
    % Save one test and list it in the manifest.

        file = string(sprintf('%02d_%s.csv', height(manifest) + 1, type));
        writetable(data, fullfile(folder, file))

        row = table(file, type, bolted, 0, 25, use, 'VariableNames', ...
            {'file', 'type', 'm_fixed_kg', 'm_hook_kg', 'T_start_C', 'use'});

        manifest = [manifest; row];
    end
end


function data = run_open_loop(cfg, rig, zero, voltage, arm_on)
% Apply a list of voltages and record what happens.

    setup = struct('bolted', 0, 'waiting', 0, 'arm_on', arm_on);
    state = plant_init(cfg.angle.stops(1), 25, 0);

    [current, angle] = deal(zeros(size(voltage)));

    for k = 1:numel(voltage)
        [state, true_current] = plant_step(state, voltage(k), cfg, rig, setup);

        current(k) = sense_current(true_current, cfg, rig) - zero;
        angle(k)   = state.angle;
    end

    data = as_table(cfg, voltage, current, angle);
end


function data = run_long_press(cfg, rig, zero, voltage, seconds)
% Slow heating test, one reading per second.

    temperature = 25;
    current     = zeros(seconds, 1);

    for k = 1:seconds
        resistance   = winding_resistance(rig, temperature);
        true_current = (voltage*rig.supply_scale + rig.Vd) ...
                     / (resistance + rig.supply_resistance*abs(voltage)/12);

        cooled      = (temperature - rig.T0)/rig.Rth;
        temperature = temperature + 1/rig.Cth*(true_current^2*resistance - cooled);

        current(k) = sense_current(true_current, cfg, rig) - zero;
    end

    data = table((0:seconds-1)', voltage*ones(seconds,1), current, zeros(seconds,1), ...
        'VariableNames', {'t_s', 'V_cmd', 'i_A', 'enc_count'});
end


function data = run_sweep(cfg, rig, zero, speed, bolted)
% Up and down once at a steady speed, held by feedback from the encoder.

    bottom = cfg.angle.travel(1);
    top    = cfg.angle.travel(2);
    pause  = 60;                                % steps to wait at the top

    up   = motion_profile(cfg, bottom, top, speed);
    down = motion_profile(cfg, top, bottom, speed);

    target_angle = [up.angle; repmat(top, pause, 1); down.angle];
    target_speed = [up.speed; zeros(pause, 1);       down.speed];

    setup = struct('bolted', bolted, 'waiting', 0, 'arm_on', true);
    state = plant_init(bottom, 25, 0);

    [voltage, current, angle] = deal(zeros(size(target_angle)));
    accumulated = 0;

    for k = 1:numel(target_angle)
        lag         = target_angle(k) - read_encoder(cfg, state.angle);
        accumulated = accumulated + lag*cfg.time_step*60;
        voltage(k)  = 0.83*target_speed(k) + 25*lag + accumulated;

        [state, true_current] = plant_step(state, voltage(k), cfg, rig, setup);

        current(k) = sense_current(true_current, cfg, rig) - zero;
        angle(k)   = state.angle;
    end

    data = as_table(cfg, voltage, current, angle);
end


function data = as_table(cfg, voltage, current, angle)
% The four columns every bench test has.

    time   = (0:numel(voltage)-1)'*cfg.time_step;
    counts = round((angle - cfg.angle.stops(1))/(2*pi)*cfg.encoder_counts);

    data = table(time, voltage, current, counts, ...
        'VariableNames', {'t_s', 'V_cmd', 'i_A', 'enc_count'});
end
