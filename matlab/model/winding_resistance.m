function resistance = winding_resistance(motor, temperature)
%WINDING_RESISTANCE  Copper resistance rises as the motor warms up.

    resistance = motor.R0*(1 + motor.alpha*(temperature - motor.T0));
end
