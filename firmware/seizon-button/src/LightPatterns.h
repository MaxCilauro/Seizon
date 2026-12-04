#pragma once

#include <stdint.h>

#include "CallState.h"

enum class LightPattern : uint8_t {
    off,
    phoneConnected,
    bluetoothError,
    ringing,
    alerting,
    pressFeedback,
};

class LightPatterns {
public:
    LightPatterns(uint8_t redPin, uint8_t greenPin, uint8_t bluePin);

    void begin();
    void showPressFeedback(uint32_t nowMilliseconds);
    void update(uint32_t nowMilliseconds, CallPhase callPhase, bool bluetoothFailed, bool phoneConnected);

private:
    LightPattern choosePattern(CallPhase callPhase, bool bluetoothFailed, bool phoneConnected) const;
    bool blinkIsOn(uint32_t nowMilliseconds, uint32_t halfPeriodMilliseconds) const;
    void writeLights(bool redOn, bool greenOn, bool blueOn);

    uint8_t redPin;
    uint8_t greenPin;
    uint8_t bluePin;
    bool pressFeedbackActive = false;
    uint32_t pressFeedbackStartedMilliseconds = 0;
    LightPattern currentPattern = LightPattern::off;
    uint32_t patternStartedMilliseconds = 0;
};
