// Build: g++ -O2 -std=c++20 battery.cpp -o battery $(pkg-config --cflags --libs libsystemd)
// Run:   battery [slot_secs] [log_file] [keep_hours]
//        defaults: 300 (every 5 minutes, on the clock), ~/.config/inei/shared/battery_log.jsonl, 72
//        The shell's battery chart takes its bars to be this wide (Theme.battery_log_minutes).
//        Readings older than keep_hours are dropped from the log, so it stays small.

#include <systemd/sd-bus.h>

#include <fcntl.h>
#include <sys/file.h>
#include <sys/timerfd.h>
#include <unistd.h>

#include <cerrno>
#include <cmath>
#include <cstdint>
#include <cstdlib>
#include <cstring>
#include <ctime>
#include <filesystem>
#include <fstream>
#include <iostream>
#include <optional>
#include <string>
#include <vector>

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

// t of a log line, if it has one
optional<long long> lineSlot(const string &line) {
    const string key = "{\"t\":";
    if (line.compare(0, key.size(), key) != 0) return nullopt;

    char *end = nullptr;
    const long long t = strtoll(line.c_str() + key.size(), &end, 10);
    if (end == line.c_str() + key.size()) return nullopt;
    return t;
}

string format(long long slot, const Reading &reading) {
    return "{\"t\":" + to_string(slot) + ",\"p\":" + to_string(reading.percent)
        + ",\"c\":" + (reading.onAC ? "true" : "false") + "}\n";
}

// Whether the log's first line is older than the cutoff (or unreadable): then it is rewritten
bool needsTrim(const fs::path &log, long long cutoff) {
    ifstream in(log);
    string first;
    if (!in || !getline(in, first)) return false;

    const auto t = lineSlot(first);
    return !t || *t <= cutoff;
}

void append(const fs::path &log, const string &line) {
    ofstream out(log, ios::app);
    out << line;
    out.flush();

    if (!out)
        cerr << "battery: cannot write " << log << endl;
}

// Keeps readings in (cutoff, slot) plus the new one, in place so the inode (lock, shell watch) stays
void trimAndAppend(const fs::path &log, long long cutoff, long long slot, const string &line) {
    vector<string> kept;
    {
        ifstream in(log);
        string l;
        while (getline(in, l)) {
            const auto t = lineSlot(l);
            if (t && *t > cutoff && *t < slot) kept.push_back(l);   // half-written or foreign lines go too
        }
    }

    string all;
    for (const string &l : kept) all += l + "\n";
    all += line;

    ofstream out(log, ios::trunc);
    out << all;
    out.flush();

    if (!out)
        cerr << "battery: cannot rewrite " << log << endl;
}

long long nextSlot(long long slotSecs) {
    timespec now{};
    clock_gettime(CLOCK_REALTIME, &now);
    return now.tv_sec - now.tv_sec % slotSecs + slotSecs;
}

// Sleeps until the next slot on the wall clock, re-aiming if the clock is set (NTP fixing the RTC)
long long waitForSlot(int timer, long long slotSecs) {
    while (true) {
        const long long next = nextSlot(slotSecs);
        const itimerspec at{{0, 0}, {static_cast<time_t>(next), 0}};

        if (timerfd_settime(timer, TFD_TIMER_ABSTIME | TFD_TIMER_CANCEL_ON_SET, &at, nullptr) < 0) {
            cerr << "battery: timerfd_settime failed: " << strerror(errno) << endl;
            sleep(static_cast<unsigned>(slotSecs));
            continue;
        }
        if (nextSlot(slotSecs) != next)     // clock set between reading it and arming
            continue;

        uint64_t expirations;
        if (read(timer, &expirations, sizeof expirations) < 0) {
            if (errno != ECANCELED && errno != EINTR) {
                cerr << "battery: timer read failed: " << strerror(errno) << endl;
                sleep(1);
            }
            continue;                       // clock was set (or interrupted): aim again
        }

        timespec now{};
        clock_gettime(CLOCK_REALTIME, &now);
        return now.tv_sec - now.tv_sec % slotSecs;
    }
}

int main(int argc, char **argv) {
    const long long slotSecs = argc > 1 ? atoll(argv[1]) : 300;
    const long long keepHours = argc > 3 ? atoll(argv[3]) : 72;
    if (slotSecs <= 0 || keepHours <= 0) {
        cerr << "usage: battery [slot_secs] [log_file] [keep_hours]" << endl;
        return 1;
    }
    const long long keepSecs = keepHours * 3600;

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

    const int timer = timerfd_create(CLOCK_REALTIME, TFD_CLOEXEC);
    if (timer < 0) {
        cerr << "battery: timerfd_create failed: " << strerror(errno) << endl;
        return 1;
    }

    while (true) {
        const long long slot = waitForSlot(timer, slotSecs);
        const auto last = lastSlot(log);
        if (last == slot)
            continue;
        const auto reading = readUPower();
        if (!reading)
            continue;

        // keep only readings younger than keep_hours, counted back from this one
        const long long cutoff = slot - keepSecs;
        if (needsTrim(log, cutoff) || (last && *last > slot))
            trimAndAppend(log, cutoff, slot, format(slot, *reading));
        else
            append(log, format(slot, *reading));
    }
}
