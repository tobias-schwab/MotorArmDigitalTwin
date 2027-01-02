function volts = driver_boost(motor, voltage)
%DRIVER_BOOST  Extra voltage the BTS7960 adds to what was asked for.
%
%  It switches off later than it switches on, so every pulse comes out a
%  little long. The extra always points the same way as the voltage. It fades
%  out below 0.2 V, so there is no jump at zero.

    if isfield(motor, 'boost')
        volts = motor.boost*min(max(voltage/0.2, -1), 1);
    else
        volts = zeros(size(voltage));           % the simulated motor has none
    end
end
