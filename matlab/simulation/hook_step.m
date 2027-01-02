function [weight, force] = hook_step(weight, mass, angle, speed, cfg, rig, dt)
%HOOK_STEP  The weight on the stand and on the hook, joined by a soft spring.
%
%  The hook doesn't take the whole weight at once. It gives a little as the
%  weight settles into it, so the load builds up over a few degrees, and a fast
%  arm jerks the weight harder than a slow one.
%
%  weight.angle, weight.speed   where the weight is along the hook's path
%  force                        what the hook feels [N]

    radius = cfg.hook_radius;
    rest   = cfg.angle.pickup + rig.hook.late;  % the stand holds it here

    stretch = radius*(angle - weight.angle);
    closing = radius*(speed - weight.speed);

    stretch = max(stretch, 0);                  % the hook can only push up

    % Soft at first touch, then stiffer as the weight settles in
    force = max(rig.hook.stiffness*stretch^2 + rig.hook.damping*stretch*closing, 0);

    pull = (force/mass - cfg.gravity*sin(weight.angle))/radius;

    weight.speed = weight.speed + dt*pull;
    weight.angle = weight.angle + dt*weight.speed;

    if weight.angle <= rest                     % sitting on the stand
        weight.angle = rest;
        weight.speed = max(weight.speed, 0);
    end
end
