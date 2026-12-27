function move_rig(rig, cfg, angle, stand, weight, on_hook)
%MOVE_RIG  Put the drawing from draw_rig in a new position.
%
%  angle:   arm angle from straight down [rad]
%  stand:   pickup angle of the stand in use [rad]
%  weight:  pickup weight [kg], zero hides it
%  on_hook: true when the arm is carrying it

    % The arm is drawn horizontal, which is 90 deg
    rig.arm.Matrix = makehgtform('zrotate', angle - pi/2);

    for k = 1:numel(rig.stand)
        rig.stand(k).Visible = abs(cfg.angle.stands(k) - stand) < 1e-6;
    end

    if on_hook
        held_at = angle;
    else
        held_at = stand;
    end

    reach = 1e3*cfg.hook_radius;

    rig.weight.Matrix  = makehgtform('translate', [reach*sin(held_at) -reach*cos(held_at) 0]);
    rig.weight.Visible = weight > 0;

    % Angle arc and its label
    arc = linspace(0, angle, 40);
    set(rig.arc, 'XData', 46*sin(arc), 'YData', -46*cos(arc))

    if angle > deg2rad(40)
        label_at = angle/2;                     % inside the arc
    else
        label_at = angle + deg2rad(25);         % no room there, so beside the arm
    end

    rig.label.String   = sprintf('%.0f\\circ', rad2deg(angle));
    rig.label.Position = [64*sin(label_at) -64*cos(label_at) 0];
end
