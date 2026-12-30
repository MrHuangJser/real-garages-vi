// rgvi-pictures: the game's own studio pictures of its vehicles, for the Sunshine app in Real Garages VI (a VISE plugin, game build
// 1.0.2.1). We ship no picture of the game's: those asked for are read from the player's own copy, data\ttdb\ui\ttdb_ui.ttpf, and put as
// small JPEGs in the app's folder (scripts\real_garages_phone\apps\sunshine\cars\<model>.jpg), where its page shows them. Nothing of the
// game is hooked or changed, its file is only read, and it's all done on a thread of its own that ends when there's nothing left to do.
//
// The reader is ttpf.cpp from Kerosene (MIT, third_party/LICENSE-Kerosene.txt; a port of bcpack-rs, its notices are in the file). Where
// the store is, whatever the game runs on, and the pictures with a name of their own are from Kerosene's vpreview.cpp.
//
// Events (VISE event bus, JSON payloads):
//   rgvi.pictures.want  in  {"models":"banshee,avarus"}: makes the ones that aren't there yet
#include <vise.hpp>

#include <windows.h>
#include <psapi.h>
#include <wincodec.h>
#include <winternl.h>

#include <algorithm>
#include <cstdio>
#include <cstring>
#include <deque>
#include <mutex>
#include <set>
#include <string>
#include <string_view>
#include <thread>
#include <vector>

#include "ttpf.h"

namespace {

constexpr const char* kVersion = "1.0.1";
constexpr ULONGLONG kLookAgainMs = 30000; // the store not found (the game may not have its files open yet): looked for again after this

vise::Host g_api{nullptr};
std::mutex g_lock;
std::deque<std::string> g_queue;
std::set<std::string> g_done; // made, there already, or without a picture: not asked twice in a session
bool g_running = false, g_open = false;
ULONGLONG g_looked = 0;

void say(vise_log_level_t level, const std::string& s)
{
    g_api.log(level, s.c_str());
}

std::string narrow(const std::wstring& w)
{
    std::string s(size_t(WideCharToMultiByte(CP_UTF8, 0, w.data(), int(w.size()), nullptr, 0, nullptr, nullptr)), '\0');
    WideCharToMultiByte(CP_UTF8, 0, w.data(), int(w.size()), s.data(), int(s.size()), nullptr, nullptr);
    return s;
}

// The game's names that aren't GRID_SML_L_VEH_<MODEL> (Kerosene): spelled with an underscore, or only as one of the model's presets
constexpr const char* kNames[][2] = {
    {"cometretro", "COMET_RETRO"}, {"italirsx", "ITALI_RSX"}, {"wymankitcar", "WYMAN_KITCAR"}, {"216cstreamer", "216C_STREAMER"},
    {"comet7", "COMET7_EXCON_MOTEL_SALTON_PRESET1"}, {"gauntlet5", "GAUNTLET5_EXCON_SHIPPINGCONTAINER_PRESET1"},
    {"tulip2", "TULIP2_CMP_S4S_IMPORTGARAGE_PRESET01"}, {"baller8", "BALLER8_UNIQUE_WASHINGTONBEACH_BLACK_PRESET1"},
    {"coastguard", "COASTGUARD_POLICE"}, {"polmav", "POLMAV_UNIQUE_POLICESPECIAL_PRESET1"}, {"digger", "DIGGER_BUCKET"},
    {"taco", "TACO_TRUCK"}, {"inflatableflamingo", "FLAMINGO"},
};

uint64_t key_of(const std::string& model)
{
    std::string name = model; // (the key is of the lower-case name)
    for (const auto& n : kNames)
        if (model == n[0]) name = n[1];
    return ttpf::name64("GRID_SML_L_VEH_" + name);
}

// ---- the game's store of pictures ----------------------------------------------------------------------------------------
// Most compatibility layers don't run from the game's folder, but whatever runs it, the game reads its files through this process: the
// ones it has open or mapped lead to its folder. A pack's patch layer has a small store of the same name, so the largest one found wins.

long long file_size(const std::wstring& p)
{
    WIN32_FILE_ATTRIBUTE_DATA d{};
    if (!GetFileAttributesExW(p.c_str(), GetFileExInfoStandard, &d) || (d.dwFileAttributes & FILE_ATTRIBUTE_DIRECTORY)) return -1;
    return (static_cast<long long>(d.nFileSizeHigh) << 32) | d.nFileSizeLow;
}

struct Finder {
    std::set<std::wstring> looked;
    std::wstring best;
    long long size = -1;

    // The folder of a file, and up to four above it
    void from(std::wstring p)
    {
        if (p.rfind(L"\\\\?\\UNC\\", 0) == 0) p = L"\\\\" + p.substr(8);
        else if (p.rfind(L"\\\\?\\", 0) == 0) p = p.substr(4);
        std::wstring low = p;
        for (wchar_t& c : low) c = wchar_t(towlower(c));
        if (low.find(L"\\windows\\") != low.npos || low.find(L"\\programdata\\") != low.npos) return;
        for (int up = 0; up < 6; ++up) {
            const size_t cut = p.find_last_of(L"\\/");
            if (cut == p.npos || looked.size() > 2000) return;
            p.resize(cut);
            if (!looked.insert(p).second) return; // it and those above it were looked at
            const std::wstring store = p + L"\\data\\ttdb\\ui\\ttdb_ui.ttpf";
            if (const long long n = file_size(store); n > size) best = store, size = n;
        }
    }
};

struct HandleEntry { HANDLE value; ULONG_PTR handle_count, pointer_count; ULONG access, type_index, attributes, reserved; };
struct HandleSnapshot { ULONG_PTR count, reserved; HandleEntry handles[1]; };

void open_files(Finder& f)
{
    using Query = LONG(NTAPI*)(HANDLE, ULONG, PVOID, ULONG, PULONG);
    std::vector<HANDLE> hs;
    if (const HMODULE nt = GetModuleHandleW(L"ntdll.dll"))
        if (const auto query = reinterpret_cast<Query>(reinterpret_cast<void*>(GetProcAddress(nt, "NtQueryInformationProcess")))) {
            std::vector<unsigned char> buf(1 << 20);
            for (int i = 0; i < 4; ++i) {
                ULONG need = 0;
                const LONG st = query(GetCurrentProcess(), 51 /* its handles */, buf.data(), ULONG(buf.size()), &need);
                if (st >= 0) {
                    const auto* s = reinterpret_cast<const HandleSnapshot*>(buf.data());
                    for (ULONG_PTR k = 0; k < s->count; ++k) hs.push_back(s->handles[k].value);
                    break;
                }
                if (st != LONG(0xC0000004)) break; // too small a buffer is tried again, anything else isn't there (Wine)
                buf.resize((std::max)(size_t(need) + 65536, buf.size() * 2));
            }
        }
    if (hs.empty())
        for (uintptr_t v = 4; v < 0x20000; v += 4) hs.push_back(reinterpret_cast<HANDLE>(v));
    std::vector<wchar_t> path(4096);
    for (const HANDLE h : hs) {
        if (GetFileType(h) != FILE_TYPE_DISK) continue; // asking a pipe its name can block
        const DWORD n = GetFinalPathNameByHandleW(h, path.data(), DWORD(path.size() - 1), FILE_NAME_NORMALIZED | VOLUME_NAME_DOS);
        if (n && n < path.size() - 1) f.from(std::wstring(path.data(), n));
    }
}

void mapped_files(Finder& f)
{
    std::vector<std::pair<std::wstring, std::wstring>> drives; // \Device\HarddiskVolume3 -> C:
    wchar_t letters[512]{}, dev[512]{}, name[2048];
    if (GetLogicalDriveStringsW(511, letters))
        for (const wchar_t* d = letters; *d; d += wcslen(d) + 1)
            if (QueryDosDeviceW(std::wstring(d, 2).c_str(), dev, 511)) drives.emplace_back(dev, std::wstring(d, 2));
    const void* last = nullptr;
    MEMORY_BASIC_INFORMATION m;
    for (const char* a = nullptr; VirtualQuery(a, &m, sizeof m) == sizeof m; a = static_cast<const char*>(m.BaseAddress) + m.RegionSize) {
        if ((m.Type != MEM_MAPPED && m.Type != MEM_IMAGE) || m.AllocationBase == last) continue;
        last = m.AllocationBase;
        const DWORD n = GetMappedFileNameW(GetCurrentProcess(), m.BaseAddress, name, 2047);
        const std::wstring p(name, n);
        for (const auto& [from, to] : drives)
            if (p.size() > from.size() && _wcsnicmp(p.c_str(), from.c_str(), from.size()) == 0 && p[from.size()] == L'\\') {
                f.from(to + p.substr(from.size()));
                break;
            }
    }
}

std::wstring find_store()
{
    Finder f;
    open_files(f);
    if (f.size < 0) mapped_files(f);
    if (f.size < 0) {
        wchar_t p[2048]{};
        if (GetModuleFileNameW(nullptr, p, 2047)) f.from(p);
        if (GetCurrentDirectoryW(2000, p)) f.from(std::wstring(p) + L"\\-");
    }
    return f.best;
}

// ---- the app's folder ----------------------------------------------------------------------------------------------------

// scripts\real_garages_phone\apps\sunshine beside our plugins folder; empty if the app isn't there. With enable_plugin_watch on,
// VISE runs a copy of this plugin from plugins\.vise-hot, one folder further down (GitHub issue 18).
std::wstring app_folder()
{
    HMODULE self = nullptr;
    wchar_t p[2048]{};
    GetModuleHandleExW(GET_MODULE_HANDLE_EX_FLAG_FROM_ADDRESS | GET_MODULE_HANDLE_EX_FLAG_UNCHANGED_REFCOUNT, reinterpret_cast<LPCWSTR>(&app_folder), &self);
    if (!GetModuleFileNameW(self, p, 2047)) return {};
    std::wstring s(p);
    for (int i = 0; i < 2; ++i) {
        const size_t cut = s.find_last_of(L"\\/");
        if (cut == s.npos) return {};
        if (i == 1 && !_wcsicmp(s.c_str() + cut + 1, L".vise-hot")) --i; // the copies' folder doesn't count
        s.resize(cut);
    }
    s += L"\\scripts\\real_garages_phone\\apps\\sunshine";
    return file_size(s + L"\\index.html") < 0 ? std::wstring() : s;
}

template <class T> struct Com {
    T* p = nullptr;
    ~Com() { if (p) p->Release(); }
    T* operator->() const { return p; }
};

bool write_jpeg(const std::wstring& path, ttpf::Picture& pic)
{
    Com<IWICImagingFactory> wic;
    Com<IWICBitmap> bitmap;
    Com<IWICFormatConverter> plain;
    Com<IWICStream> stream;
    Com<IWICBitmapEncoder> encoder;
    Com<IWICBitmapFrameEncode> frame;
    Com<IPropertyBag2> options;
    const UINT w = UINT(pic.width), h = UINT(pic.height);
    WICPixelFormatGUID format = GUID_WICPixelFormat24bppBGR;
    PROPBAG2 name{};
    name.pstrName = const_cast<LPOLESTR>(L"ImageQuality");
    VARIANT quality{};
    quality.vt = VT_R4;
    quality.fltVal = 0.88f;
    return SUCCEEDED(CoCreateInstance(CLSID_WICImagingFactory, nullptr, CLSCTX_INPROC_SERVER, IID_PPV_ARGS(&wic.p)))
        && SUCCEEDED(wic->CreateBitmapFromMemory(w, h, GUID_WICPixelFormat32bppBGR, w * 4, w * h * 4, reinterpret_cast<BYTE*>(pic.bgra.data()), &bitmap.p))
        && SUCCEEDED(wic->CreateFormatConverter(&plain.p))
        && SUCCEEDED(plain->Initialize(bitmap.p, format, WICBitmapDitherTypeNone, nullptr, 0, WICBitmapPaletteTypeCustom))
        && SUCCEEDED(wic->CreateStream(&stream.p))
        && SUCCEEDED(stream->InitializeFromFilename(path.c_str(), GENERIC_WRITE))
        && SUCCEEDED(wic->CreateEncoder(GUID_ContainerFormatJpeg, nullptr, &encoder.p))
        && SUCCEEDED(encoder->Initialize(stream.p, WICBitmapEncoderNoCache))
        && SUCCEEDED(encoder->CreateNewFrame(&frame.p, &options.p))
        && SUCCEEDED(options->Write(1, &name, &quality))
        && SUCCEEDED(frame->Initialize(options.p))
        && SUCCEEDED(frame->SetSize(w, h))
        && SUCCEEDED(frame->SetPixelFormat(&format))
        && SUCCEEDED(frame->WriteSource(plain.p, nullptr))
        && SUCCEEDED(frame->Commit())
        && SUCCEEDED(encoder->Commit());
}

// ---- the thread ----------------------------------------------------------------------------------------------------------

bool open_store()
{
    if (g_open) return true;
    if (g_looked && GetTickCount64() - g_looked < kLookAgainMs) return false;
    g_looked = GetTickCount64();
    const std::wstring store = find_store();
    std::string why;
    g_open = !store.empty() && ttpf::open(store, &why);
    if (g_open) say(VISE_LOG_INFO, "rgvi-pictures: the game's pictures of its vehicles are in " + narrow(store));
    else say(VISE_LOG_WARN, "rgvi-pictures: " + (store.empty() ? std::string("the game's file of pictures wasn't found") : why) + "; the app shows icons");
    return g_open;
}

// "made", "there", "none" (the game has no picture of it), or why it failed
std::string make(const std::wstring& folder, const std::string& model)
{
    const std::wstring base = folder + L"\\" + std::wstring(model.begin(), model.end());
    if (file_size(base + L".jpg") > 0) return "there";
    if (!ttpf::has(key_of(model))) return "none";
    ttpf::Picture pic;
    std::string why;
    if (!ttpf::decode(key_of(model), &pic, 1, &why) || pic.width <= 0 || pic.height <= 0) return "not read: " + why;
    // under another name until it's whole: the page may ask for it at any moment
    if (!write_jpeg(base + L".tmp", pic) || !MoveFileExW((base + L".tmp").c_str(), (base + L".jpg").c_str(), MOVEFILE_REPLACE_EXISTING)) {
        DeleteFileW((base + L".tmp").c_str());
        return "not written";
    }
    return "made";
}

void work()
{
    const bool com = SUCCEEDED(CoInitializeEx(nullptr, COINIT_MULTITHREADED));
    const std::wstring app = app_folder(), folder = app + L"\\cars";
    if (!app.empty()) CreateDirectoryW(folder.c_str(), nullptr);
    int made = 0;
    for (;;) {
        std::string model;
        {
            std::lock_guard<std::mutex> lock(g_lock);
            if (g_queue.empty() || app.empty()) {
                g_queue.clear();
                g_running = false;
                break;
            }
            model = g_queue.front();
            g_queue.pop_front();
        }
        const std::wstring file = folder + L"\\" + std::wstring(model.begin(), model.end()) + L".jpg";
        if (file_size(file) <= 0 && !open_store()) continue; // asked for again later
        const std::string how = make(folder, model);
        if (how == "made") ++made;
        else if (how.rfind("not ", 0) == 0) say(VISE_LOG_WARN, "rgvi-pictures: " + model + ": " + how);
        std::lock_guard<std::mutex> lock(g_lock);
        g_done.insert(model);
    }
    if (made) say(VISE_LOG_INFO, "rgvi-pictures: " + std::to_string(made) + " made for the app");
    if (com) CoUninitialize();
}

void VISE_CALL on_want(void*, vise_str_view_t, vise_str_view_t payload)
{
    const std::string_view j(payload.data ? payload.data : "", payload.data ? payload.len : 0);
    size_t at = j.find("\"models\"");
    at = at == j.npos ? at : j.find('"', at + 8);
    const size_t end = at == j.npos ? at : j.find('"', at + 1);
    if (end == j.npos) return;
    std::lock_guard<std::mutex> lock(g_lock);
    std::string model;
    for (size_t i = at + 1; i <= end; ++i) {
        const char c = j[i];
        // a model's name and nothing else: it becomes a file's name
        if ((c >= 'a' && c <= 'z') || (c >= '0' && c <= '9') || c == '_') { model += c; continue; }
        if (!model.empty() && model.size() <= 40 && !g_done.count(model) && std::find(g_queue.begin(), g_queue.end(), model) == g_queue.end())
            g_queue.push_back(model);
        model.clear();
    }
    if (g_queue.empty() || g_running) return;
    // the thread holds this plugin in memory until it's done
    HMODULE self = nullptr;
    if (!GetModuleHandleExW(GET_MODULE_HANDLE_EX_FLAG_FROM_ADDRESS, reinterpret_cast<LPCWSTR>(&app_folder), &self)) return;
    const HANDLE t = CreateThread(nullptr, 0, [](void* m) -> DWORD {
        try { work(); } catch (...) { std::lock_guard<std::mutex> l(g_lock); g_queue.clear(); g_running = false; }
        FreeLibraryAndExitThread(static_cast<HMODULE>(m), 0);
    }, self, 0, nullptr);
    if (!t) { FreeLibrary(self); return; }
    SetThreadPriority(t, THREAD_PRIORITY_BELOW_NORMAL);
    CloseHandle(t);
    g_running = true;
}

} // namespace

VISE_PLUGIN_ENTRY(const vise_host_api_v1* host, vise_plugin_info_v1* info)
{
    const vise::Host api(host);
    if (const auto st = api.check(); st != VISE_OK) return st;
    if (const auto st = vise::fill_info(info, "rgvi-pictures", kVersion, "Real Garages VI: pictures of your vehicles in the Sunshine app"); st != VISE_OK)
        return st;
    g_api = api;
    if (!api.has_events()) {
        api.log(VISE_LOG_WARN, "rgvi-pictures: this VISE has no events; the app shows icons");
        return VISE_OK;
    }
    vise_handle_t h{};
    api.subscribe_event("rgvi.pictures.want", &on_want, nullptr, &h);
    api.log(VISE_LOG_INFO, std::string("rgvi-pictures ") + kVersion + " loaded");
    return VISE_OK;
}
