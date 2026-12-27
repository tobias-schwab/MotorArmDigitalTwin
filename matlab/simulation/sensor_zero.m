function zero = sensor_zero(cfg, rig)
%SENSOR_ZERO  Average reading with the motor off, subtracted from every reading.

    readings = arrayfun(@(~) sense_current(0, cfg, rig), 1:200);

    zero = mean(readings);
end
