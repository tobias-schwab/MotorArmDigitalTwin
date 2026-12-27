function fig = explore_motorarm()
%EXPLORE_MOTORARM  Move the arm with a slider and follow it on every graph.
%
%  Run this after main_motorarm, which fits the motor.
%
%  Arm angle   moves the arm along its simulated swing
%  Weight      changes the weight waiting on the stand
%  Stand       changes where the arm picks it up
%  Play        runs the whole swing, lifting then lowering

    addpath(genpath(fileparts(mfilename('fullpath'))))

    cfg   = motorarm_config();
    motor = load_fitted_motor(cfg);
    rig   = hidden_motor();


    %% What is being shown

    weight    = cfg.weight.pickup;              % [kg]
    stand     = cfg.angle.pickup;               % [rad]
    direction = "lift";                         % half of the swing the slider follows
    swing     = table();                        % simulated swing, filled by simulate()
    row       = 1;                              % time step on show
    playing   = false;


    %% Window

    fig = uifigure('Name', 'MotorArmDigitalTwin explorer', 'Position', [60 60 1240 760], 'Color', 'w');

    if isprop(fig, 'Theme')
        theme(fig, 'light')
    end

    window = uigridlayout(fig, [1 2]);
    window.ColumnWidth     = {'1x', '1.2x'};
    window.Padding         = [20 16 20 16];
    window.ColumnSpacing   = 24;
    window.BackgroundColor = 'w';

    left = uigridlayout(window, [3 1]);
    left.RowHeight       = {24, '1x', 212};
    left.Padding         = [0 0 0 0];
    left.BackgroundColor = 'w';

    status  = uilabel(left, 'Tag', 'status', 'FontSize', 15, 'FontWeight', 'bold');
    drawing = draw_rig(uiaxes(left), cfg);

    controls = add_controls(left);
    graphs   = add_graphs(window);

    simulate()
    go_to(deg2rad(60))


    %% Actions

    function simulate()
    % Run the swing again with the chosen weight and stand.

        run   = run_swings(cfg, motor, rig, waiting=weight, stand=stand);
        swing = run(run.phase ~= "press", :);
        row   = min(row, height(swing));

        for graph = graphs
            for part = ["lift" "lower"]
                half = swing(swing.phase == part, :);
                set(graph.(part), 'XData', rad2deg(half.angle), 'YData', graph.value(half))
            end

            graph.pickup.Value   = rad2deg(stand);
            graph.pickup.Visible = weight > 0;
        end
    end


    function go_to(angle)
    % Show the moment the arm is closest to this angle, in the chosen direction.

        rows         = find(swing.phase == direction);
        [~, closest] = min(abs(swing.angle(rows) - angle));

        row = rows(closest);
        show()
    end


    function show()
    % Draw the current moment in the diagram and on every graph.

        now     = swing(row,:);
        angle   = rad2deg(now.angle);
        on_hook = now.hooked > 0;

        move_rig(drawing, cfg, now.angle, stand, weight, on_hook)

        for graph = graphs
            value = graph.value(now);

            set(graph.point, 'XData', angle, 'YData', value)
            graph.cursor.Value       = angle;
            graph.axes.Title.String  = sprintf(graph.title, value);
        end

        status.Text = describe(now.phase, on_hook);
    end


    function text = describe(phase, on_hook)

        doing = struct('lift', 'Lifting', 'hold', 'Holding at the top', 'lower', 'Lowering');

        if weight == 0
            where = 'no added weight';
        elseif on_hook
            where = sprintf('%.0f g on the hook', 1e3*weight);
        else
            where = sprintf('%.0f g on the stand', 1e3*weight);
        end

        text = sprintf('%s, %s', doing.(phase), where);
    end


    function play()
    % Run from here to the end of the swing, or stop if already running.

        if playing
            playing = false;
            return
        end

        if row >= height(swing)
            row = 1;
        end

        playing              = true;
        controls.play.Text   = 'Pause';
        from                 = swing.time(row);
        clock                = tic;

        while playing
            t       = from + toc(clock)*controls.pace.Value;
            row     = find(swing.time <= t, 1, 'last');
            playing = row < height(swing);

            show()
            follow_with_slider()
            drawnow

            if ~isvalid(fig)
                return
            end
        end

        controls.play.Text = 'Play';
    end


    function follow_with_slider()
    % Keep the angle slider and the direction in step with the arm.

        limits = controls.angle.Limits;

        controls.angle.Value = min(max(rad2deg(swing.angle(row)), limits(1)), limits(2));

        if swing.phase(row) ~= "hold"
            direction                = swing.phase(row);
            controls.direction.Value = direction;
        end
    end


    %% Control callbacks

    function drag_angle(event)
        playing = false;
        go_to(deg2rad(event.Value))
    end


    function choose_direction(event)
        playing   = false;
        direction = event.Value;
        go_to(deg2rad(controls.angle.Value))
    end


    function choose_weight(event)
        weight = 1e-3*round(event.Value);
        simulate()
        show_same_place()
    end


    function choose_stand(event)
        [~, k] = min(abs(rad2deg(cfg.angle.stands) - event.Value));
        stand  = cfg.angle.stands(k);
        simulate()
        show_same_place()
    end


    function show_same_place()
    % After a new simulation, stay at the same angle unless the swing is playing.

        if playing
            show()
        else
            go_to(deg2rad(controls.angle.Value))
        end
    end


    %% Building the window

    function controls = add_controls(parent)

        grid = uigridlayout(parent, [4 2]);
        grid.RowHeight       = {48, 48, 48, 30};
        grid.ColumnWidth     = {112, '1x'};
        grid.RowSpacing      = 8;
        grid.Padding         = [0 0 14 0];
        grid.BackgroundColor = 'w';

        limits = rad2deg([cfg.angle.stops(1) cfg.angle.travel(2)]);
        stands = rad2deg(cfg.angle.stands);

        uilabel(grid, 'Text', 'Arm angle (deg)');
        controls.angle = uislider(grid, 'Tag', 'angle', ...
            'Limits', limits, 'Value', 60, 'MajorTicks', 20:20:140, 'MinorTicks', [], ...
            'ValueChangingFcn', @(~, event) drag_angle(event), ...
            'ValueChangedFcn',  @(~, event) drag_angle(event));

        uilabel(grid, 'Text', 'Weight (g)');
        controls.weight = uislider(grid, 'Tag', 'weight', ...
            'Limits', [0 60], 'Value', 1e3*weight, 'MajorTicks', 0:10:60, 'MinorTicks', [], ...
            'ValueChangingFcn', @(~, event) choose_weight(event), ...
            'ValueChangedFcn',  @(~, event) choose_weight(event));

        uilabel(grid, 'Text', 'Stand (deg)');
        controls.stand = uislider(grid, 'Tag', 'stand', ...
            'Limits', stands([1 end]), 'Value', rad2deg(stand), 'Step', 30, ...
            'MajorTicks', stands, 'MinorTicks', [], ...
            'ValueChangedFcn', @(~, event) choose_stand(event));

        controls.play = uibutton(grid, 'Tag', 'play', 'Text', 'Play', ...
            'ButtonPushedFcn', @(~, ~) play());

        choices = uigridlayout(grid, [1 2]);
        choices.Padding         = [0 0 0 0];
        choices.BackgroundColor = 'w';

        controls.direction = uidropdown(choices, 'Tag', 'direction', ...
            'Items', {'Lifting', 'Lowering'}, 'ItemsData', ["lift" "lower"], ...
            'ValueChangedFcn', @(~, event) choose_direction(event));

        controls.pace = uidropdown(choices, 'Tag', 'pace', ...
            'Items', {'Real time', 'Half speed', 'Quarter speed'}, ...
            'ItemsData', [1 0.5 0.25], 'Value', 0.5);
    end


    function graphs = add_graphs(parent)

        panel = uipanel(parent, 'BorderType', 'none', 'BackgroundColor', 'w');
        tiles = tiledlayout(panel, 4, 1, 'TileSpacing', 'compact', 'Padding', 'compact');

        graphs = [ ...
            add_graph(tiles, 'Speed: %.0f deg/s',  [-170 130], @(log) rad2deg(log.speed))
            add_graph(tiles, 'Current: %.0f mA',   [-150 320], @(log) 1e3*log.current)
            add_graph(tiles, 'Voltage: %.2f V',    [-3 5],     @(log) log.voltage)
            add_graph(tiles, 'Weight sensed from current: %.0f g', [-5 75], ...
                      @(log) 1e3*log.twin_hooked)]';

        xlabel(tiles, 'Arm angle from straight down (deg)', 'FontSize', 11)

        legend(graphs(1).axes, [graphs(1).lift graphs(1).lower], ...
            'Location', 'southwest', 'Orientation', 'horizontal', 'Box', 'off')
    end
end


function graph = add_graph(parent, title_format, limits, value)
% One graph against arm angle, with a cursor and a point that follow the arm.

    color = palette();
    ax    = nexttile(parent);

    hold(ax, 'on')
    grid(ax, 'on')
    xlim(ax, [10 142])
    ylim(ax, limits)

    ax.FontSize                 = 11;
    ax.TitleHorizontalAlignment = 'left';
    ax.Toolbar.Visible          = 'off';

    graph.axes  = ax;
    graph.title = title_format;
    graph.value = value;                        % picks this graph's numbers from a log

    graph.pickup = xline(ax, 75, ':', 'pickup', ...
        'LabelOrientation', 'horizontal', 'Color', color.grey);
    graph.cursor = xline(ax, 75, 'Color', color.grey);

    graph.lift = plot(ax, nan, nan, ...
        'Color', color.cardinal, 'LineWidth', 1.8, 'DisplayName', 'Lifting');
    graph.lower = plot(ax, nan, nan, ...
        'Color', color.moonstone, 'LineWidth', 1.8, 'DisplayName', 'Lowering');

    graph.point = plot(ax, nan, nan, 'o', 'MarkerSize', 10, ...
        'MarkerFaceColor', color.charcoal, 'MarkerEdgeColor', 'w', 'LineWidth', 1.5);
end


function motor = load_fitted_motor(cfg)
% The motor main_motorarm fitted from the bench tests.

    file = fullfile(cfg.root, 'data', 'fit_sim.mat');

    assert(isfile(file), 'Run main_motorarm first, so there is a fitted motor to use.')

    motor = load(file).motor;
end
