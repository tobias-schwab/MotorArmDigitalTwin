function mark_time(t, label)
%MARK_TIME  Dotted vertical line at time t, with an optional label.

    marker = xline(t, ':', 'HandleVisibility', 'off');

    if nargin > 1
        marker.Label                  = label;
        marker.LabelOrientation       = 'horizontal';
        marker.LabelVerticalAlignment = 'top';
    end
end
