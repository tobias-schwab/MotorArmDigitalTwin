function twin = twin_on_stop(twin, voltage, current, rezero)
%TWIN_ON_STOP  Use the lower stop as a free reference on every swing.
%
%  Call this once per time step while the arm presses on the stop. There the
%  speed is zero and the angle is known. V/i also gives the resistance, and
%  so the winding temperature.

    cfg   = twin.cfg;
    motor = twin.motor;

    % Nothing is moving and nothing is on the hook
    twin.state(2:3) = 0;
    twin.trusted    = 0;
    twin.P(3,3)     = 0.002^2;

    % Average the current over the second half of the press
    n_press  = round(cfg.move.press_time/cfg.time_step);
    n_settle = n_press/2;

    twin.press_count = twin.press_count + 1;

    if twin.press_count > n_settle
        twin.press_current = twin.press_current + current;
    end

    if twin.press_count < n_press
        return
    end

    % End of the press: reset the angle and the temperature
    if rezero
        twin.state(1) = cfg.angle.stops(1);
        twin.P(1,:)   = 0;
        twin.P(:,1)   = 0;
        twin.P(1,1)   = deg2rad(0.5)^2;

        mean_current = twin.press_current/(n_press - n_settle);
        resistance   = (voltage + driver_boost(motor, voltage) ...
                     - brush_drop(motor, mean_current))/mean_current;
        measured     = motor.T0 + (resistance/motor.R0 - 1)/motor.alpha;

        if twin.homed
            trust = 0.5;                        % later presses: smooth out the noise
        else
            trust = 1;                          % first press: take it as it is
        end

        twin.temperature = twin.temperature + trust*(measured - twin.temperature);
        twin.homed       = true;
    end

    twin.press_count   = 0;
    twin.press_current = 0;
end
