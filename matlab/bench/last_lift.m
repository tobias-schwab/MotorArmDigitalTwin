function data = last_lift(data, lifts)
%LAST_LIFT  Keep only the last up-and-down of a sweep with several lifts.
%
%  Pressing on the lower stop pushes the play in the arm's drive one way. It
%  snaps back during the first lift, which slows the arm for a moment. Later
%  lifts are clean, because gravity keeps pulling the same way.

    pause_rows = 60;                            % 0.3 s wait between lifts
    one_lift   = (height(data) - (lifts - 1)*pause_rows)/lifts;

    data     = data(end-one_lift+1:end, :);
    data.t_s = data.t_s - data.t_s(1);
end
