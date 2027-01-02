function score = score_swing(cfg, data)
%SCORE_SWING  Judge one swing from its encoder counts.
%
%  Works the same way on real swings and on simulated ones turned into counts,
%  so the two can be compared fairly. Speeds are in % of the target.

    target = rad2deg(cfg.move.speed);
    stand  = rad2deg(cfg.angle.pickup);

    % The arm slows down on purpose near the top, earlier when it is faster
    steady = min(125, rad2deg(cfg.angle.travel(2)) - target*cfg.move.ramp_time/2 - 1);

    angle  = 10 + data.enc_count*360/cfg.encoder_counts;
    speed  = 100*gradient(smoothdata(angle, 'movmean', 7), cfg.time_step)/target;

    lift  = data.phase == "lift";
    lower = data.phase == "lower";


    %% Pickup: the moment the current rises by 40 mA and stays up for 25 ms
    %  The hook can brush the weight just before it takes the load

    usual  = mean(data.i_A(lift & angle > stand - 20 & angle < stand - 5));
    loaded = data.i_A > usual + 0.040;
    lasts  = movmin(double(loaded), [0 4]) == 1;
    caught = find(lift & angle > stand - 5 & lasts, 1);

    score.top_deg = max(angle);
    score.picked_up = ~isempty(caught);

    if ~score.picked_up
        [score.pickup_deg, score.dip_pct, score.back_ms, score.carry_pct, ...
         score.carry_down_pct, score.after_pct] = deal(NaN);
        score.trace = nan(1, 101);
        return
    end

    score.pickup_deg = angle(caught);

    after = (caught:min(caught + 60, numel(speed)))';
    after = after(lift(after) & angle(after) < steady);

    score.dip_pct = min(speed(after)) - 100;

    slow = find(speed(after) < 90, 1, 'last');  % until it stays within 10%
    fast = find(movmean(speed(after), 5) >= 90 & (1:numel(after))' > 8, 1);

    if isempty(fast)
        fast = slow;
    end

    score.back_ms = 1e3*cfg.time_step*(fast - 1);


    %% Steady speed with the weight, going up and down, and after drop-off

    score.carry_pct      = mean(speed(lift  & angle > max(95, stand + 13) & angle < steady)) - 100;
    score.carry_down_pct = mean(-speed(lower & angle > max(85, stand + 8) & angle < 120)) - 100;
    score.after_pct      = mean(-speed(lower & angle > 25 & angle < min(65, stand - 8))) - 100;


    %% Speed from 100 ms before the pickup to 400 ms after it, for averaging

    window = caught + (-20:80);
    window = min(max(window, 1), numel(speed));

    score.trace = speed(window)';
end
