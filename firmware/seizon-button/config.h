#pragma once

#include <stdint.h>

#ifndef DEBUG_SERIAL
#define DEBUG_SERIAL 1
#endif

constexpr uint8_t FIRMWARE_MAJOR = 0;
constexpr uint8_t FIRMWARE_MINOR = 4;
constexpr uint8_t FIRMWARE_PATCH = 0;
constexpr uint8_t PROTOCOL_VERSION = 2;

constexpr uint8_t ANSWER_BUTTON_PIN = 2;
constexpr uint8_t RED_LIGHT_PIN = 3;
constexpr uint8_t GREEN_LIGHT_PIN = 5;
constexpr uint8_t BLUE_LIGHT_PIN = 6;

constexpr uint8_t MINIMUM_WINDOW_MINUTES = 1;
constexpr uint8_t MAXIMUM_WINDOW_MINUTES = 240;

constexpr uint32_t PRESS_DEBOUNCE_MILLISECONDS = 30;
constexpr uint32_t PRESS_LOCKOUT_MILLISECONDS = 1000;
constexpr uint32_t PRESS_FEEDBACK_MILLISECONDS = 3000;

constexpr uint32_t RINGING_BLINK_MILLISECONDS = 500;
constexpr uint32_t ALERT_BLINK_MILLISECONDS = 100;
constexpr uint32_t BLUETOOTH_ERROR_BLINK_MILLISECONDS = 200;

constexpr uint32_t BLUETOOTH_RETRY_MILLISECONDS = 5000;
constexpr uint32_t SERIAL_BAUD_RATE = 115200;
