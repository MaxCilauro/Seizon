#pragma once

#include <stdint.h>

class ButtonInput {
public:
    explicit ButtonInput(uint8_t buttonPin);

    void begin();
    bool pressed(uint32_t nowMilliseconds);

private:
    uint8_t buttonPin;
    bool readingIsDown = false;
    bool stableIsDown = false;
    bool hasAcceptedPress = false;
    uint32_t readingChangedAtMilliseconds = 0;
    uint32_t lastAcceptedPressMilliseconds = 0;
};
