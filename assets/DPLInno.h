/* Driver: Parallel Lines iOS port - reads Inno Setup installers (such as GOG's setup_*.exe + .bin) without running them.
   C interface over innoextract (Daniel Scharrer, zlib licence). One call at a time. */
#ifndef DPL_INNO_H
#define DPL_INNO_H
#include <stdint.h>
#ifdef __cplusplus
extern "C" {
#endif

typedef struct {
    char title[256];       /* the program name stored in the installer, UTF-8 */
    char version[64];      /* installer data version, e.g. 5.5.0 (unicode) */
    int64_t files;         /* files the game installs (temporary installer files excluded) */
    int64_t bytes;         /* their total size once unpacked */
    int32_t parts;         /* .bin files needed; 0 = everything is inside the .exe */
    int32_t missing;       /* how many of those are not beside the .exe */
    int32_t encrypted;     /* 1 = needs a password (not supported) */
    char missing_names[512]; /* the missing names, comma separated (first few) */
    char error[512];       /* empty on success */
} dpl_inno_info;

/* Return nonzero to cancel. Called about every 4 MiB, on the calling thread. */
typedef int (*dpl_inno_progress)(void *ctx, int64_t bytes_done, int64_t bytes_total);

/* Reads only the installer's file list. 0 = it is an Inno Setup installer, 1 = it is not, or cannot be read (see error). */
int dpl_inno_probe(const char *setup_exe, dpl_inno_info *info);

/* Unpacks into dest (must exist). Files land in dest/app/... . Every file's checksum and final size are checked.
   0 = done, 1 = failed (see info->error), 2 = cancelled. The caller removes dest after 1 or 2. */
int dpl_inno_extract(const char *setup_exe, const char *dest, dpl_inno_progress cb, void *ctx, dpl_inno_info *info);

#ifdef __cplusplus
}
#endif
#endif
