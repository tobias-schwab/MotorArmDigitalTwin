function torque = friction_torque(motor, gravity, speed)
%FRICTION_TORQUE  Gearbox friction, always opposing the motion.
%
%  Part of it grows with the load on the gears, and that part is larger
%  when lifting (mu_up) than when lowering (mu_dn).

    direction = sign(speed);
    lifting   = direction.*gravity > 0;

    mu = motor.mu_dn + (motor.mu_up - motor.mu_dn).*lifting;

    torque = direction.*(motor.Tc + motor.b*abs(speed) + mu.*abs(gravity));
end
