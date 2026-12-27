function reflex = reflex_step(reflex, phase, voltage, current, temperature)
%REFLEX_STEP  Take in one voltage and one current reading.

    cfg   = reflex.cfg;
    motor = reflex.motor;

    switch phase

        case "press"
            % The stop is a known angle, and the next move starts from rest
            reflex.angle    = cfg.angle.stops(1);
            reflex.current  = 0;
            reflex.expected = 0;

        case "hold"
            reflex.current  = 0;
            reflex.expected = 0;

        otherwise
            % Follow the angle by adding up the speed seen in the back-EMF
            resistance = winding_resistance(motor, temperature);
            back_emf   = voltage - resistance*current - brush_drop(motor, current);

            angle = reflex.angle + cfg.time_step*back_emf/motor.K;

            reflex.angle   = min(max(angle, cfg.angle.stops(1)), cfg.angle.stops(2));
            reflex.current = current;
    end
end
