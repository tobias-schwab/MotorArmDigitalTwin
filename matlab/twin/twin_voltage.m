function voltage = twin_voltage(twin, phase, speed, accel, hooked)
%TWIN_VOLTAGE  Voltage to apply next, straight from the motor model.
%
%  speed, accel: motion wanted now
%  hooked:       weight to allow for on the hook [kg]

    cfg   = twin.cfg;
    motor = twin.motor;
    angle = twin.state(1);

    switch phase

        case "press"
            voltage = cfg.move.press_volts;

        case "hold"
            % Friction helps here, so carry the gravity torque only
            gravity = gravity_load(cfg, angle, twin.bolted, hooked);
            current = gravity/motor.K;

            voltage = winding_resistance(motor, twin.temperature)*current ...
                    + brush_drop(motor, current);

        otherwise
            [~, voltage] = predict_drive(cfg, motor, angle, speed, accel, ...
                                         twin.bolted, hooked, twin.temperature);
    end
end
