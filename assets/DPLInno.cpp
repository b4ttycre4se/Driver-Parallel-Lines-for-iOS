/* Driver: Parallel Lines iOS port - C interface over innoextract. See DPLInno.h.
   Replaces innoextract's console output, command line, process launching and GOG RAR helper, none of which exist on iOS. */
#include "DPLInno.h"

#include <algorithm>
#include <cstdio>
#include <cstring>
#include <map>
#include <set>
#include <sstream>
#include <string>

#include <boost/algorithm/string/case_conv.hpp>
#include <boost/algorithm/string/predicate.hpp>
#include <boost/filesystem/directory.hpp>
#include <boost/filesystem/operations.hpp>

#include "cli/extract.hpp"
#include "cli/gog.hpp"
#include "cli/goggalaxy.hpp"
#include "loader/offsets.hpp"
#include "setup/data.hpp"
#include "setup/file.hpp"
#include "setup/info.hpp"
#include "setup/version.hpp"
#include "stream/slice.hpp"
#include "util/console.hpp"
#include "util/fstream.hpp"
#include "util/log.hpp"

#ifdef __APPLE__
/* zlib and bzip2 come with iOS; ask the linker for them so the Xcode project needs no extra entry. */
__asm__(".linker_option \"-lz\"");
__asm__(".linker_option \"-lbz2\"");
#endif

namespace fs = boost::filesystem;

/* ---- progress and cancelling: extract.cpp reports every block it writes to this class ---- */

namespace {
struct cancelled { };
dpl_inno_progress g_cb = nullptr;
void * g_ctx = nullptr;
uint64_t g_since = 0;
const uint64_t kStep = 4u << 20;
}

progress::progress(boost::uint64_t max_value, bool rate)
    : max(max_value), value(0), show_rate(rate), last_status(0), last_time(0), last_rate(0) { }

bool progress::update(boost::uint64_t delta, bool) {
    value += delta;
    g_since += delta;
    if (g_cb && (g_since >= kStep || value == max)) {
        g_since = 0;
        if (g_cb(g_ctx, int64_t(value), int64_t(max))) throw cancelled();
    }
    return false;
}
void progress::show(float, const std::string &) { }
void progress::show_unbounded(float, const std::string &) { }
void progress::clear(ClearMode) { }
void progress::set_enabled(bool) { }
bool progress::is_enabled() { return false; }

namespace color {
shell_command reset = {""}, black = {""}, red = {""}, green = {""}, yellow = {""}, blue = {""}, magenta = {""}, cyan = {""}, white = {""};
shell_command dim_black = {""}, dim_red = {""}, dim_green = {""}, dim_yellow = {""}, dim_blue = {""}, dim_magenta = {""}, dim_cyan = {""}, dim_white = {""};
shell_command current = {""};
void init(is_enabled, is_enabled) { }
}

/* GOG's old RAR-in-.bin installers would need an outside program; they are not supported here. */
namespace gog {
std::string get_game_id(const setup::info &) { return std::string(); }
void probe_bin_files(const extract_options &, const setup::info &, const fs::path &, bool) { }
}

/* ---- helpers ---- */

namespace {

template <size_t N> void put(char (&to)[N], const std::string & s) {
    size_t n = std::min(s.size(), N - 1);
    while (n > 0 && n < s.size() && (static_cast<unsigned char>(s[n]) & 0xC0) == 0x80) n--;   /* never cut a UTF-8 letter */
    std::memcpy(to, s.data(), n);
    to[n] = 0;
}

/* The same choice process_file makes: temporary installer files (DirectX, adverts) and unnamed internal ones are left out. */
std::string target(const setup::info & info, const setup::file_entry & f) {
    if (f.location >= info.data_entries.size() || (f.options & setup::file_entry::DeleteAfterInstall)) return std::string();
    setup::filename_map names;
    names.set_expand(true);
    return boost::algorithm::to_lower_copy(names.convert(f.destination));
}

bool beside(const fs::path & dir, const std::string & name) {
    boost::system::error_code ec;
    if (fs::exists(dir / name, ec)) return true;
    for (fs::directory_iterator i(dir, ec), end; !ec && i != end; i.increment(ec))
        if (boost::iequals(i->path().filename().string(), name)) return true;
    return false;
}

void load(const fs::path & exe, setup::info & info, loader::offsets & offsets) {
    util::ifstream in;
    in.open(exe, std::ios_base::in | std::ios_base::binary);
    if (!in.is_open()) throw std::runtime_error("The file could not be opened.");
    offsets.load(in);
    if (!offsets.found_magic || !offsets.header_offset) throw std::runtime_error("This is not an Inno Setup installer.");
    in.seekg(offsets.header_offset);
    info.load(in, setup::info::entry_types(setup::info::Files) | setup::info::Directories | setup::info::DataEntries
                  | setup::info::NoUnknownVersion);
    gog::parse_galaxy_files(info, false);
}

uint64_t size_of(const setup::info & info, const setup::file_entry & f) {
    uint64_t n = 0;
    if (f.location < info.data_entries.size()) n += info.data_entries[f.location].uncompressed_size;
    for (size_t k = 0; k < f.additional_locations.size(); k++)
        if (f.additional_locations[k] < info.data_entries.size()) n += info.data_entries[f.additional_locations[k]].uncompressed_size;
    return n;
}

void describe(const fs::path & exe, const setup::info & info, const loader::offsets & offsets, dpl_inno_info * out) {
    put(out->title, info.header.app_name.empty() ? info.header.app_versioned_name : info.header.app_name);
    std::ostringstream v;
    v << info.version;
    put(out->version, v.str());
    size_t last = 0;
    std::set<std::string> seen;
    for (size_t i = 0; i < info.files.size(); i++) {
        const setup::file_entry & f = info.files[i];
        std::string path = target(info, f);
        if (path.empty() || !seen.insert(path).second) continue;
        out->files++;
        out->bytes += int64_t(size_of(info, f));
    }
    for (size_t i = 0; i < info.data_entries.size(); i++) {
        last = std::max(last, size_t(info.data_entries[i].chunk.last_slice));
        if (info.data_entries[i].chunk.encryption != stream::Plaintext) out->encrypted = 1;
    }
    if (offsets.data_offset || info.data_entries.empty()) return;          /* one-file installer */
    out->parts = int32_t(last + 1);
    std::string names;
    for (size_t s = 0; s <= last; s++) {
        std::string name = stream::slice_reader::slice_filename(exe.stem().string(), s, info.header.slices_per_disk);
        std::string other = stream::slice_reader::slice_filename(info.header.base_filename, s, info.header.slices_per_disk);
        if (beside(exe.parent_path(), name) || (!info.header.base_filename.empty() && beside(exe.parent_path(), other))) continue;
        out->missing++;
        if (out->missing <= 4) names += (names.empty() ? "" : ", ") + name;
    }
    put(out->missing_names, names);
}

/* A full disk can cut a file short when it is closed, which innoextract does not notice. Look at the finished files. */
void check_sizes(const fs::path & dest, const setup::info & info) {
    std::map<std::string, uint64_t> expect;                                /* a later entry for one path replaces an earlier one */
    for (size_t i = 0; i < info.files.size(); i++) {
        const setup::file_entry & f = info.files[i];
        std::string path = target(info, f);
        if (!path.empty()) expect[path] = size_of(info, f);
    }
    std::set<std::string> found;
    for (fs::recursive_directory_iterator i(dest), end; i != end; ++i) {
        if (!fs::is_regular_file(i->path())) continue;
        std::string rel = boost::algorithm::to_lower_copy(fs::relative(i->path(), dest).string());
        std::map<std::string, uint64_t>::const_iterator e = expect.find(rel);
        if (e == expect.end()) continue;
        if (fs::file_size(i->path()) != e->second)
            throw std::runtime_error("A file was cut short: " + rel + ". The phone may be out of storage.");
        found.insert(rel);
    }
    if (found.size() != expect.size()) throw std::runtime_error("Some files were not unpacked.");
}

int guarded(dpl_inno_info * out, void (*body)(void *), void * arg) {
    try { body(arg); return out->error[0] ? 1 : 0; }
    catch (const cancelled &) { put(out->error, "Cancelled."); return 2; }
    catch (const setup::version_error &) { put(out->error, "This is not an Inno Setup installer, or its version is not known."); }
    catch (const std::exception & e) { put(out->error, e.what()); }
    catch (...) { put(out->error, "Unknown error."); }
    return 1;
}

struct job { const char * exe; const char * dest; dpl_inno_info * out; };

void do_probe(void * p) {
    job & j = *static_cast<job *>(p);
    setup::info info;
    loader::offsets offsets;
    load(j.exe, info, offsets);
    describe(j.exe, info, offsets, j.out);
}

void do_extract(void * p) {
    job & j = *static_cast<job *>(p);
    setup::info info;
    loader::offsets offsets;
    load(j.exe, info, offsets);
    describe(j.exe, info, offsets, j.out);
    if (j.out->encrypted) throw std::runtime_error("This installer needs a password.");
    if (j.out->missing) throw std::runtime_error(std::string("Missing beside the setup file: ") + j.out->missing_names);
    extract_options o;
    o.quiet = o.silent = true;
    o.extract = true;
    o.test = true;                                                         /* with extract: a wrong checksum stops the install */
    o.gog_galaxy = true;
    o.filenames.set_expand(true);
    o.output_dir = j.dest;
    process_file(j.exe, o);
    check_sizes(j.dest, info);
}

} // namespace

extern "C" int dpl_inno_probe(const char * exe, dpl_inno_info * out) {
    std::memset(out, 0, sizeof *out);
    if (!exe) { put(out->error, "bad arguments"); return 1; }
    logger::quiet = true;
    job j = { exe, nullptr, out };
    return guarded(out, do_probe, &j);
}

extern "C" int dpl_inno_extract(const char * exe, const char * dest, dpl_inno_progress cb, void * ctx, dpl_inno_info * out) {
    std::memset(out, 0, sizeof *out);
    if (!exe || !dest) { put(out->error, "bad arguments"); return 1; }
    logger::quiet = true;
    g_cb = cb; g_ctx = ctx; g_since = 0;
    job j = { exe, dest, out };
    int rc = guarded(out, do_extract, &j);
    g_cb = nullptr; g_ctx = nullptr;
    return rc;
}
