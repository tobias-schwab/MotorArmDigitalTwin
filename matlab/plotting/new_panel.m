function new_panel(rows, columns, index)
%NEW_PANEL  Start a plot with a grid, ready for several lines.

    subplot(rows, columns, index)
    hold on
    grid on
end
