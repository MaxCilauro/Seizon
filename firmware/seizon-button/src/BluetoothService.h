#pragma once

#include <stdint.h>

#include "CallState.h"

enum class CallCommandType : uint8_t {
    request = 0x01,
    cancelOrStop = 0x02,
};

struct CallCommand {
    CallCommandType commandType;
    uint8_t windowMinutes;
};

class BluetoothService {
public:
    bool begin();
    void poll();

    bool phoneConnected() const;
    bool takeDisconnection();
    bool takeCommand(CallCommand& command);

    void publishCallStatus(CallPhase callPhase, uint16_t remainingSeconds);
    void publishButtonEvent(CallEvent event, uint16_t responseSeconds);

private:
    void buildLocalName();

    uint8_t eventSequence = 0;
};
