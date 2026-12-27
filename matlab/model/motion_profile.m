function move = motion_profile(cfg, from, to, speed)
%MOTION_PROFILE  Move between two angles: speed up, cruise, slow down.

    distance  = abs(to - from);
    direction = sign(to - from);

    ramp_time  = min(cfg.move.ramp_time, distance/speed);
    ramp_accel = speed/ramp_time;
    duration   = distance/speed + ramp_time;

    t = (0:cfg.time_step:duration)';

    speeding_up  = ramp_accel*t;
    slowing_down = ramp_accel*(duration - t);

    v = max(min(min(speed, speeding_up), slowing_down), 0);
    a = ramp_accel*((t < ramp_time) - (t > duration - ramp_time));

    move.angle = from + direction*cumtrapz(t, v);
    move.speed = direction*v;
    move.accel = direction*a;
end
