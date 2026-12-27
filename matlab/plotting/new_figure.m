function fig = new_figure(name, pixels)
%NEW_FIGURE  White figure of a given [width height] in pixels.

    fig = figure('Name', name, 'Color', 'w', 'Position', [80 80 pixels]);

    if isprop(fig, 'Theme')
        theme(fig, 'light')
    end
end
