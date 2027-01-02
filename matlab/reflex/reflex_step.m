function reflex = reflex_step(reflex, phase, voltage, current, temperature)
%REFLEX_STEP  Take in one voltage and one current reading.

    cfg   = reflex.cfg;
    motor = reflex.motor;

    switch phase

        case "press"
            if reflex.learning && any(reflex.visits)
                reflex = learn_from_lift(reflex);
            end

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
            back_emf   = voltage + driver_boost(motor, voltage) ...
                       - resistance*current - brush_drop(motor, current);

            angle = reflex.angle + cfg.time_step*back_emf/motor.K;

            reflex.angle   = min(max(angle, cfg.angle.stops(1)), cfg.angle.stops(2));
            reflex.current = current;

            % Past 125 degrees the arm slows down on purpose
            if reflex.learning && phase == "lift" && angle < deg2rad(125)
                here = round(rad2deg(angle));

                reflex.missed(here) = reflex.missed(here) + reflex.target - back_emf/motor.K;
                reflex.visits(here) = reflex.visits(here) + 1;
            end
    end
end
