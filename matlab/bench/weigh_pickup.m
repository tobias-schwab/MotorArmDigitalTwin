function grams = weigh_pickup(cfg, motor, data)
%WEIGH_PICKUP  Work out the weight on the hook from one recorded swing.
%
%  Uses the motor current, the voltage and the controller's own angle. The
%  encoder is not needed.
%
%     torque = gravity + friction + speeding up
%
%  While carrying, everything except the weight on the hook is known.

    friction = cfg.weigh;
    arm      = cfg.arm;

    angle = data.est_angle;
    speed = (data.V_cmd + driver_boost(motor, data.V_cmd) - motor.R0*data.i_A)/motor.K;
    speed = smoothdata(speed, 'movmean', 9);

    accel   = smoothdata(gradient(speed, cfg.time_step), 'movmean', 9);
    inertia = motor.Jr + arm.inertia + cfg.weight.bolted*cfg.bolt_radius^2;

    % Leave out the planned slow-down near the top
    steady = min(125, rad2deg(cfg.angle.travel(2) - cfg.move.speed*cfg.move.ramp_time/2) - 1);

    carrying = data.phase == "lift" ...
             & rad2deg(angle) > rad2deg(cfg.angle.pickup) + 15 ...
             & rad2deg(angle) < steady;

    torque = motor.K*data.i_A - inertia*accel - friction.Tc - friction.b*speed;
    total  = torque(carrying)/(1 + friction.mu);

    own  = arm.mass*arm.cg_radius + cfg.weight.bolted*cfg.bolt_radius;
    pull = cfg.gravity*sin(angle(carrying));

    grams = 1e3*mean(total./pull - own)/cfg.hook_radius;
end
