// rgvi-baglab (dev only, never shipped): puts one item in an inventory with the game's own script command, called through VISE.
// docs/research/trunk-stash.md, "Putting a bag in a trunk". No addresses of the game's and no hooks, so a runner that changes the
// game's code doesn't matter. Only while the `cheat` saves are active (data\ACTIVE_SAVES.txt beside the plugins folder). What to put where,
// and whether it came, is the script's to work out (dev/scripts/real_garages_cargolab.luau). 0.1.x called the game's inner functions.
//
//   rgvi.bag.add    in   {"inventory":"<8 hex>","parent":"<32 hex>","slot":"<8 hex>","item":"<8 hex>","quantity":"<8 hex>"}
//                         parent: the item's id as INVENTORY::INVENTORY_GET_INVENTORY_ITEM gives it (its first 16 bytes)
//   rgvi.bag.added  out  {"result":"<word>"}: "asked", or why not
#include <vise.hpp>

#include <windows.h>

#include <cstdint>
#include <cstdio>
#include <cstring>
#include <string>
#include <string_view>

namespace {

constexpr const char* kVersion = "0.2.0";
vise::Host g_api(nullptr);

constexpr uint64_t kAddItem = 0x89A26B655BE4EE2Cull; // INVENTORY::_INVENTORY_ADD_ITEM_BY_GUID
constexpr uint32_t kReason = 0x9E01FDAB;             // the game's own transfer between inventories

// What the command reads (fn 0x143EAE9C0, 0x143EA46A0): a script object, known by the number in its type.
struct Type { uint64_t unknown[2]; uint64_t id; };
struct Request {
    const Type* type;
    uint32_t reason;     // +0x08
    uint32_t zero0[6];
    uint32_t item;       // +0x24
    int32_t quantity;    // +0x28
    uint8_t parent[16];  // +0x2C
    uint32_t slot;       // +0x3C
    uint32_t zero1[2];
    uint64_t extra;      // +0x48
};
static_assert(sizeof(Request) == 0x50 && offsetof(Request, item) == 0x24 && offsetof(Request, parent) == 0x2C && offsetof(Request, slot) == 0x3C &&
              offsetof(Request, extra) == 0x48);
constexpr Type kType{{0, 0}, 0xD21B3990DF027728ull};

Request g_request{};
uint32_t g_inventory = 0;
bool g_waiting = false; // events and ticks both come on the script thread

void answer(const char* said)
{
    g_api.log(VISE_LOG_INFO, (std::string("[bag] ") + said).c_str());
    g_api.emit_event("rgvi.bag.added", std::string("{\"result\":\"") + said + "\"}", VISE_EVENT_EMIT_DEFERRED);
}

// natives may only be called from a tick
void VISE_CALL on_tick(void*, double)
{
    if (!g_waiting) return;
    g_waiting = false;
    vise::NativeCall call;
    call.push_u32(g_inventory);
    call.push_u64(reinterpret_cast<uint64_t>(&g_request));
    const auto st = g_api.invoke_native(kAddItem, call);
    char line[120];
    std::snprintf(line, sizeof line, "[bag] item %08X x%d in %08X @%08X: status %d, transaction %08X", g_request.item, g_request.quantity, g_inventory, g_request.slot, int(st), call.return_u32());
    g_api.log(VISE_LOG_INFO, line);
    answer(st == VISE_OK ? "asked" : "VISE couldn't call the game");
}

// `cheat` in <game folder>\data\ACTIVE_SAVES.txt: never on the user's own playthrough
bool cheat_saves()
{
    wchar_t path[1024]{};
    HMODULE self = nullptr;
    GetModuleHandleExW(GET_MODULE_HANDLE_EX_FLAG_FROM_ADDRESS | GET_MODULE_HANDLE_EX_FLAG_UNCHANGED_REFCOUNT, reinterpret_cast<LPCWSTR>(&cheat_saves), &self);
    const DWORD n = GetModuleFileNameW(self, path, 1000);
    if (!n || n >= 1000) return false;
    std::wstring dir(path);
    for (int i = 0; i < 2; ++i) {
        const size_t cut = dir.find_last_of(L"\\/");
        if (cut == std::wstring::npos) return false;
        dir.resize(cut);
    }
    const HANDLE f = CreateFileW((dir + L"\\data\\ACTIVE_SAVES.txt").c_str(), GENERIC_READ, FILE_SHARE_READ | FILE_SHARE_WRITE, nullptr, OPEN_EXISTING, 0, nullptr);
    if (f == INVALID_HANDLE_VALUE) return false;
    char text[16]{};
    DWORD got = 0;
    ReadFile(f, text, 15, &got, nullptr);
    CloseHandle(f);
    std::string_view s(text, got);
    while (!s.empty() && (s.back() == '\n' || s.back() == '\r' || s.back() == ' ')) s.remove_suffix(1);
    return s == "cheat";
}

// "<name>":"<2 hex a byte>", all of it
bool hex_of(std::string_view j, std::string_view name, uint8_t* out, size_t bytes)
{
    const std::string key = "\"" + std::string(name) + "\"";
    size_t p = j.find(key);
    if (p != std::string_view::npos) p = j.find('"', p + key.size());
    if (p == std::string_view::npos || p + 2 * bytes + 1 >= j.size() || j[p + 2 * bytes + 1] != '"') return false;
    for (size_t i = 0; i < 2 * bytes; ++i) {
        const char c = j[p + 1 + i];
        const int v = c >= '0' && c <= '9' ? c - '0' : c >= 'a' && c <= 'f' ? c - 'a' + 10 : -1;
        if (v < 0) return false;
        out[i / 2] = uint8_t(out[i / 2] << 4 | v);
    }
    return true;
}
bool number_of(std::string_view j, std::string_view name, uint32_t& out)
{
    uint8_t b[4]{};
    if (!hex_of(j, name, b, 4)) return false;
    out = uint32_t(b[0]) << 24 | uint32_t(b[1]) << 16 | uint32_t(b[2]) << 8 | b[3];
    return true;
}

void VISE_CALL on_add(void*, vise_str_view_t, vise_str_view_t payload)
{
    const std::string_view j(payload.data ? payload.data : "", payload.data ? payload.len : 0);
    Request r{};
    uint32_t inventory = 0, quantity = 0;
    if (g_waiting) return answer("still busy with the last one");
    if (!cheat_saves()) return answer("only with the cheat saves");
    if (!number_of(j, "inventory", inventory) || !number_of(j, "slot", r.slot) || !number_of(j, "item", r.item) || !number_of(j, "quantity", quantity) ||
        !hex_of(j, "parent", r.parent, 16) || quantity < 1 || quantity > 2500 || (inventory >> 24) != 0xA2) // A2: a vehicle's, never the player's
        return answer("bad request");
    r.type = &kType;
    r.reason = kReason;
    r.quantity = int32_t(quantity);
    g_request = r;
    g_inventory = inventory;
    g_waiting = true;
}

} // namespace

VISE_PLUGIN_ENTRY(const vise_host_api_v1* host, vise_plugin_info_v1* info)
{
    const vise::Host api(host);
    if (const auto st = api.check(); st != VISE_OK) return st;
    if (const auto st = vise::fill_info(info, "rgvi-baglab", kVersion, "Real Garages VI: bag lab (dev)"); st != VISE_OK) return st;
    g_api = api;
    vise_handle_t h{};
    if (!api.has_events() || !api.has_natives() || api.register_tick(&on_tick, nullptr, &h) != VISE_OK) {
        api.log(VISE_LOG_WARN, "[bag] rgvi-baglab is off: this VISE has no events or can't call the game");
        return VISE_OK;
    }
    api.subscribe_event("rgvi.bag.add", &on_add, nullptr, &h);
    api.log(VISE_LOG_INFO, "[bag] rgvi-baglab 0.2.0 ready, through VISE only");
    return VISE_OK;
}
