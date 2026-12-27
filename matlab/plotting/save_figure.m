function save_figure(folder, name)
%SAVE_FIGURE  Tidy the current figure and save it as a PNG.

    axes_found = findall(gcf, 'Type', 'axes');

    set(axes_found, 'FontSize', 10, 'Box', 'off')
    exportgraphics(gcf, fullfile(folder, name + ".png"), 'Resolution', 150)
end
