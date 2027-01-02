function volts = driver_output(rig, voltage)
%DRIVER_OUTPUT  Voltage the BTS7960 really puts out for a commanded voltage.
%
%  Above 0.4 V it adds a fixed boost. Below 0.2 V the pulses are too short and
%  nothing comes out. In between it recovers. Measured at 4 kHz.

    volts = voltage + driver_boost(rig, voltage);

    if isfield(rig, 'dead_zone')
        passed = (abs(voltage) - rig.dead_zone(1))/diff(rig.dead_zone);

        volts = volts*min(max(passed, 0), 1);
    end
end
