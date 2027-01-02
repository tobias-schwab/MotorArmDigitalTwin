function catch_found = find_catch(cfg, data, target_speed)
%FIND_CATCH  Look for a sudden slow-down while the arm is lifting.
%
%  target_speed is in deg/s. Returns the slowest point of the lift and the
%  jump in current across it. "caught" means the arm lost over 12% of its speed.

    angle = rad2deg(cfg.angle.stops(1)) + data.enc_count*360/cfg.encoder_counts;
    speed = gradient(smoothdata(angle, 'movmean', 9), cfg.time_step);

    % Only the first half is lifting. Leave out the start and end of the move.

    lifting = (1:height(data))' < height(data)/2 & angle > 30 & angle < 128;
    lift    = find(lifting);

    [slowest, k] = min(speed(lift));
    at_angle     = angle(lift(k));

    before = lifting & angle > at_angle - 8 & angle < at_angle - 2;
    after  = lifting & angle > at_angle     & angle < at_angle + 4;

    catch_found.caught     = slowest < 0.88*target_speed;
    catch_found.angle_deg  = at_angle;
    catch_found.speed_pct  = 100*slowest/target_speed;
    catch_found.current_jump_mA = 1e3*(mean(data.i_A(after)) - mean(data.i_A(before)));
end
