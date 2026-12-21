#pragma once

#include <Arduino.h>

enum class ScanLogResult {
    Recorded,
    Duplicate,
    UnknownCard,
    NoActiveEvent,
    Failed
};

void connectWiFi();
bool isWiFiConnected();
ScanLogResult logAttendanceToSupabase(const String& uidString);
