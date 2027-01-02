// The bench tests, and the command names that start them.
//
//   info                     print the settings and the sensor's zero
//   set supply <mV>          measured voltage of the 12 V adapter
//   set counts <n>           encoder counts per turn of the output shaft
//   set pwm <Hz>             PWM frequency, 2000 to 20000
//   set flip <0 or 1>        1 if lifting makes the count go down
//   zero                     call this position zero
//   watch <ms>               stream readings with the motor off
//
//   jog <mV> <ms>            one short pulse, 3 V and 1 s at most
//   home                     lower the arm onto its stop, call it zero
//   stall                    arm on:  press on the lower stop
//   noload                   arm OFF: steady speeds up to 12 V
//   step                     arm OFF: ten ramps to 6 V
//   sweep <deg/s> <gain %> [lifts]
//                            arm on:  up and down at a steady speed, 1 to 6
//                            times without touching the stop in between
//   press <mV>               arm on:  press on the UPPER stop, 1000 to 2500 mV
//   warm <seconds>           arm on:  long press on the lower stop
//
//   model <number> <value>   one value of the fitted motor: see swing_control.h
//   swing <mode> <swings>    swing without the encoder. Mode 0 ignores the weight,
//                            1 is plain IR compensation, 2 is current only, 3 is
//                            current only and corrects itself for a warm motor, 4
//                            also learns from one lift to the next
//   forget                   drop what was learned
//
// Each row is: step number, duty (in PWM steps), sum of 8 ADC readings, count.
// Swings add: phase, voltage before the correction (mV), estimated angle (mrad).
// Lines that start with # are messages.

#pragma once
#include <Arduino.h>

void runCommand(char *line);
