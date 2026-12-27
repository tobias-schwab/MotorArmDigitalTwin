function score = swing_metrics(cfg, log)
%SWING_METRICS  Accuracy of one run, measured against the true motion.
%
%  speed_lifting, speed_lowering  RMS speed error, % of the target speed
%  angle_rms, angle_worst         twin's angle error [deg]
%  weight_error                   twin's weight error at the end of the lift [g]
%  noticed_after                  pickup to detection [ms], NaN if never noticed
%  false_alarms                   weight changes reported with nothing to pick up
%  highest_angle                  [deg]
%
%  pickup_change, drop_change     largest speed change at each event, % of target
%  pickup_time, drop_time         until the speed stays within 5% again [ms]

    top_speed = cfg.move.speed;

    cruising = abs(log.target_speed) > 0.99*top_speed;
    lifting  = cruising & log.phase == "lift";
    lowering = cruising & log.phase == "lower";
    moving   = lifting | lowering;


    %% Speed: once a weight is picked up, score only from 0.1 s later

    scored = lifting;
    pickup = find(log.hooked > 0, 1);

    if ~isempty(pickup)
        n       = round(0.1/median(diff(log.time)));
        carried = log.hooked > 0;
        settled = carried & [false(n,1); carried(1:end-n)];
        scored  = lifting & settled;
    end

    speed_error = log.speed - log.target_speed;

    score.speed_lifting  = 100*rms(speed_error(scored))/top_speed;
    score.speed_lowering = 100*rms(speed_error(lowering))/top_speed;


    %% Angle

    angle_error = rad2deg(log.twin_angle - log.angle);

    score.angle_rms     = rms(angle_error(moving));
    score.angle_worst   = max(abs(angle_error(moving)));
    score.highest_angle = rad2deg(max(log.angle));


    %% Weight

    last = find(lifting, 10, 'last');

    score.weight_error = 1e3*(mean(log.twin_hooked(last)) - log.hooked(last(end)));


    %% Detection

    events = unique(log.twin_event(~isnan(log.twin_event)));

    score.noticed_after = NaN;
    score.false_alarms  = 0;

    if isempty(pickup)
        score.false_alarms = numel(events);
    else
        after = events(events >= log.time(pickup) - 1e-9);

        if ~isempty(after)
            score.noticed_after = 1e3*(after(1) - log.time(pickup));
        end
    end


    %% How much the speed is disturbed, counting the first 0.1 s too
    %  These two are for runs of a single swing

    picked_up = cumsum(log.hooked) > 0;
    still_on  = flipud(cumsum(flipud(log.hooked))) > 0;
    put_down  = picked_up & ~still_on;

    [score.pickup_change, score.pickup_time] = disturbance(cfg, log, lifting & picked_up);
    [score.drop_change,   score.drop_time]   = disturbance(cfg, log, lowering & put_down);
end


function [change, time] = disturbance(cfg, log, part)
% Largest speed change after an event, and how long until it stays within 5%.

    if ~any(part)
        change = NaN;
        time   = NaN;
        return
    end

    off = 100*(abs(log.speed(part)) - cfg.move.speed)/cfg.move.speed;

    [~, worst] = max(abs(off));
    last_out   = find(abs(off) > 5, 1, 'last');

    change = off(worst);
    time   = 1e3*cfg.time_step*max([0; last_out]);
end
