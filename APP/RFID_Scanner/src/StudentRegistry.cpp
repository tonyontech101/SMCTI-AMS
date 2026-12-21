#include "StudentRegistry.h"

// ==========================================
// REGISTERED STUDENT RFID CARDS
// Each card represents a different person type for now.
// ==========================================

// GREEN CARD
const byte greenCardUID[] = {
    0x11, 0x22, 0x33, 0x44
};

// YELLOW CARD
const byte yellowCardUID[] = {
    0x55, 0x66, 0x77, 0x88
};

// RED CARD
const byte redCardUID[] = {
    0xAA, 0xBB, 0xCC, 0xDD
};

// ==========================================
// CARD / PERSON REGISTRY
// ==========================================

const Student students[] = {
    {greenCardUID,   sizeof(greenCardUID),   "Alex",              "GREEN",   "Student"},
    {redCardUID,    sizeof(redCardUID),    "James",             "RED",    "Student"},
    {yellowCardUID, sizeof(yellowCardUID), "Cole",              "YELLOW", "Student"}
};

const int totalStudents =
    sizeof(students) / sizeof(students[0]);

// ==========================================
// FIND REGISTERED STUDENT
// ==========================================

int findStudent(const byte* uid, byte uidLength) {

    for (int i = 0; i < totalStudents; i++) {

        if (uidLength != students[i].uidLength) {
            continue;
        }

        bool match = true;

        for (byte j = 0; j < uidLength; j++) {

            if (uid[j] != students[i].uid[j]) {
                match = false;
                break;
            }
        }

        if (match) {
            return i;
        }
    }

    return -1;
}

// ==========================================
// GET STUDENT COUNT
// ==========================================

int getStudentCount() {
    return totalStudents;
}

// ==========================================
// GET STUDENT INFORMATION
// ==========================================

const Student* getStudent(int index) {

    if (index < 0 || index >= totalStudents) {
        return nullptr;
    }

    return &students[index];
}





