function [log, reflex] = run_swings(cfg, motor, rig, opts)
%RUN_SWINGS  Swing the simulated arm under one of six ways to choose the voltage.
%
%  Each swing lifts, holds at the top, lowers, then presses on the lower stop.
%  The encoder is logged for comparison but never used.
%
%  Modes
%    "ir"        plain IR compensation: R times the whole current, no model
%    "twin"      senses the added weight and allows for it
%    "reflex"    never works out the weight, only reacts to the change in current
%    "learn"     like "reflex", and improves from one lift to the next
%    "ignore"    same voltage model, but blind to the added weight
%    "constant"  one fixed voltage for each direction

    arguments
        cfg   struct
        motor struct
        rig   struct

        opts.mode      (1,1) string  = "twin"
        opts.bolted    (1,1) double  = cfg.weight.bolted    % on the arm [kg]
        opts.waiting   (1,1) double  = cfg.weight.pickup    % on the stand [kg]
        opts.stand     (1,1) double  = cfg.angle.pickup     % pickup angle [rad]
        opts.cycles    (1,1) double  = 1                    % number of swings
        opts.rezero    (1,1) logical = true                 % use the stop as a reference
        opts.unplug_at (1,1) double  = Inf                  % encoder unplugged [s]
        opts.hotter_by (1,1) double  = 0                    % warmer than the twin assumes [C]
        opts.seed      (1,1) double  = 2                    % for the sensor noise
        opts.memory    double        = []                   % what earlier swings taught
    end

    rng(opts.seed)

    room             = 25;                      % [C]
    cfg.angle.pickup = opts.stand;

    zero   = sensor_zero(cfg, rig);
    target = swing_targets(cfg, opts.cycles);
    setup  = struct('bolted', opts.bolted, 'waiting', opts.waiting, 'arm_on', true);

    twin   = twin_init(cfg, motor, opts.bolted, room);
    reflex = reflex_init(cfg, motor, opts.bolted);

    reflex.plain    = opts.mode == "ir";
    reflex.learning = opts.mode == "learn";

    if ~isempty(opts.memory)
        reflex.memory = opts.memory;            % carry on from earlier swings
    end
    state  = plant_init(cfg.angle.stops(1), room + opts.hotter_by, 0);

    n   = numel(target.phase);
    log = empty_log(target);

    for k = 1:n
        phase = target.phase(k);
        speed = target.speed(k);
        accel = target.accel(k);

        % 1. Choose the voltage
        if opts.mode == "twin"
            allowed_for = twin.trusted;
        else
            allowed_for = 0;
        end

        if opts.mode == "constant" && (phase == "lift" || phase == "lower")
            voltage = constant_voltage(cfg, motor, phase, opts.bolted);
        elseif ismember(opts.mode, ["reflex" "ir" "learn"])
            [voltage, reflex] = reflex_voltage(reflex, phase, speed, accel, twin.temperature);
        else
            voltage = twin_voltage(twin, phase, speed, accel, allowed_for);
        end

        voltage = through_driver(cfg, voltage);

        % 2. Move the rig and read its current
        [state, true_current] = plant_step(state, voltage, cfg, rig, setup);

        current = sense_current(true_current, cfg, rig) - zero;

        % 3. Update both controllers
        reflex = reflex_step(reflex, phase, voltage, current, twin.temperature);
        twin   = twin_step(twin, voltage, current, speed);

        if phase == "press"
            twin = twin_on_stop(twin, voltage, current, opts.rezero);
        end

        % 4. Record the truth, the encoder and the twin's view
        log.time(k)    = k*cfg.time_step;
        log.voltage(k) = voltage;
        log.current(k) = current;

        log.angle(k)       = state.angle;
        log.speed(k)       = state.speed;
        log.hooked(k)      = state.hooked;
        log.temperature(k) = state.temperature;

        if log.time(k) <= opts.unplug_at
            start          = cfg.angle.stops(1);
            log.encoder(k) = read_encoder(cfg, state.angle - start) + start;
        end

        log.twin_angle(k)       = twin.state(1);
        log.twin_speed(k)       = twin.state(2);
        log.twin_hooked(k)      = twin.trusted;
        log.twin_temperature(k) = twin.temperature;
        log.twin_event(k)       = twin.last_event;
    end

    log = struct2table(log);
end


function target = swing_targets(cfg, cycles)
% What the arm should be doing at every time step.

    bottom = cfg.angle.stops(1);
    top    = cfg.angle.travel(2);

    up   = motion_profile(cfg, bottom, top, cfg.move.speed);
    down = motion_profile(cfg, top, bottom + deg2rad(2), cfg.move.speed);

    n_up    = numel(up.speed);
    n_down  = numel(down.speed);
    n_hold  = round(cfg.move.hold_time/cfg.time_step);
    n_press = round(cfg.move.press_time/cfg.time_step);

    still_top    = zeros(n_hold, 1);
    still_bottom = zeros(n_press, 1);

    % One swing
    phase = repelem(["lift"; "hold"; "lower"; "press"], [n_up; n_hold; n_down; n_press]);
    speed = [up.speed; still_top; down.speed; still_bottom];
    accel = [up.accel; still_top; down.accel; still_bottom];

    % Press on the stop once before the first swing
    target.phase = [repmat("press", n_press, 1); repmat(phase, cycles, 1)];
    target.speed = [still_bottom;                repmat(speed, cycles, 1)];
    target.accel = [still_bottom;                repmat(accel, cycles, 1)];
end


function log = empty_log(target)
% One value per time step. Anything never written stays NaN.

    blank = nan(size(target.speed));

    log.phase        = target.phase;
    log.target_speed = target.speed;

    for name = ["time" "voltage" "current" ...
                "angle" "speed" "hooked" "temperature" "encoder" ...
                "twin_angle" "twin_speed" "twin_hooked" "twin_temperature" "twin_event"]
        log.(name) = blank;
    end
end


function voltage = constant_voltage(cfg, motor, phase, bolted)
% The voltage that would hold the target speed with the arm horizontal.

    speed = cfg.move.speed;

    if phase == "lower"
        speed = -speed;
    end

    [~, voltage] = predict_drive(cfg, motor, pi/2, speed, 0, bolted, 0);
end


function voltage = through_driver(cfg, voltage)
% The driver limits the voltage and rounds it to whole PWM steps.

    top   = cfg.driver.max_volts;
    steps = cfg.driver.pwm_steps;

    voltage = max(min(voltage, top), -top);
    voltage = round(voltage/top*steps)/steps*top;
end
