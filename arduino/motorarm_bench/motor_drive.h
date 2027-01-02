// Drives the motor through the BTS7960, using PWM on pins 9 and 10.
//
// The driver ignores pulses shorter than about 5 us. At 20 kHz that removes
// everything below 1.1 V, so the default is 4 kHz.

#pragma once
#include <Arduino.h>

void motorBegin();
void motorOff();

void setSupplyMillivolts(int supply);
int  supplyMillivolts();                // 0 until MATLAB has sent it

void setPwmFrequency(long hertz);       // turns the motor off first
int  pwmSteps();                        // duty that means fully on

int  setMotorMillivolts(int wanted);    // returns the duty used, in PWM steps

void motorTimerAlive();                 // call at least every 60 ms while running
