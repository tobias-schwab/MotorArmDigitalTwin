function current = commutation_ripple(cfg, motor, angle, direction)
%COMMUTATION_RIPPLE  Current ripple from the brushes switching coils.
%
%  It repeats 6 times per motor turn. Its size does not depend on the load,
%  and it shifts when the motor turns the other way (direction = +1 or -1).

    phase = cfg.ripple_per_turn*angle;
    size_ = motor.commutation;

    current = (size_(1) + size_(3)*direction).*cos(phase) ...
            + (size_(2) + size_(4)*direction).*sin(phase);
end
