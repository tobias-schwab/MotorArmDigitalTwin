function [torque, inertia] = gravity_load(cfg, angle, bolted, hooked)
%GRAVITY_LOAD  Gravity torque and inertia of the arm about the motor shaft.
%
%  bolted, hooked: weight at the bolt hole and on the hook [kg]

    arm = cfg.arm;

    moment = arm.mass*arm.cg_radius ...
           + bolted*cfg.bolt_radius ...
           + hooked*cfg.hook_radius;

    torque = cfg.gravity*moment.*sin(angle);

    inertia = arm.inertia ...
            + bolted*cfg.bolt_radius^2 ...
            + hooked*cfg.hook_radius^2;
end
