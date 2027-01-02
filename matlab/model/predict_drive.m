function [current, voltage] = predict_drive(cfg, motor, angle, speed, accel, ...
                                            bolted, hooked, temperature)
%PREDICT_DRIVE  Current and voltage needed for a given motion and load.

    if nargin < 8
        temperature = motor.T0;
    end

    [gravity, arm_inertia] = gravity_load(cfg, angle, bolted, hooked);

    % Torque balance gives the current
    inertia  = motor.Jr + arm_inertia;
    friction = friction_torque(motor, gravity, speed);

    current = (inertia.*accel + gravity + friction)/motor.K;

    % Resistance, back-EMF and brushes give the voltage
    voltage = winding_resistance(motor, temperature).*current ...
            + motor.K*speed ...
            + brush_drop(motor, current);

    voltage = voltage - driver_boost(motor, voltage);
end
