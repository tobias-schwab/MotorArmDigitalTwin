function motor = fit_motor(cfg, tests, options)
%FIT_MOTOR  Identify the motor from the bench tests.
%
%  Each step uses a test where only a few unknowns matter, then hands its
%  answers to the next step.

    arguments
        cfg
        tests
        options.RealDriver (1,1) logical = false    % true for the real rig
    end

    pick = @(type) tests([tests.type] == type & [tests.use] == "fit");

    motor = cfg.motor_guess;

    motor = fit_resistance(motor, pick("stall"));
    motor = fit_constant_and_friction(motor, pick("noload"));

    if options.RealDriver
        motor = fit_while_turning(motor, pick("sweep"));
        motor = fit_free_friction(motor, pick("noload"));
    end

    motor = fit_inertia(motor, pick("step"));
    motor = fit_load_friction(cfg, motor, pick("sweep"));
    motor = fit_heating(motor, pick("warm"));
end


%% Step 1: motor stalled against the stop
%  V = R*i + Vd*sign(i)

function motor = fit_resistance(motor, test)

    [voltage, current] = step_averages(test);

    x = [current sign(current)]\voltage;

    motor.R0 = x(1);
    motor.Vd = x(2);                            % negative if the driver adds a little voltage
    motor.T0 = test.start_temp;
end


%% Step 2: motor spinning freely at several voltages
%  V - R*i - Vd*sign(i) = K*w     and     K*|i| = Tc + b*|w|

function motor = fit_constant_and_friction(motor, test)

    [voltage, current, speed] = step_averages(test);

    back_emf = voltage - motor.R0*current - motor.Vd*sign(current);
    motor.K  = speed\back_emf;

    x = [ones(size(speed)) abs(speed)]\(motor.K*abs(current));

    motor.Tc = x(1);
    motor.b  = x(2);
end


%% Step 2b, real rig only: resistance, K and driver boost while turning
%  V + boost*sign(V) = R*i + K*w
%
%  The stall test can't tell the driver's extra voltage from a brush drop,
%  because voltage and current always point the same way there. Lowering a
%  weight separates them. Resistance is also higher while the motor turns.

function motor = fit_while_turning(motor, sweeps)

    A = [];
    y = [];

    for test = reshape(sweeps, 1, [])
        ok = is_steady(test);

        voltage = movmean(test.voltage, 21);    % smooths out the brush ripple
        current = movmean(test.current, 21);

        A = [A; current(ok) test.speed(ok) -sign(voltage(ok))]; %#ok<AGROW>
        y = [y; voltage(ok)];                                   %#ok<AGROW>
    end

    x = A\y;

    motor.R0    = x(1);
    motor.K     = x(2);
    motor.boost = x(3);
    motor.Vd    = 0;
end


% The friction found in step 2 depends on K, so work it out again

function motor = fit_free_friction(motor, test)

    [~, current, speed] = step_averages(test);

    x = [ones(size(speed)) abs(speed)]\(motor.K*abs(current));

    motor.Tc = x(1);
    motor.b  = x(2);
end


%% Step 3: repeated voltage ramps
%  torque impulse = Jr * change in speed

function motor = fit_inertia(motor, test)

    dt    = median(diff(test.time));
    angle = test.angle;
    speed = [0; (angle(3:end) - angle(1:end-2))/(2*dt); 0];

    previous = [0; test.voltage(1:end-1)];
    starts   = find(test.voltage > 0 & previous == 0)';
    n_ramps  = numel(starts);

    A = [];
    y = [];

    for n = 1:n_ramps
        k = (starts(n)+12 : starts(n)+85)';     % skip the first 60 ms of each ramp

        net_torque = motor.K*test.current(k) - motor.Tc - motor.b*abs(speed(k));
        impulse    = cumsum(net_torque)*dt;

        this_ramp      = zeros(numel(k), n_ramps);
        this_ramp(:,n) = 1;                     % each ramp gets its own offset

        A = [A; speed(k) (k - k(1))*dt this_ramp];   %#ok<AGROW>
        y = [y; impulse];                            %#ok<AGROW>
    end

    x = A\y;

    motor.Jr = x(1);
end


%% Step 4: steady sweeps with different weights
%  Whatever gravity and b*|w| do not explain is load friction, plus Tc

function motor = fit_load_friction(cfg, motor, sweeps)

    A = [];
    y = [];

    for test = reshape(sweeps, 1, [])
        ok = is_steady(test) & is_in_range(cfg, test.current);

        current   = test.current(ok);
        speed     = test.speed(ok);
        gravity   = gravity_load(cfg, test.angle(ok), test.bolted, test.hooked);
        direction = sign(speed);
        lifting   = direction.*gravity > 0;

        friction = direction.*(motor.K*current - gravity) - motor.b*abs(speed);

        A = [A; abs(gravity).*lifting, abs(gravity).*~lifting, ones(size(speed))]; %#ok<AGROW>
        y = [y; friction];                                                         %#ok<AGROW>
    end

    x = A\y;

    motor.mu_up = max(x(1), 0);
    motor.mu_dn = max(x(2), 0);
    motor.Tc    = x(3);                         % refined with the arm fitted
end


%% Step 5: long press against the stop (optional)
%  The slow rise in resistance shows how the motor heats up

function motor = fit_heating(motor, test)

    if isempty(test)
        return
    end

    dt         = median(diff(test.time));
    resistance = (test.voltage + driver_boost(motor, test.voltage) ...
               - motor.Vd*sign(test.current))./test.current;
    cold       = motor.R0;

    if isfield(motor, 'boost')
        cold = mean(resistance(1:3));           % pressing reads lower than turning
    end

    measured   = motor.T0 + (resistance/cold - 1)/motor.alpha;
    power      = test.current.^2.*resistance;

    % Searching on logarithms keeps both values positive
    misfit = @(z) sum((heating_curve(exp(z), power, dt, motor.T0) - measured).^2);
    best   = exp(fminsearch(misfit, log([motor.Rth motor.Cth])));

    motor.Rth = best(1);
    motor.Cth = best(2);
end


%% Helpers

function temperature = heating_curve(z, power, dt, ambient)
% Winding temperature over time, for z = [Rth Cth].

    temperature = ambient*ones(size(power));

    for k = 2:numel(power)
        lost = (temperature(k-1) - ambient)/z(1);
        temperature(k) = temperature(k-1) + dt/z(2)*(power(k-1) - lost);
    end
end


function ok = is_steady(test)
% Keep the constant-speed part of a sweep, away from both ends.

    speed    = abs(test.speed);
    top      = max(speed);
    cruising = median(speed(speed > 0.7*top));

    ok = abs(speed - cruising) < 0.12*top ...
       & test.angle > deg2rad(22) ...
       & test.angle < deg2rad(138);
end


function ok = is_in_range(cfg, current)
% Leave out readings at the limits of the current sensor.

    limits = cfg.sensor.current_range;

    ok = current > limits(1) + 0.003 & current < limits(2) - 0.003;
end


function [voltage, current, speed] = step_averages(test)
% Average the settled second half of every constant-voltage step.

    edges   = [0; find(diff(test.voltage) ~= 0); numel(test.voltage)];
    n_steps = numel(edges) - 1;

    [voltage, current, speed] = deal(zeros(n_steps, 1));

    for n = 1:n_steps
        half = round(0.5*(edges(n+1) - edges(n)));
        k    = (edges(n) + half + 1 : edges(n+1) - 10)';

        turned  = test.angle(k(end)) - test.angle(k(1));
        elapsed = test.time(k(end)) - test.time(k(1));

        voltage(n) = mean(test.voltage(k));
        current(n) = mean(test.current(k));
        speed(n)   = turned/elapsed;
    end
end
