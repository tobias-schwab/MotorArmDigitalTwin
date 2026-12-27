function current = sense_current(true_current, cfg, rig)
%SENSE_CURRENT  Current as the Nano reads it, with the sensor's errors.

    sensor = cfg.sensor;

    % Sensor output around its zero level
    volts = true_current*sensor.volts_per_amp;
    noise = rig.sensor_noise/sqrt(sensor.readings)*randn;

    volts = volts*rig.sensor_gain ...
          + rig.sensor_curve*volts^2 ...
          + rig.sensor_offset ...
          + noise;

    % Output limits
    limits = sensor.output_range - sensor.zero_volts;
    volts  = min(max(volts, limits(1)), limits(2));

    % Rounding. This assumes averaging also makes the steps finer. Accuracy is
    % the same without that help, so it is not a critical assumption.
    step  = sensor.adc_step/sensor.readings;
    volts = round(volts/step)*step;

    current = volts/sensor.volts_per_amp;
end
