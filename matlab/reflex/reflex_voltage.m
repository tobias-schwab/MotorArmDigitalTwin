function [voltage, reflex] = reflex_voltage(reflex, phase, speed, accel, temperature)
%REFLEX_VOLTAGE  Voltage from the change in current, without knowing the weight.
%
%  At a steady speed the back-EMF does not change, so V = R*i + K*w + Vd
%  leaves only
%
%      change in voltage = R * change in current
%
%  plus the brush drop, which flips if the current changes direction.

    cfg        = reflex.cfg;
    motor      = reflex.motor;
    resistance = winding_resistance(motor, temperature);

    lost_to = @(current) resistance*current + brush_drop(motor, current);

    switch phase

        case "press"
            reflex.settled = 0;
            voltage        = cfg.move.press_volts;

        case "hold"
            reflex.settled = 0;
            gravity        = gravity_load(cfg, reflex.angle, reflex.bolted, 0);
            voltage        = lost_to(gravity/motor.K);

        otherwise
            % What the change in current calls for
            change = lost_to(reflex.current) - lost_to(reflex.expected);

            % Most of it goes back at once and the rest over a few steps.
            % Giving all of it back at once makes the speed ring.
            fast = cfg.reflex.fast;
            pace = cfg.time_step/cfg.reflex.settle_time;

            reflex.settled = reflex.settled + pace*(change - reflex.settled);

            % Voltage for the empty arm, plus the correction
            [reflex.expected, empty_arm] = predict_drive(cfg, motor, reflex.angle, ...
                speed, accel, reflex.bolted, 0, temperature);

            if reflex.plain                     % no model: only the speed's back-EMF
                reflex.expected = 0;
                empty_arm       = motor.K*speed;
                empty_arm       = empty_arm - driver_boost(motor, empty_arm);
            end

            correction = fast*change + (1 - fast)*reflex.settled;

            % A weight can only pull the arm down, so lowering never needs much
            % extra push. Without this limit, touching the stop early makes the
            % current rise, which raises the voltage, which raises the current.
            if phase == "lower"
                correction = max(correction, -0.3);
            end

            voltage = empty_arm + correction;

            reflex.target = speed;

            if reflex.learning && phase == "lift"
                ahead   = rad2deg(reflex.angle + speed*cfg.learn.lead_time);
                voltage = voltage + reflex.memory(min(max(round(ahead), 1), 180));
            end
    end
end
