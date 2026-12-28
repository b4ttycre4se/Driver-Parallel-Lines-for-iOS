/* Driver: Parallel Lines iOS port - tells the app what is on the screen, and keeps the picture at the phone's own size.
   32-bit .asi, loaded from scripts\ by Ultimate ASI Loader (dinput8.dll). Nothing in the game's files is changed.
   GPL-3.0. The code patterns and structure offsets come from ThirteenAG's WidescreenFixesPack (GPL-3.0),
   DriverParallelLines.FusionFix at c60a6e50a3a98470093acbc8bac9410bce6731bd; the player chain matches ermaccer's DPLHook.
   What is on the screen is read from the game's own flags (addresses for the GOG exe, md5 3d4abcc7f3086d912233ee785b95943a):
     70C658 menu manager, +2E0 = the open menu, -1 none      6E73E2 pause or map screen up        70C71C overlays, +4A4 and +4A5 = map up
     6EBFB4 cutscene (the game takes its skip key only while this is set)                         70C8B8 = 1 a film is playing
     6EBD20 the message on the screen, +101 active, +50 its step: 2 slowing the game, 3 showing, 4 waiting for "Press Space"

   Writes C:\dpl_state.bin (1 byte) when it changes, and C:\dpl_state.log:
     00  no player in the world: main menu, loading       01  on foot        02  in a vehicle       11  world starting
     51  a menu during play     D1  the map               21  a cutscene, a film or a "Press Space" message */
#include <stdint.h>
#if defined(_WIN32)
#include <windows.h>
#include <string.h>
#endif

typedef struct { uint32_t life, clock, film, menus, ingame, overlay, cut, msg; } dpl_refs;   /* addresses of the game's own variables; 0 = not found */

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

#define DPL_REFS 8
static dpl_refs locate(uint32_t text, uint32_t size, int counts[DPL_REFS]) {
    dpl_refs r = {0, 0, 0, 0, 0, 0, 0, 0};
    uint32_t at;
    if ((at = find(text, size, "8B 0D ? ? ? ? 3B CF 89 3D", &counts[0]))) r.life = u32(at + 2);
    if ((at = find(text, size, "A1 ? ? ? ? 8B 48 ? ? ? 8B 53", &counts[1]))) r.clock = u32(at + 1);
    if ((at = find(text, size, "BE ? ? ? ? 33 C0 B9 20 01 00 00 8B FE F3 AB", &counts[2]))) r.film = u32(at + 1) + 0x74;
    if ((at = find(text, size, "8B 0D ? ? ? ? 8B 01 6A 00 FF 50 28", &counts[3]))) r.menus = u32(at + 2);
    if ((at = find(text, size, "38 1D ? ? ? ? 74 06 88 1D ? ? ? ? 5F 8B CE", &counts[4]))) r.ingame = u32(at + 2);
    if ((at = find(text, size, "8B 0D ? ? ? ? E8 ? ? ? ? EB 64 8B 0D ? ? ? ? 8B 01 53 FF 50 28", &counts[5]))) r.overlay = u32(at + 2);
    if ((at = find(text, size, "33 DB 53 C6 05 ? ? ? ? 01 E8", &counts[6]))) r.cut = u32(at + 5);
    if ((at = find(text, size, "A1 ? ? ? ? 8B 40 48 3B C3 75 40", &counts[7]))) r.msg = u32(at + 1);
    return r;
}

static uint8_t u8(uint32_t at) { return at && readable(at, 1) ? *(const uint8_t *)(uintptr_t)at : 0; }

typedef struct { uint32_t person, vehicle, step; int film, menu, ingame, map, cut, msg; } dpl_view;

/* The open menu's number, or -1. */
static int open_menu(const dpl_refs *r) {
    uint32_t m = u32(r->menus);
    return m && readable(m + 0x2E0, 4) ? (int)u32(m + 0x2E0) : -1;
}

static int state(const dpl_refs *r, dpl_view *v) {
    uint32_t life = u32(r->life), player = life ? u32(life + 8) : 0, driver = player ? u32(player + 8) : 0, clock = u32(r->clock), at;
    v->person = driver ? u32(driver + 0x2C4) : 0;
    v->vehicle = v->person ? u32(v->person + 0x688) : 0;
    v->step = clock ? u32(clock) : 0x3F800000;
    v->film = u32(r->film) == 1;
    v->menu = open_menu(r);
    v->ingame = u8(r->ingame) != 0;
    at = u32(r->overlay);
    v->map = at && u8(at + 0x4A4) && u8(at + 0x4A5);   /* +4A4 alone is no proof: the game starts it at 1 */
    v->cut = u8(r->cut) != 0;
    at = u32(r->msg);
    v->msg = at && u8(at + 0x101) ? (int)u32(at + 0x50) : 0;

    if (!v->person) return v->film && v->menu < 0 ? 0x21 : 0;
    if (v->menu >= 0 || v->ingame) return v->map ? 0xD1 : 0x51;
    if (v->film || v->cut || (v->msg >= 2 && v->msg <= 4)) return 0x21;
    if (!(v->step & 0x7FFFFFFF)) return 0x11;
    return v->vehicle ? 2 : 1;
}

/* ---- the picture ---- */

/* From ThirteenAG's source. */
#define P_SETMODE    "56 8B F1 8B 4D 10 8D 86 ? ? ? ? 39 08"   /* six bytes into the function */

/* The game's 2D pictures, after the widescreen fix has squeezed them into the middle 16:9 of a wider screen.
   Whatever ended at that middle part's edge (menu bars, message bands) now ends at the screen's own edge;
   everything else keeps its shape and place. `v` has four corners of six floats: x at 0, 6, 12, 18; y next to it.
   squeeze = 16:9 divided by the screen's shape, below 1 on a phone. */
static void widen(float *v, float squeeze) {
    static const int corner[4] = {0, 6, 12, 18};
    const float eps = 0.006f;
    float lo = 9e9f, hi = -9e9f, top = -9e9f;
    int i;
    for (i = 0; i < 4; i++) {
        float x = v[corner[i]] / squeeze, y = v[corner[i] + 1];
        if (x < lo) lo = x;
        if (x > hi) hi = x;
        if (y > top) top = y;
    }
    if (lo > -1.0f + eps && hi < 1.0f - eps) return;
    if (hi - lo < 0.06f && lo < -1.0f + eps && lo > -1.0f - eps && top > 1.0f - eps) {   /* the resting mouse arrow: out of sight */
        for (i = 0; i < 4; i++) v[corner[i]] = -3.0f;
        return;
    }
    if (hi - lo < 0.03f) return;                       /* a letter that happens to end there */
    for (i = 0; i < 4; i++) {
        float x = v[corner[i]] / squeeze;
        if (x <= -1.0f + eps) v[corner[i]] = (x < -1.0f - eps ? (x + 1.0f) * squeeze : 0.0f) - 1.002f;
        else if (x >= 1.0f - eps) v[corner[i]] = (x > 1.0f + eps ? (x - 1.0f) * squeeze : 0.0f) + 1.002f;
    }
}

/* A picture that covers the whole screen, in the game's own 0...1 places: x, y, width, height. */
static int whole(const float *q) { return q[4] == 0.0f && q[5] == 0.0f && q[6] == 1.0f && q[7] == 1.0f; }

static dpl_refs refs;                        /* filled in once, before anything reads it */

/* `from`: colour (r, g, b, a), place (x, y, w, h), then picture corners: 12 floats each. `to`: 24 floats each, as drawn. */
static void quads(uint32_t count, const float *from, float *to, float squeeze, int film, int menu) {
    uint32_t i;
    if (count > 20000) return;
    for (i = 0; i < count; i++, from += 12, to += 24) {
        if (whole(from) && !film) continue;           /* the fix already draws these across the whole screen */
        if (film && !menu) continue;                  /* a story film keeps its shape; the one behind the menus fills the screen */
        if (squeeze < 0.995f) widen(to, squeeze);
    }
}

#define P_QUADS "E8 ? ? ? ? 8B 45 08 8B 4D 0C 89 45 E8 8B"

#if defined(__i386__)
typedef void(__attribute__((fastcall)) *quads_fn)(void *, void *, uint32_t *, float *);
static quads_fn old_quads;
static void __attribute__((fastcall)) on_quads(void *self, void *edx, uint32_t *batch, float *out);

typedef void *(__attribute__((thiscall)) *mode_fn)(void *, int, int, int);
static mode_fn old_mode;
static int screen_w, screen_h;

static void __attribute__((fastcall)) on_quads(void *self, void *edx, uint32_t *batch, float *out) {
    float squeeze = screen_w > screen_h && screen_h > 0 ? (16.0f / 9.0f) * (float)screen_h / (float)screen_w : 1.0f;
    old_quads(self, edx, batch, out);
    if (batch[0]) quads(batch[0], (const float *)(uintptr_t)batch[2], out, squeeze, u32(refs.film) == 1, open_menu(&refs) >= 0);
}

/* `call`: the game's call, already pointed at the fix's own function (between lo and hi). Ours goes in front. */
static int chain_quads(uint8_t *call, uint32_t lo, uint32_t hi) {
    uint32_t next = 0, rel;
    int i;
    for (i = 0; i < 4; i++) next |= (uint32_t)call[1 + i] << (8 * i);
    next += (uint32_t)(uintptr_t)call + 5;
    if (call[0] != 0xE8 || next < lo || next >= hi) return 0;
    old_quads = (quads_fn)(uintptr_t)next;
    rel = (uint32_t)(uintptr_t)on_quads - (uint32_t)(uintptr_t)(call + 5);
    for (i = 0; i < 4; i++) call[1 + i] = (uint8_t)(rel >> (8 * i));
    return 1;
}

/* A saved profile asks for its own size (1024x768 at first): always answer with the phone's. */
static void *__attribute__((fastcall)) on_mode(void *self, void *edx, int w, int h, int index) {
    (void)edx;
    if (screen_w > screen_h && screen_h >= 480) { w = screen_w; h = screen_h; }
    return old_mode(self, w, h, index);
}

/* The widescreen fix has already put its own jump on this function; ours goes in front of it. Without that jump: 0. */
static int chain_mode(uint8_t *body) {
    uint8_t *at = body - 6;
    uint32_t next = 0, rel;
    int i;
    if (at[0] != 0xE9) return 0;
    for (i = 0; i < 4; i++) next |= (uint32_t)at[1 + i] << (8 * i);
    old_mode = (mode_fn)(uintptr_t)((uint32_t)(uintptr_t)at + 5 + next);
    rel = (uint32_t)(uintptr_t)on_mode - (uint32_t)(uintptr_t)(at + 5);
    for (i = 0; i < 4; i++) at[1 + i] = (uint8_t)(rel >> (8 * i));
    return 1;
}
#endif

#ifndef DPL_TEST

static int readable(uint32_t at, uint32_t size) { return !IsBadReadPtr((const void *)at, size); }

static void put(HANDLE f, const char *s) { DWORD w; if (f != INVALID_HANDLE_VALUE) WriteFile(f, s, lstrlenA(s), &w, NULL); }

static int code_of(uint32_t *text, uint32_t *size) {
    uint32_t base = (uint32_t)GetModuleHandleA(NULL);
    IMAGE_NT_HEADERS *nt = (IMAGE_NT_HEADERS *)(base + ((IMAGE_DOS_HEADER *)base)->e_lfanew);
    IMAGE_SECTION_HEADER *sec = IMAGE_FIRST_SECTION(nt);
    *text = base + sec->VirtualAddress;
    *size = sec->Misc.VirtualSize;
    return 1;
}

/* Which keys the game gives its skip and select actions: into the log, if the file lies open in the game's folder. */
static void keys(HANDLE log, const char *name) {
    static char text[65536];
    char line[256];
    DWORD got = 0;
    char *p, *end;
    HANDLE f = CreateFileA(name, GENERIC_READ, FILE_SHARE_READ, NULL, OPEN_EXISTING, 0, NULL);
    wsprintfA(line, "%s: %s\r\n", name, f == INVALID_HANDLE_VALUE ? "not a loose file" : "read");
    put(log, line);
    if (f == INVALID_HANDLE_VALUE) return;
    ReadFile(f, text, sizeof text - 1, &got, NULL);
    CloseHandle(f);
    text[got] = 0;
    for (p = text; *p; p = end) {
        char keep;
        for (end = p; *end && *end != '\n' && end - p < 200; end++) {}
        if (*end == '\n') end++;
        keep = *end; *end = 0;
        if (strstr(p, "Skip") || strstr(p, "Select") || strstr(p, "Menu_Start") || strstr(p, "ActionButton")) put(log, p);
        *end = keep;
    }
    put(log, "\r\n");
}

static DWORD WINAPI run(LPVOID arg) {
    uint32_t base = (uint32_t)GetModuleHandleA(NULL);
    IMAGE_NT_HEADERS *nt = (IMAGE_NT_HEADERS *)(base + ((IMAGE_DOS_HEADER *)base)->e_lfanew);
    uint32_t text, size, body;
    HANDLE bin = CreateFileA("C:\\dpl_state.bin", GENERIC_WRITE, FILE_SHARE_READ | FILE_SHARE_WRITE, NULL, CREATE_ALWAYS, 0, NULL);
    HANDLE log = CreateFileA("C:\\dpl_state.log", GENERIC_WRITE, FILE_SHARE_READ | FILE_SHARE_WRITE, NULL, CREATE_ALWAYS, 0, NULL);
    int counts[DPL_REFS] = {0}, tries, shown = -1, held = -1, same = 0, lines = 0, wide = 0, flat = 0, n;
    char line[512];
    (void)arg;
    code_of(&text, &size);
    screen_w = GetSystemMetrics(SM_CXSCREEN);
    screen_h = GetSystemMetrics(SM_CYSCREEN);
    for (tries = 0; tries < 150 && !GetModuleHandleA("DriverParallelLines.WidescreenFix.asi"); tries++) Sleep(20);   /* loaded after this one */
    if (tries < 150) {
        uint32_t lo = (uint32_t)GetModuleHandleA("DriverParallelLines.WidescreenFix.asi");
        uint32_t hi = lo + ((IMAGE_NT_HEADERS *)(lo + ((IMAGE_DOS_HEADER *)lo)->e_lfanew))->OptionalHeader.SizeOfImage;
        for (tries = 0; tries < 500 && !(wide && flat); tries++) {      /* the fix sets itself up as the game's code starts */
            body = find(text, size, P_SETMODE, &n);
            if (n == 1 && !wide) {
                DWORD old;
                uint8_t *at = (uint8_t *)(uintptr_t)(body - 6);
                if (at[0] == 0xE9 && VirtualProtect(at, 6, PAGE_EXECUTE_READWRITE, &old)) {
                    wide = chain_mode((uint8_t *)(uintptr_t)body);
                    VirtualProtect(at, 6, old, &old);
                    FlushInstructionCache(GetCurrentProcess(), at, 6);
                }
            }
            body = find(text, size, P_QUADS, &n);
            if (n == 1 && !flat) {
                DWORD old;
                uint8_t *at = (uint8_t *)(uintptr_t)body;
                if (VirtualProtect(at, 5, PAGE_EXECUTE_READWRITE, &old)) {
                    flat = chain_quads(at, lo, hi);
                    VirtualProtect(at, 5, old, &old);
                    FlushInstructionCache(GetCurrentProcess(), at, 5);
                }
            }
            if (!(wide && flat)) Sleep(20);
        }
    }
    wsprintfA(line, "exe base=%08X stamp=%08X\r\n", base, nt->FileHeader.TimeDateStamp);
    put(log, line);
    wsprintfA(line, "screen=%dx%d widescreen=%d menus filled=%d\r\n", screen_w, screen_h, wide, flat);
    put(log, line);
    for (tries = 0; tries < 120 && !refs.life; tries++) {   /* a protected exe unpacks its code late: keep looking for a minute */
        refs = locate(text, size, counts);
        if (!refs.life) Sleep(500);
    }
    wsprintfA(line, "player=%08X (%d) clock=%08X (%d) film=%08X (%d) menus=%08X (%d) ingame=%08X (%d) overlay=%08X (%d) cutscene=%08X (%d) message=%08X (%d) after %d tries\r\n",
              refs.life, counts[0], refs.clock, counts[1], refs.film, counts[2], refs.menus, counts[3], refs.ingame, counts[4],
              refs.overlay, counts[5], refs.cut, counts[6], refs.msg, counts[7], tries);
    put(log, line);
    keys(log, "Input\\Frontend_DI.txt");
    keys(log, "Input\\Simulation_DI.txt");
    if (!refs.life) return 0;
    for (;; Sleep(16)) {
        dpl_view v;
        int s = state(&refs, &v);
        if (s != held) { held = s; same = 0; continue; }
        if (++same < 3 || s == shown) continue;             /* must hold for about 0.05 s, so one odd frame never flips the buttons */
        shown = s;
        {
            BYTE b = (BYTE)s; DWORD w;
            if (bin != INVALID_HANDLE_VALUE) { SetFilePointer(bin, 0, NULL, FILE_BEGIN); WriteFile(bin, &b, 1, &w, NULL); }
        }
        if (lines++ < 3000) {
            wsprintfA(line, "t=%u state=%02X person=%08X vehicle=%08X step=%08X film=%d menu=%d ingame=%d map=%d cutscene=%d message=%d\r\n",
                      GetTickCount(), s, v.person, v.vehicle, v.step, v.film, v.menu, v.ingame, v.map, v.cut, v.msg);
            put(log, line);
        }
    }
}

BOOL WINAPI DllMain(HINSTANCE h, DWORD reason, LPVOID res) {
    (void)res;
    if (reason == DLL_PROCESS_ATTACH) {
        DisableThreadLibraryCalls(h);
        CloseHandle(CreateThread(NULL, 0, run, NULL, 0, NULL));
    }
    return TRUE;
}
#endif
