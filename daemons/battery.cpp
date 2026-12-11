// Build: g++ -O2 -std=c++20 battery.cpp -o battery $(pkg-config --cflags --libs libsystemd)
// Run:   battery [slot_secs] [log_file]
//        defaults: 600, ~/.config/inei/shared/battery_log.jsonl

#include <systemd/sd-bus.h>

#include <fcntl.h>
#include <sys/file.h>

#include <cerrno>
#include <cmath>
#include <cstdlib>
#include <cstring>
#include <ctime>
#include <filesystem>
#include <fstream>
#include <iostream>
#include <optional>
#include <string>

using namespace std;
namespace fs = std::filesystem;

struct Reading {
    long percent;
    bool onAC;
};

optional<Reading> readUPower() {
    sd_bus *bus = nullptr;
    sd_bus_error error = SD_BUS_ERROR_NULL;
    double percent = 0;
    int onBattery = 0;

    int r = sd_bus_open_system(&bus);
    if (r >= 0)
        r = sd_bus_get_property_trivial(
            bus, "org.freedesktop.UPower",
            "/org/freedesktop/UPower/devices/DisplayDevice",
            "org.freedesktop.UPower.Device", "Percentage",
            &error, 'd', &percent
        );
    if (r >= 0)
        r = sd_bus_get_property_trivial(
            bus, "org.freedesktop.UPower",
            "/org/freedesktop/UPower",
            "org.freedesktop.UPower", "OnBattery",
            &error, 'b', &onBattery
        );

    if (r < 0)
        cerr << "battery: UPower read failed: "
             << (error.message ? error.message : strerror(-r)) << endl;

    sd_bus_error_free(&error);
    sd_bus_flush_close_unref(bus);

    if (r < 0) return nullopt;
    return Reading{lround(percent), !onBattery};
}

// t of the last line in the log, if there is one
optional<long long> lastSlot(const fs::path &log) {
    ifstream in(log, ios::binary | ios::ate);
    if (!in) return nullopt;

    const streamoff size = in.tellg();
    const streamoff tail = size < 256 ? size : 256;
    string buf(tail, '\0');
    in.seekg(size - tail);
    in.read(buf.data(), tail);

    const string key = "{\"t\":";
    const size_t pos = buf.rfind(key);

    if (pos == string::npos) return nullopt;

    return strtoll(buf.c_str() + pos + key.size(), nullptr, 10);
}

void append(const fs::path &log, long long slot, const Reading &reading) {
    ofstream out(log, ios::app);
    
    out << "{\"t\":" << slot << ",\"p\":" << reading.percent
        << ",\"c\":" << (reading.onAC ? "true" : "false") << "}\n";
    out.flush();
    
    if (!out)
        cerr << "battery: cannot write " << log << endl;
}

// Sleeps until the next multiple of slotSecs, then returns the slot we woke up in
long long waitForSlot(long long slotSecs) {
    timespec now{};
    clock_gettime(CLOCK_REALTIME, &now);
    const timespec next{now.tv_sec - now.tv_sec % slotSecs + slotSecs, 0};

    while (clock_nanosleep(CLOCK_REALTIME, TIMER_ABSTIME, &next, nullptr) == EINTR) {}

    clock_gettime(CLOCK_REALTIME, &now);
    return now.tv_sec - now.tv_sec % slotSecs;
}

int main(int argc, char **argv) {
    const long long slotSecs = argc > 1 ? atoll(argv[1]) : 600;
    if (slotSecs <= 0) {
        cerr << "usage: battery [slot_secs] [log_file]" << endl;
        return 1;
    }

    // not relative to the binary: installed, it sits in /bin/inei/
    const char *home = getenv("HOME");
    const fs::path log = argc > 2 ? fs::path(argv[2])
        : fs::path(home ? home : "") / ".config/inei/shared/battery_log.jsonl";

    error_code ec;
    if (log.has_parent_path())
        fs::create_directories(log.parent_path(), ec);

    // One logger per log file: the lock is held until this process exits
    const int lock = open(log.c_str(), O_RDONLY | O_CREAT | O_CLOEXEC, 0644);
    if (lock >= 0 && flock(lock, LOCK_EX | LOCK_NB) != 0 && errno == EWOULDBLOCK) {
        cerr << "battery: already running for " << log << endl;
        return 1;
    }

    while (true) {
        const long long slot = waitForSlot(slotSecs);
        if (lastSlot(log) == slot)
            continue;
        if (const auto reading = readUPower())
            append(log, slot, *reading);
    }
}
