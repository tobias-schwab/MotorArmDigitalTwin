function rig = draw_rig(ax, cfg)
%DRAW_RIG  Front view of the rig, drawn from the real part outlines.
%
%  Returns handles that move_rig uses to move the arm, stand and weight.
%  Units are mm, with the origin on the motor shaft.

    outlines = jsondecode(fileread(fullfile(cfg.root, 'cad', 'outlines.json')));
    color    = palette();

    printed = [0.90 0.91 0.93];
    metal   = [0.66 0.68 0.72];

    hold(ax, 'on')
    axis(ax, 'equal')
    axis(ax, 'off')
    xlim(ax, [-52 160])
    ylim(ax, [-160 136])
    ax.Toolbar.Visible = 'off';


    %% Fixed parts

    draw_part(ax, outlines.base,  printed)
    draw_part(ax, outlines.mast,  printed)
    draw_part(ax, outlines.stops, metal)


    %% Path of the hook

    sweep = linspace(cfg.angle.stops(1), cfg.angle.stops(2), 100);
    reach = 1e3*cfg.hook_radius;

    plot(ax, reach*sin(sweep), -reach*cos(sweep), ':', 'Color', color.grey, 'LineWidth', 1)


    %% Arm, drawn horizontal and turned by move_rig

    rig.arm = hgtransform(ax);

    draw_part(rig.arm, outlines.arm, 0.40*color.moonstone + 0.60)
    draw_disc(rig.arm, 0, 0, 2, metal)

    bolt = 1e3*cfg.bolt_radius;
    draw_disc(rig.arm, bolt, 0, 12.5, metal)
    draw_disc(rig.arm, bolt, 0, 4.5, printed)


    %% One stand for each pickup angle, only one shown at a time

    for k = 1:numel(cfg.angle.stands)
        name = sprintf('stand_%.0f', rad2deg(cfg.angle.stands(k)));

        rig.stand(k) = hgtransform(ax);
        draw_part(rig.stand(k), outlines.(name), printed)
    end


    %% Pickup weight

    rig.weight = hgtransform(ax);

    draw_disc(rig.weight, 0, 0, 12.5, color.cardinal)
    draw_disc(rig.weight, 0, 0, 4.5, printed)


    %% Angle, measured from straight down

    plot(ax, [0 0], [0 -52], ':', 'Color', color.grey, 'LineWidth', 1)

    rig.arc   = plot(ax, nan, nan, 'Color', color.cardinal, 'LineWidth', 1.5);
    rig.label = text(ax, 0, 0, '', 'Color', color.cardinal, ...
        'FontSize', 14, 'FontWeight', 'bold', 'HorizontalAlignment', 'center');
end


function draw_part(parent, rings, shade)
% Filled outline with its openings left clear.

    if ~iscell(rings)
        rings = squeeze(num2cell(rings, [2 3]));
        rings = cellfun(@squeeze, rings, 'UniformOutput', false);
    end

    shape = polyshape();

    for k = 1:numel(rings)
        shape = xor(shape, polyshape(rings{k}, 'Simplify', false));
    end

    mesh = triangulation(shape);

    patch('Parent', parent, 'Faces', mesh.ConnectivityList, 'Vertices', mesh.Points, ...
        'FaceColor', shade, 'EdgeColor', 'none')

    [x, y] = boundary(shape);
    line('Parent', parent, 'XData', x, 'YData', y, 'Color', [0.35 0.37 0.42])
end


function draw_disc(parent, x, y, radius, shade)

    rectangle('Parent', parent, 'Curvature', [1 1], ...
        'Position', [x-radius y-radius 2*radius 2*radius], ...
        'FaceColor', shade, 'EdgeColor', [0.35 0.37 0.42])
end
