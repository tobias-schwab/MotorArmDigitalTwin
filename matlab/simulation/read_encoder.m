function reading = read_encoder(cfg, angle)
%READ_ENCODER  Angle rounded to whole encoder counts.

    reading = round(angle/(2*pi)*cfg.encoder_counts)*2*pi/cfg.encoder_counts;
end
