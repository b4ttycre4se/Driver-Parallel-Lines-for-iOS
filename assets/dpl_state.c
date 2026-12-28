/* Driver: Parallel Lines iOS port - tells the app what is on the screen, and keeps the picture at the phone's own size.
   32-bit .asi, loaded from scripts\ by Ultimate ASI Loader (dinput8.dll). Nothing in the game's files is changed.
   GPL-3.0. The code patterns and structure offsets come from ThirteenAG's WidescreenFixesPack (GPL-3.0),
   DriverParallelLines.FusionFix at c60a6e50a3a98470093acbc8bac9410bce6731bd; the player chain matches ermaccer's DPLHook.

   Writes C:\dpl_state.bin (1 byte) when it changes, and C:\dpl_state.log:
     low 4 bits  0 = no player in the world, 1 = on foot, 2 = in a vehicle
     0x10        game clock stopped (pause menu, map)
     0x20        a full-screen film, or a cutscene drawn by the game (a scripted camera is in use)
     0x40        one of the game's menus is open */
#include <stdint.h>
#if defined(_WIN32)
#include <windows.h>
#endif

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

/* What the hooks saw last. */
static volatile uint32_t menus;              /* one bit for each open menu: 0 main menu, 2 pause, 3 options, 6 garage ... */
static volatile uint32_t camera, scripted;   /* the camera, and the scripted controller put on it (0 = none) */

/* A "Press 'Space' to continue" message lays one steady, see-through, near-black sheet over the whole screen.
   Fades change all the time; a sheet that is always there never counts, because it must have been away first. */
typedef struct { uint32_t seen, since, away, id; float alpha; } dpl_sheet;
static dpl_sheet sheet;

static void sheet_drawn(dpl_sheet *q, float alpha, uint32_t now) {
    float d = alpha - q->alpha;
    int gone = !q->seen || now - q->seen > 250;
    if (gone || d > 0.01f || d < -0.01f) {
        if (gone) { q->away = q->seen ? now - q->seen : 0; q->id++; }
        q->alpha = alpha;
        q->since = now;
    }
    q->seen = now ? now : 1;
}
static int sheet_up(const dpl_sheet *q, uint32_t now) {
    return q->seen && now - q->seen < 250 && q->since && now - q->since >= 300 && q->away >= 1500;
}

typedef struct { uint32_t person, vehicle, step, film, cut, note; } dpl_view;

static void opened(int id) {
    if (id < 0 || id >= 32) return;
    if (id == 0) { menus = 0; scripted = 0; }            /* the main menu: whatever was open or filmed in the last game is over */
    menus |= 1u << id;
}
static void closed(int id) { if (id >= 0 && id < 32) menus &= ~(1u << id); }

/* A menu that stops the game (main, pause, options, take-a-ride pause) cannot be open while the game's clock runs with a player
   in the world. If one still counts as open after 2 seconds of that, its closing was missed. */
#define STOPPING (1u << 0 | 1u << 2 | 1u << 3 | 1u << 8)
static void settle(const dpl_view *v, uint32_t now) {
    static uint32_t since;
    if (!(menus & STOPPING) || !v->person || !(v->step & 0x7FFFFFFF)) { since = 0; return; }
    if (!since) since = now ? now : 1;
    else if (now - since > 2000) { menus &= ~STOPPING; since = 0; }
}

static int state(const dpl_refs *r, dpl_view *v, uint32_t now) {
    uint32_t life = u32(r->life), player = 0, driver = 0, clock;
    int s;
    v->person = v->vehicle = v->step = v->film = v->cut = v->note = 0;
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
    if (scripted && camera && u32(camera + 200) == scripted) { v->cut = 1; if (v->person) s |= 0x20; }
    if (s && !menus && sheet_up(&sheet, now)) v->note = 1;     /* for the log only: it must never choose the buttons */
    if (menus) s |= 0x40;
    return s;
}

/* ---- hooks ---- */

/* Makes `at` jump to `to`. The first `take` bytes (whole instructions, none of them relative) move to `stub`,
   which goes on into the original. Both must be writable. */
static void hook(uint8_t *at, uint8_t *stub, const void *to, int take) {
    int i;
    uint32_t rel;
    for (i = 0; i < take; i++) stub[i] = at[i];
    stub[take] = 0xE9;
    rel = (uint32_t)(uintptr_t)(at + take) - (uint32_t)(uintptr_t)(stub + take + 5);
    for (i = 0; i < 4; i++) stub[take + 1 + i] = (uint8_t)(rel >> (8 * i));
    rel = (uint32_t)(uintptr_t)to - (uint32_t)(uintptr_t)(at + 5);
    at[0] = 0xE9;
    for (i = 0; i < 4; i++) at[1 + i] = (uint8_t)(rel >> (8 * i));
    for (i = 5; i < take; i++) at[i] = 0x90;
}

/* Patterns from ThirteenAG's source (see above); `take` is the length of the whole instructions at the start. */
#define P_ACTIVATE   "56 57 8B F1 8D 44 24 0C 50 8D 4E 08"
#define P_DEACTIVATE "53 56 57 8B F9 8D 44 24 10 50"
#define P_SCRIPT     "56 8B F1 8B 06 FF 50 14 84 C0 0F 85 ? ? ? ? 8B 46 20 83 F8 04 75 ? 6A 00 51 8B C4 83 20 00"
#define P_OVERRIDE   "55 8B EC 83 E4 F0 81 EC C4 00 00 00 53 56 57 8B D9 6A 10 59 8D BB 80 00 00 00 8D 73 40 F3 A5"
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

static uint32_t film_at;                     /* where the game keeps "a film is playing" */

/* `from`: colour (r, g, b, a), place (x, y, w, h), then picture corners: 12 floats each. `to`: 24 floats each, as drawn. */
static void quads(uint32_t count, const float *from, float *to, float squeeze, uint32_t now) {
    int film = film_at && *(volatile uint32_t *)(uintptr_t)film_at == 1;     /* inside the exe: always readable */
    uint32_t i;
    if (count > 20000) return;
    if (!sheet.seen) sheet.seen = now ? now : 1;      /* from here on, "away" can be measured */
    for (i = 0; i < count; i++, from += 12, to += 24) {
        if (whole(from)) {
            if (!film && from[0] < 0.15f && from[1] < 0.15f && from[2] < 0.15f && from[3] > 0.12f && from[3] < 0.75f)
                sheet_drawn(&sheet, from[3], now);
            if (!film) continue;                      /* the fix already draws these across the whole screen */
        }
        if (film && !menus) continue;                 /* a story film keeps its shape; the one behind the menus fills the screen */
        if (squeeze < 0.995f) widen(to, squeeze);
    }
}

#define P_QUADS "E8 ? ? ? ? 8B 45 08 8B 4D 0C 89 45 E8 8B"

#if defined(__i386__)
typedef void(__attribute__((fastcall)) *quads_fn)(void *, void *, uint32_t *, float *);
static quads_fn old_quads;
static void __attribute__((fastcall)) on_quads(void *self, void *edx, uint32_t *batch, float *out);

typedef int(__attribute__((thiscall)) *menu_fn)(void *, int);
typedef void(__attribute__((thiscall)) *script_fn)(void *, int, int);
typedef void *(__attribute__((thiscall)) *override_fn)(void *, void *, int);
typedef void *(__attribute__((thiscall)) *mode_fn)(void *, int, int, int);
static menu_fn old_activate, old_deactivate;
static script_fn old_script;
static override_fn old_override;
static mode_fn old_mode;
static int in_script, screen_w, screen_h;

static int __attribute__((fastcall)) on_activate(void *self, void *edx, int id) {
    (void)edx;
    opened(id);
    return old_activate(self, id);
}
static int __attribute__((fastcall)) on_deactivate(void *self, void *edx, int id) {
    (void)edx;
    closed(id);
    return old_deactivate(self, id);
}
/* The game picks a cutscene camera inside this call; every other camera change happens outside it. */
static void __attribute__((fastcall)) on_script(void *self, void *edx, int event, int context) {
    int before = in_script;
    (void)edx;
    in_script = 1;
    old_script(self, event, context);
    in_script = before;
}
static void *__attribute__((fastcall)) on_override(void *self, void *edx, void *controller, int blend) {
    void *result = old_override(self, controller, blend);
    (void)edx;
    scripted = 0;
    camera = (uint32_t)(uintptr_t)self;
    if (in_script) scripted = (uint32_t)(uintptr_t)controller;
    return result;
}
static void __attribute__((fastcall)) on_quads(void *self, void *edx, uint32_t *batch, float *out) {
    float squeeze = screen_w > screen_h && screen_h > 0 ? (16.0f / 9.0f) * (float)screen_h / (float)screen_w : 1.0f;
    old_quads(self, edx, batch, out);
    if (batch[0]) quads(batch[0], (const float *)(uintptr_t)batch[2], out, squeeze, GetTickCount());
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

static int hooked[4];   /* open menu, close menu, scripted camera, camera change */

/* Runs before the game's own code, so nothing is inside these functions yet. */
static void install(uint32_t text, uint32_t size) {
    static const char *const pattern[4] = {P_ACTIVATE, P_DEACTIVATE, P_SCRIPT, P_OVERRIDE};
    static const int take[4] = {8, 5, 5, 6};
    uint8_t *at[4], *stubs;
    int i, n;
    DWORD old;
    for (i = 0; i < 4; i++) {
        at[i] = (uint8_t *)(uintptr_t)find(text, size, pattern[i], &n);
        if (n != 1) at[i] = NULL;
    }
    stubs = VirtualAlloc(NULL, 4096, MEM_COMMIT | MEM_RESERVE, PAGE_EXECUTE_READWRITE);
    if (!stubs) return;
    old_activate = (menu_fn)(void *)stubs;
    old_deactivate = (menu_fn)(void *)(stubs + 32);
    old_script = (script_fn)(void *)(stubs + 64);
    old_override = (override_fn)(void *)(stubs + 96);
    for (i = 0; i < 4; i++) {
        const void *to = i == 0 ? (const void *)on_activate : i == 1 ? (const void *)on_deactivate
                       : i == 2 ? (const void *)on_script : (const void *)on_override;
        if (!at[i] || !at[i ^ 1]) continue;                  /* a pair works together or not at all */
        if (!VirtualProtect(at[i], 16, PAGE_EXECUTE_READWRITE, &old)) continue;
        hook(at[i], stubs + 32 * i, to, take[i]);
        VirtualProtect(at[i], 16, old, &old);
        FlushInstructionCache(GetCurrentProcess(), at[i], 16);
        hooked[i] = 1;
    }
    FlushInstructionCache(GetCurrentProcess(), stubs, 4096);
}

static int code_of(uint32_t *text, uint32_t *size) {
    uint32_t base = (uint32_t)GetModuleHandleA(NULL);
    IMAGE_NT_HEADERS *nt = (IMAGE_NT_HEADERS *)(base + ((IMAGE_DOS_HEADER *)base)->e_lfanew);
    IMAGE_SECTION_HEADER *sec = IMAGE_FIRST_SECTION(nt);
    *text = base + sec->VirtualAddress;
    *size = sec->Misc.VirtualSize;
    return 1;
}

static DWORD WINAPI run(LPVOID arg) {
    uint32_t base = (uint32_t)GetModuleHandleA(NULL);
    IMAGE_NT_HEADERS *nt = (IMAGE_NT_HEADERS *)(base + ((IMAGE_DOS_HEADER *)base)->e_lfanew);
    uint32_t text, size, body;
    HANDLE bin = CreateFileA("C:\\dpl_state.bin", GENERIC_WRITE, FILE_SHARE_READ | FILE_SHARE_WRITE, NULL, CREATE_ALWAYS, 0, NULL);
    HANDLE log = CreateFileA("C:\\dpl_state.log", GENERIC_WRITE, FILE_SHARE_READ | FILE_SHARE_WRITE, NULL, CREATE_ALWAYS, 0, NULL);
    dpl_refs refs = {0, 0, 0};
    int counts[3] = {0, 0, 0}, tries, shown = -1, held = -1, same = 0, lines = 0, wide = 0, flat = 0, n;
    char line[256];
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
    wsprintfA(line, "screen=%dx%d widescreen=%d menus filled=%d menu hooks=%d%d camera hooks=%d%d\r\n", screen_w, screen_h, wide, flat, hooked[0], hooked[1], hooked[2], hooked[3]);
    put(log, line);
    for (tries = 0; tries < 120 && !refs.life; tries++) {   /* a protected exe unpacks its code late: keep looking for a minute */
        refs = locate(text, size, counts);
        if (!refs.life) Sleep(500);
    }
    wsprintfA(line, "player=%08X (%d) clock=%08X (%d) film=%08X (%d) after %d tries\r\n",
              refs.life, counts[0], refs.clock, counts[1], refs.film, counts[2], tries);
    put(log, line);
    film_at = refs.film;
    if (!refs.life) return 0;
    for (;; Sleep(50)) {
        dpl_view v;
        int s = state(&refs, &v, GetTickCount());
        settle(&v, GetTickCount());
        if (s != held) { held = s; same = 0; continue; }
        if (++same < 2 || s == shown) continue;             /* must hold for 0.1 s, so one odd frame never flips the buttons */
        shown = s;
        {
            BYTE b = (BYTE)s; DWORD w;
            if (bin != INVALID_HANDLE_VALUE) { SetFilePointer(bin, 0, NULL, FILE_BEGIN); WriteFile(bin, &b, 1, &w, NULL); }
        }
        if (lines++ < 3000) {
            wsprintfA(line, "t=%u state=%02X person=%08X vehicle=%08X step=%08X film=%08X cut=%u note=%u sheet=%d menus=%X\r\n",
                      GetTickCount(), s, v.person, v.vehicle, v.step, v.film, v.cut, v.note, (int)(sheet.alpha * 100), menus);
            put(log, line);
        }
    }
}

BOOL WINAPI DllMain(HINSTANCE h, DWORD reason, LPVOID res) {
    (void)res;
    if (reason == DLL_PROCESS_ATTACH) {
        uint32_t text, size;
        DisableThreadLibraryCalls(h);
        code_of(&text, &size);
        install(text, size);
        CloseHandle(CreateThread(NULL, 0, run, NULL, 0, NULL));
    }
    return TRUE;
}
#endif
