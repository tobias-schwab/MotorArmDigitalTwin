function twin = twin_step(twin, voltage, current, target_speed)
%TWIN_STEP  Update the twin from one voltage and one current. No encoder.
%
%  Speed comes from the back-EMF:  w = (V - R*i - Vd)/K
%
%  Hook weight comes from the torque balance: motor torque that the arm,
%  friction and acceleration cannot explain must be extra weight.
%
%  A Kalman filter combines the two.

    cfg   = twin.cfg;
    motor = twin.motor;
    dt    = cfg.time_step;

    twin.time = twin.time + dt;

    moving     = abs(target_speed) > 0.2 && abs(twin.state(2)) > 0.2;
    resistance = winding_resistance(motor, twin.temperature);

    twin = warm_up(twin, current, resistance, dt);

    % 1. Predict from the torque balance
    if moving
        twin = predict_moving(twin, current, dt);
    else
        twin = predict_still(twin, dt);
    end

    % 2. Compare with the speed seen in the back-EMF
    measured = (voltage + driver_boost(motor, voltage) ...
             - resistance*current - brush_drop(motor, current))/motor.K;
    noise    = 0.07^2;
    surprise = measured - twin.state(2);

    % 3. React fast if the weight has suddenly changed
    twin = detect_weight_change(twin, surprise, noise, moving);

    % 4. Correct
    gain = twin.P(:,2)/(twin.P(2,2) + noise);

    twin.state = twin.state + gain*surprise;
    twin.P     = twin.P - gain*twin.P(2,:);
    twin.P     = (twin.P + twin.P')/2;

    twin.state(1) = clamp(twin.state(1), cfg.angle.stops);
    twin.state(3) = clamp(twin.state(3), [0 0.15]);

    % 5. Only act on the weight once it is known to within 10 g
    if sqrt(twin.P(3,3)) < 0.010
        twin.trusted = twin.state(3);
    end
end


function twin = warm_up(twin, current, resistance, dt)
% Winding temperature from the electrical heating.

    motor  = twin.motor;
    heat   = current^2*resistance;
    cooled = (twin.temperature - motor.T0)/motor.Rth;

    twin.temperature = twin.temperature + dt/motor.Cth*(heat - cooled);
end


function twin = predict_moving(twin, current, dt)
% Step the torque balance forward while the arm is moving.

    cfg   = twin.cfg;
    motor = twin.motor;

    angle  = twin.state(1);
    speed  = twin.state(2);
    hooked = twin.state(3);

    [gravity, arm_inertia] = gravity_load(cfg, angle, twin.bolted, hooked);

    inertia   = arm_inertia + motor.Jr;
    direction = sign(speed);

    % Load friction makes gravity feel heavier when lifting, lighter when lowering
    if direction*gravity > 0
        felt = 1 + direction*motor.mu_up;
    else
        felt = 1 + direction*motor.mu_dn;
    end

    accel = (motor.K*current - gravity*felt - direction*motor.Tc - motor.b*speed)/inertia;

    % How the acceleration changes with angle, speed and hook weight
    per_angle  = gravity/tan(angle);
    per_weight = cfg.gravity*cfg.hook_radius*sin(angle);

    F = [1                            dt                       0
         -dt*felt*per_angle/inertia   1 - dt*motor.b/inertia   -dt*felt*per_weight/inertia
         0                            0                        1];

    drift = diag([2e-5 0.03 3e-4].^2);

    twin.state = [angle + dt*speed; speed + dt*accel; hooked];
    twin.P     = F*twin.P*F' + drift;
end


function twin = predict_still(twin, dt)
% Friction hides the load when the arm is still, so learn nothing about it.

    F = [1 dt 0
         0 1  0
         0 0  1];

    drift = diag([2e-5 0.4 0].^2);

    twin.state(1) = twin.state(1) + dt*twin.state(2);
    twin.P        = F*twin.P*F' + drift;
end


function twin = detect_weight_change(twin, surprise, noise, moving)
% A sudden weight change shows up as speed errors that all point the same way.
% Two running sums, one per direction, catch it without reacting to single
% noisy readings.

    if ~moving || twin.time <= twin.wait_until
        twin.evidence = [0 0];
        return
    end

    z = surprise/sqrt(twin.P(2,2) + noise);

    twin.evidence = max(0, twin.evidence + [z -z] - 0.6);

    if any(twin.evidence > 7)
        % Forget the old weight and speed, and let the next readings set them
        twin.P = diag([twin.P(1,1) 0.6^2 0.06^2]);

        twin.evidence   = [0 0];
        twin.last_event = twin.time;
        twin.wait_until = twin.time + 0.12;
    end
end


function x = clamp(x, limits)

    x = min(max(x, limits(1)), limits(2));
end
