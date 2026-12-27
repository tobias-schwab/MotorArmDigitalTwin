function show_sensitivity(cfg, motor, figures)
%SHOW_SENSITIVITY  Where along the swing can the twin sense weight at all?

    angle = (12:140)';

    % Extra current for 10 g on the hook, before friction
    torque  = cfg.gravity*cfg.hook_radius*0.010*sind(angle);
    current = 1e3*torque/motor.K;

    color = palette();

    new_figure('Sensitivity', [900 330]);
    new_panel(1, 1, 1)

    plot(angle, current*(1 + motor.mu_up), ...
        'Color', color.cardinal, 'LineWidth', 2, 'DisplayName', 'Lifting')
    plot(angle, current*(1 - motor.mu_dn), ...
        'Color', color.moonstone, 'LineWidth', 2, 'DisplayName', 'Lowering')

    stands = rad2deg(cfg.angle.stands);
    xline(stands, ':', compose('%.0f deg stand', stands), ...
        'LabelOrientation', 'horizontal', 'HandleVisibility', 'off')

    title('Added weight is hard to sense near vertical')
    xlabel('Arm angle from straight down (deg)')
    ylabel('Extra current per 10 g (mA)')
    ylim([0 26])
    legend('Location', 'south', 'Box', 'off')

    save_figure(figures, "5_sensing_sensitivity")
end
