function volts = brush_drop(motor, current)
%BRUSH_DROP  Voltage lost at the brushes.
%
%  This is Vd*sign(current), smoothed over about 10 mA so it has no jump at zero.

    volts = motor.Vd*tanh(current/0.01);
end
