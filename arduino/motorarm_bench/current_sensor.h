// Reads the INA240 current sensor on A0.

#pragma once
#include <Arduino.h>

const uint8_t READINGS = 8;             // added together every step


void  sensorBegin();
int   readCurrentSum();                 // sum of 8 raw readings, 0 to 8184
float averageCurrentSum();              // same scale, averaged over 256 readings
float readBandgap();                    // the chip's 1.1 V reference, raw units
