// Counts the motor's Hall encoder on pins 2 and 3.

#pragma once
#include <Arduino.h>

void encoderBegin();
long encoderCount();
void encoderZero();
void encoderFlip(bool flip);            // true if lifting counts down
