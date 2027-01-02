// Chooses the voltage for a swing without using the encoder.
//
// Port of matlab/reflex. All values are in SI units, in floats.

#pragma once
#include <Arduino.h>

enum Mode  { IGNORE, PLAIN_IR, CURRENT_ONLY, SELF_CORRECTING, LEARNING };
enum Phase { PRESS, LIFT, HOLD, LOWER };

// MATLAB sends these one by one: "model <number> <value>"

enum ModelValue { R0, K, VD, TC, B, MU_UP, MU_DN,
                  INERTIA,              // motor, arm and bolted weight [kg.m^2]
                  LOAD,                 // their pull with the arm horizontal [N.m]
                  SPEED,                // target [rad/s]
                  FAST, SETTLE,         // share given at once, time for the rest [s]
                  BOOST,                // extra voltage the driver adds [V]
                  PRESS_R,              // resistance read on the stop, motor cold [ohm]
                  MODEL_SIZE };

bool  modelSet(int number, float value);
bool  modelComplete();
float modelValue(ModelValue number);

void  controlBegin(Mode mode, float startAngle);

// Voltage for this step [V]
float controlVoltage(Phase phase, float speed, float accel);

// What was really applied and measured [V, A]
void  controlUpdate(Phase phase, float volts, float amps);

float controlAngle();                   // its own estimate [rad]
float controlEmptyArm();                // last voltage before the correction [V]

float controlPressOhms();               // resistance read at the last press
float controlWarmth();                  // resistance now / resistance cold, as used

void  controlForget();                  // drop what earlier lifts taught
int   controlLearnedPeak();             // largest learned push [mV]
