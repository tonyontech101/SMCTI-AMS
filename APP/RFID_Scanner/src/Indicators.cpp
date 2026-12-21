
#include <Arduino.h>
#include "Config.h"
#include "Indicators.h"

// ==========================================
// BUZZER CONTROL
// ==========================================

static void playBuzzer(int frequency, int duration) {

    tone(BUZZER_PIN, frequency, duration);

    delay(duration);

    noTone(BUZZER_PIN);
}

// ==========================================
// INITIALIZE INDICATORS
// ==========================================

void initializeIndicators() {

    pinMode(GREEN_LED_PIN, OUTPUT);
    pinMode(RED_LED_PIN, OUTPUT);
    pinMode(BUZZER_PIN, OUTPUT);

    turnOffIndicators();
}

// ==========================================
// TURN OFF ALL INDICATORS
// ==========================================

void turnOffIndicators() {

    digitalWrite(GREEN_LED_PIN, LOW);
    digitalWrite(RED_LED_PIN, LOW);

    noTone(BUZZER_PIN);
}

// ==========================================
// SUCCESSFUL ATTENDANCE
// ==========================================

void attendanceSuccess() {

    Serial.println("ACCESS GRANTED!");
    Serial.println("ATTENDANCE SUCCESSFULLY RECORDED");

    digitalWrite(RED_LED_PIN, LOW);
    digitalWrite(GREEN_LED_PIN, HIGH);

    playBuzzer(2000, 200);

    delay(INDICATOR_DURATION);

    digitalWrite(GREEN_LED_PIN, LOW);
}

// ==========================================
// CARD ALREADY RECORDED DURING THIS BOOT
// ==========================================

void attendanceDuplicate() {

    Serial.println("DUPLICATE SCAN: attendance was already recorded this session.");

    digitalWrite(RED_LED_PIN, LOW);
    digitalWrite(GREEN_LED_PIN, HIGH);

    playBuzzer(1400, 100);
    delay(100);
    playBuzzer(1400, 100);

    delay(INDICATOR_DURATION);

    digitalWrite(GREEN_LED_PIN, LOW);
}

// ==========================================
// REGISTERED CARD, BUT DATABASE WRITE FAILED
// ==========================================

void attendanceSyncFailed() {

    Serial.println("ATTENDANCE NOT CONFIRMED: database write failed.");

    digitalWrite(GREEN_LED_PIN, LOW);
    digitalWrite(RED_LED_PIN, HIGH);

    playBuzzer(700, 250);

    delay(INDICATOR_DURATION);

    digitalWrite(RED_LED_PIN, LOW);
}

// ==========================================
// INVALID RFID CARD
// ==========================================

void attendanceFailed() {

    Serial.println("ACCESS DENIED!");
    Serial.println("INVALID RFID CARD");
    Serial.println("ATTENDANCE NOT RECORDED");

    digitalWrite(GREEN_LED_PIN, LOW);
    digitalWrite(RED_LED_PIN, HIGH);

    playBuzzer(500, 600);

    delay(INDICATOR_DURATION);

    digitalWrite(RED_LED_PIN, LOW);
}
