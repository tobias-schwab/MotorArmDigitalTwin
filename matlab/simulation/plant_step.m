function [state, mean_current] = plant_step(state, voltage, cfg, rig, setup)
%PLANT_STEP  Advance the simulated "real" rig by one control period.
%
%  setup.bolted   weight fixed to the arm [kg]
%  setup.waiting  weight sitting on the stand [kg]
%  setup.arm_on   false when the arm is taken off the motor

    dt      = 1e-4;
    n_steps = round(cfg.time_step/dt);

    current     = state.current;
    speed       = state.speed;
    angle       = state.angle;
    temperature = state.temperature;
    hooked      = state.hooked;

    bolted = setup.bolted;

    % The measured rig has a hook that gives. The invented one takes the whole
    % weight at once.
    soft_hook = isfield(rig, 'hook') && setup.waiting > 0 && setup.arm_on;

    if soft_hook && ~isfield(state, 'weight')
        state.weight = struct('angle', cfg.angle.pickup + rig.hook.late, 'speed', 0);
    end

    if setup.arm_on
        arm_moment  = cfg.arm.mass*cfg.arm.cg_radius;
        arm_inertia = cfg.arm.inertia;
    else
        arm_moment  = 0;
        arm_inertia = 0;
    end

    charge = 0;

    for k = 1:n_steps

        % Load on the shaft
        if soft_hook
            [state.weight, force] = hook_step(state.weight, setup.waiting, ...
                                              angle, speed, cfg, rig, dt);
            rigid = 0;                          % the spring carries it instead
        else
            force = 0;
            rigid = hooked;
        end

        inertia = rig.Jr + arm_inertia ...
                + bolted*cfg.bolt_radius^2 + rigid*cfg.hook_radius^2;

        gravity = cfg.gravity*(arm_moment ...
                + bolted*cfg.bolt_radius + rigid*cfg.hook_radius)*sin(angle) ...
                + force*cfg.hook_radius;

        % Electrical side
        resistance = winding_resistance(rig, temperature);

        supply = driver_output(rig, voltage*rig.supply_scale) ...
               - rig.supply_resistance*abs(voltage)/12*current;

        if isfield(rig, 'commutation')
            supply = supply + resistance ...
                   * commutation_ripple(cfg, rig, angle, tanh(speed/0.02));
        end

        current = current + dt/rig.L*(supply ...
                - resistance*current - rig.K*speed - brush_drop(rig, current));

        % Friction, with extra drag near zero speed
        direction = tanh(speed/0.02);

        if direction*gravity > 0
            mu = rig.mu_up;
        else
            mu = rig.mu_dn;
        end

        friction = direction*(rig.Tc ...
                 + rig.stribeck*exp(-abs(speed)/rig.stribeck_speed) ...
                 + rig.b*abs(speed) ...
                 + mu*abs(gravity));

        ripple = rig.ripple*sin(rig.ripple_per_turn*angle)*direction;
        torque = rig.K*current - gravity - friction + ripple;

        % Printed hard stops: stiff springs with some damping
        if setup.arm_on && angle < cfg.angle.stops(1)
            torque = torque + 60*(cfg.angle.stops(1) - angle) - 0.2*speed;
        elseif setup.arm_on && angle > cfg.angle.stops(2)
            torque = torque + 60*(cfg.angle.stops(2) - angle) - 0.2*speed;
        end

        % Motion
        last_angle = angle;
        speed      = speed + dt*torque/inertia;
        angle      = angle + dt*speed;

        % Lift the weight off the stand on the way up, put it back on the way down
        pickup     = cfg.angle.pickup;
        going_up   = last_angle <  pickup && angle >= pickup;
        going_down = last_angle >= pickup && angle <  pickup;

        if soft_hook
            hooked = setup.waiting*(force > 0);
        elseif setup.waiting > 0 && hooked == 0 && going_up
            hooked = setup.waiting;
            speed  = speed*inertia/(inertia + hooked*cfg.hook_radius^2);
        elseif setup.waiting > 0 && hooked > 0 && going_down
            hooked = 0;
        end

        % Heating
        cooled      = (temperature - rig.T0)/rig.Rth;
        temperature = temperature + dt/rig.Cth*(current^2*resistance - cooled);

        charge = charge + current;
    end

    mean_current = charge/n_steps;

    state.current     = current;
    state.speed       = speed;
    state.angle       = angle;
    state.temperature = temperature;
    state.hooked      = hooked;
end
