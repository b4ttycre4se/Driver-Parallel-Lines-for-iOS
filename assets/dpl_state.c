/* Driver: Parallel Lines iOS port - tells the app whether the player is on foot, driving, paused or watching a film.
   32-bit .asi, loaded from scripts\ by Ultimate ASI Loader (dinput8.dll). Only reads the game's memory; changes nothing in it.
   GPL-3.0. The code patterns and structure offsets come from ThirteenAG's WidescreenFixesPack (GPL-3.0),
   DriverParallelLines.FusionFix at c60a6e50a3a98470093acbc8bac9410bce6731bd; the player chain matches ermaccer's DPLHook.

   Writes C:\dpl_state.bin (1 byte) when it changes, and C:\dpl_state.log:
     low 4 bits  0 = no player in the world, 1 = on foot, 2 = in a vehicle
     0x10        game clock stopped (pause menu, map)      0x20  a full-screen film is playing */
#include <stdint.h>

typedef struct { uint32_t life, clock, film; } dpl_refs;   /* addresses of the game's own variables; 0 = not found */

/* Supplied by the platform part below, or by the test. Returns 0 when the memory cannot be read. */
static int readable(uint32_t at, uint32_t size);

static uint32_t u32(uint32_t at) { return at && readable(at, 4) ? *(const uint32_t *)(uintptr_t)at : 0; }

/* "8B 0D ? ? 3B": bytes in hex, ? = any byte. Returns the only match, or 0 when there is none; *count says how many. */
static uint32_t find(uint32_t start, uint32_t size, const char *text, int *count) {
    int16_t want[48];
    int n = 0;
    uint32_t i, hit = 0;
    const uint8_t *p = (const uint8_t *)(uintptr_t)start;
    while (*text && n < 48) {
        if (*text == ' ') { text++; continue; }
        if (*text == '?') { want[n++] = -1; text++; continue; }
        {
            int k, v = 0;
            for (k = 0; k < 2; k++, text++) v = v * 16 + (*text <= '9' ? *text - '0' : *text - 'A' + 10);
            want[n++] = (int16_t)v;
        }
    }
    *count = 0;
    if (size < (uint32_t)n) return 0;
    for (i = 0; i <= size - (uint32_t)n; i++) {
        int k = 0;
        while (k < n && (want[k] < 0 || p[i + k] == want[k])) k++;
        if (k == n) { if (!*count) hit = start + i; ++*count; }
    }
    return hit;
}

static dpl_refs locate(uint32_t text, uint32_t size, int counts[3]) {
    dpl_refs r = {0, 0, 0};
    uint32_t at;
    if ((at = find(text, size, "8B 0D ? ? ? ? 3B CF 89 3D", &counts[0]))) r.life = u32(at + 2);
    if ((at = find(text, size, "A1 ? ? ? ? 8B 48 ? ? ? 8B 53", &counts[1]))) r.clock = u32(at + 1);
    if ((at = find(text, size, "BE ? ? ? ? 33 C0 B9 20 01 00 00 8B FE F3 AB", &counts[2]))) r.film = u32(at + 1) + 0x74;
    return r;
}

typedef struct { uint32_t person, vehicle, step, film; } dpl_view;

static int state(const dpl_refs *r, dpl_view *v) {
    uint32_t life = u32(r->life), player = 0, driver = 0, clock;
    int s;
    v->person = v->vehicle = v->step = v->film = 0;
    if (life) player = u32(life + 8);
    if (player) driver = u32(player + 8);
    if (driver) v->person = u32(driver + 0x2C4);
    if (v->person) v->vehicle = u32(v->person + 0x688);
    s = !v->person ? 0 : v->vehicle ? 2 : 1;
    clock = u32(r->clock);
    if (clock) {
        v->step = u32(clock);
        if (s && (v->step & 0x7FFFFFFF) == 0) s |= 0x10;
    }
    if (r->film) { v->film = u32(r->film); if (v->film == 1) s |= 0x20; }
    return s;
}

#ifndef DPL_TEST
#include <windows.h>

static int readable(uint32_t at, uint32_t size) { return !IsBadReadPtr((const void *)at, size); }

static void put(HANDLE f, const char *s) { DWORD w; if (f != INVALID_HANDLE_VALUE) WriteFile(f, s, lstrlenA(s), &w, NULL); }

static DWORD WINAPI run(LPVOID arg) {
    uint32_t base = (uint32_t)GetModuleHandleA(NULL);
    IMAGE_NT_HEADERS *nt = (IMAGE_NT_HEADERS *)(base + ((IMAGE_DOS_HEADER *)base)->e_lfanew);
    IMAGE_SECTION_HEADER *sec = IMAGE_FIRST_SECTION(nt);
    HANDLE bin = CreateFileA("C:\\dpl_state.bin", GENERIC_WRITE, FILE_SHARE_READ | FILE_SHARE_WRITE, NULL, CREATE_ALWAYS, 0, NULL);
    HANDLE log = CreateFileA("C:\\dpl_state.log", GENERIC_WRITE, FILE_SHARE_READ | FILE_SHARE_WRITE, NULL, CREATE_ALWAYS, 0, NULL);
    dpl_refs refs = {0, 0, 0};
    int counts[3] = {0, 0, 0}, tries, shown = -1, held = -1, same = 0, lines = 0;
    char line[256];
    (void)arg;
    wsprintfA(line, "exe base=%08X stamp=%08X\r\n", base, nt->FileHeader.TimeDateStamp);
    put(log, line);
    for (tries = 0; tries < 120 && !refs.life; tries++) {   /* a protected exe unpacks its code late: keep looking for a minute */
        refs = locate(base + sec->VirtualAddress, sec->Misc.VirtualSize, counts);
        if (!refs.life) Sleep(500);
    }
    wsprintfA(line, "player=%08X (%d) clock=%08X (%d) film=%08X (%d) after %d tries\r\n",
              refs.life, counts[0], refs.clock, counts[1], refs.film, counts[2], tries);
    put(log, line);
    if (!refs.life) return 0;
    for (;; Sleep(50)) {
        dpl_view v;
        int s = state(&refs, &v);
        if (s != held) { held = s; same = 0; continue; }
        if (++same < 2 || s == shown) continue;             /* must hold for 0.1 s, so one odd frame never flips the buttons */
        shown = s;
        {
            BYTE b = (BYTE)s; DWORD w;
            if (bin != INVALID_HANDLE_VALUE) { SetFilePointer(bin, 0, NULL, FILE_BEGIN); WriteFile(bin, &b, 1, &w, NULL); }
        }
        if (lines++ < 3000) {
            wsprintfA(line, "t=%u state=%02X person=%08X vehicle=%08X step=%08X film=%08X\r\n", GetTickCount(), s, v.person, v.vehicle, v.step, v.film);
            put(log, line);
        }
    }
}

BOOL WINAPI DllMain(HINSTANCE h, DWORD reason, LPVOID res) {
    (void)res;
    if (reason == DLL_PROCESS_ATTACH) { DisableThreadLibraryCalls(h); CloseHandle(CreateThread(NULL, 0, run, NULL, 0, NULL)); }
    return TRUE;
}
#endif
