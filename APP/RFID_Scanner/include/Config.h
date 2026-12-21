
#pragma once

// ==========================================
// SMCTI RFID ATTENDANCE SYSTEM
// HARDWARE CONFIGURATION
// ==========================================

// RFID RC522
#define RFID_SS_PIN    5
#define RFID_RST_PIN   27
#define RFID_SCK_PIN   18
#define RFID_MISO_PIN  19
#define RFID_MOSI_PIN  23

// OUTPUT COMPONENTS
#define BUZZER_PIN     21
#define RED_LED_PIN    26
#define GREEN_LED_PIN  25

// SERIAL CONFIGURATION
#define SERIAL_BAUD_RATE 115200

// SYSTEM CONFIGURATION
#define INDICATOR_DURATION 1200
#define SCAN_DELAY         500
