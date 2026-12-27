function color = palette()
%PALETTE  The colors used in every figure.

    color.cardinal  = [0.62 0.11 0.17];         % the twin
    color.moonstone = [0.29 0.58 0.70];         % what it is compared with
    color.charcoal  = [0.25 0.26 0.29];         % a third series
    color.grey      = [0.65 0.65 0.67];         % background and reference

    color.series = [color.cardinal; color.moonstone; color.charcoal];
end
