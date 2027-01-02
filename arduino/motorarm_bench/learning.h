// Uses the last lift to do better on the next one.
//
// Notes how far the speed was off at every degree, then adds voltage at the same
// place next time. Port of matlab/reflex/learn_from_lift.m

#pragma once
#include <Arduino.h>

float learningPush(float angle, float speed);       // extra voltage here [V]
void  learningNote(float angle, float missed);      // speed shortfall [rad/s]
void  learningUpdate(float K);                      // call every step of a press

void  learningForget();
int   learningPeak();                               // largest push [mV]
