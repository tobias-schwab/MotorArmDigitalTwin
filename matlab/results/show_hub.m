function show_hub(cfg, figures)
%SHOW_HUB  How the jolt during lifting was traced to play in the hub.

    bench   = fullfile(cfg.root, 'data', 'real');
    repeats = fullfile(bench, 'repeats');
    color   = palette();

    new_figure('Hub', [1150 360]);


    %% Where the jolt happens, for four weights bolted to the arm

    new_panel(1, 3, 1)

    groups = {21.6, 'hub_tightened', '*_90degs.csv'
              26.9, 'hub_tightened_27g', '*_90degs.csv'
              32.5, 'hub_tightened_32g', '*_90degs.csv'};

    for g = 1:3
        files = dir(fullfile(repeats, groups{g,2}, groups{g,3}));

        for file = files'
            plot(groups{g,1}, jolt_angle(cfg, readtable(fullfile(file.folder, file.name))), ...
                'o', 'Color', color.cardinal, 'LineWidth', 1.4, 'MarkerSize', 7)
        end
    end

    plot(38.0, jolt_angle(cfg, readtable(fullfile(bench, '20_sweep.csv'))), ...
        's', 'Color', color.cardinal, 'LineWidth', 1.4, 'MarkerSize', 8)

    title('More weight, earlier jolt')
    xlabel('Weight bolted to the arm (g)')
    ylabel('Arm angle at the jolt (deg)')
    xlim([18 42])
    ylim([30 60])


    %% Four lifts in a row, before and after the longer screw

    folders = ["multi_lift_27g" "after_adjustment_27g"];
    titles  = ["Before: only the first lift jolts" "After a longer set screw"];

    for k = 1:2
        new_panel(1, 3, 1 + k)

        data = readtable(fullfile(repeats, folders(k), '4_lifts_90degs.csv'));

        for lift = [2 3 4 1]
            [angle, current] = one_lift(cfg, data, lift);

            if lift == 1
                plot(angle, current, 'Color', color.cardinal, 'LineWidth', 2.5, ...
                    'DisplayName', 'Lift 1')
            elseif lift == 2
                plot(angle, current, 'Color', color.moonstone, 'LineWidth', 1.4, ...
                    'DisplayName', 'Lifts 2, 3 and 4')
            else
                plot(angle, current, 'Color', color.moonstone, 'LineWidth', 1.4, ...
                    'HandleVisibility', 'off')
            end
        end

        title(titles(k))
        xlabel('Arm angle (deg)')
        ylabel('Motor current (mA)')
        xlim([26 120])
        ylim([40 110])
    end

    legend('Location', 'southeast', 'Box', 'off')

    save_figure(figures, "hub")
end


function angle_at = jolt_angle(cfg, data)
% The slowest point of the lift between 30 and 70 degrees

    angle = 10 + data.enc_count*360/cfg.encoder_counts;
    speed = gradient(smoothdata(angle, 'movmean', 9), cfg.time_step);

    lift   = find((1:height(data))' < height(data)/2 & angle > 30 & angle < 70);
    [~, k] = min(speed(lift));

    angle_at = angle(lift(k));
end


function [angle, current] = one_lift(cfg, data, lift)
% Current against angle for one of four lifts, averaged every degree

    pause_rows = 60;
    rows       = (height(data) - 3*pause_rows)/4;
    first      = (lift - 1)*(rows + pause_rows);
    part       = data(first + (1:floor(rows/2) - 30), :);

    measured = 10 + part.enc_count*360/cfg.encoder_counts;
    angle    = 26:120;
    current  = arrayfun(@(a) 1e3*mean(part.i_A(abs(measured - a) <= 1.5)), angle);
end
