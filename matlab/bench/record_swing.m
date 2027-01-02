function [data, info] = record_swing(nano, cfg, mode, folder, swings)
%RECORD_SWING  Swing the real arm without the encoder, and save what happened.
%
%  THIS POWERS THE MOTOR. Run send_model first.
%
%  mode
%    "ignore"        no correction
%    "ir"            plain IR compensation
%    "reflex"        current only, with the fitted model
%    "selfcorrect"   the same, and allows for a warm motor by reading its
%                    resistance each time the arm presses on the stop
%    "learn"         the same, and improves from one lift to the next. It keeps
%                    what it learned until run_on_nano(nano, cfg, "forget")
%
%  The encoder is recorded as a check.

    arguments
        nano
        cfg
        mode   (1,1) string {mustBeMember(mode, ["ignore" "ir" "reflex" "selfcorrect" "learn"])}
        folder (1,1) string
        swings (1,1) double = 1
    end

    number = find(mode == ["ignore" "ir" "reflex" "selfcorrect" "learn"]) - 1;

    [data, info] = run_on_nano(nano, cfg, sprintf('swing %d %d', number, swings));

    if ~isfolder(folder)
        mkdir(folder)
    end

    % Stopped runs are saved too: they show what went wrong

    run  = numel(dir(fullfile(folder, mode + "_*.csv"))) + 1;
    file = compose("%s_%02d.csv", mode, run);

    writetable(data, fullfile(folder, file))

    fprintf('%s: %s, highest angle %.1f deg, peak current %.3f A, late steps %d\n', ...
        file, info.result, 10 + max(data.enc_count)*360/cfg.encoder_counts, ...
        max(abs(data.i_A)), info.late)
end
