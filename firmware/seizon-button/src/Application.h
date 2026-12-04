#pragma once

#include <stdint.h>

#include "../config.h"
#include "BluetoothService.h"
#include "ButtonInput.h"
#include "CallState.h"
#include "LightPatterns.h"

class Application {
public:
    void begin();
    void update();

private:
    void startBluetooth(uint32_t nowMilliseconds);
    void applyCommand(const CallCommand& command, uint32_t nowMilliseconds);
    void publishChanges(CallEvent event, CallPhase previousPhase, uint32_t nowMilliseconds);
    void logChange(CallEvent event, CallPhase previousPhase);

    CallState callState;
    BluetoothService bluetooth;
    ButtonInput answerButton { ANSWER_BUTTON_PIN };
    LightPatterns lights { RED_LIGHT_PIN, GREEN_LIGHT_PIN, BLUE_LIGHT_PIN };
    bool bluetoothStarted = false;
    uint32_t lastBluetoothAttemptMilliseconds = 0;
};
