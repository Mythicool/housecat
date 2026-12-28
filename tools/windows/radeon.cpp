// Housecat local edition. The original Windows export runs from game\.
// Seed only an absent graphics file, before Godot initializes RenderingDevice.
// Godot validates the checksum, adapter, driver version, UUID and ABI once
// more before passing any bytes to Vulkan. No game state is bundled.
#define WIN32_LEAN_AND_MEAN
#include <windows.h>
#include <filesystem>
#include <string>
#include <vector>
namespace fs = std::filesystem;

static void note(const char* message) {
    HANDLE h = GetStdHandle(STD_OUTPUT_HANDLE);
    DWORD n;
    if (h && h != INVALID_HANDLE_VALUE) WriteFile(h, message, (DWORD)strlen(message), &n, nullptr);
}

// Check the active Vulkan driver's own compatibility identifier. Use the
// system loader and the basic 1.0 queries only. No logical device is created.
struct InstanceInfo {
    unsigned type = 1;
    const void *next = nullptr;
    unsigned flags = 0;
    const void *app = nullptr;
    unsigned layers = 0;
    const char **layer_names = nullptr;
    unsigned extensions = 0;
    const char **extension_names = nullptr;
};
struct alignas(8) Properties {
    unsigned api, driver, vendor, device, type;
    char name[256];
    unsigned char uuid[16];
    unsigned char limits_and_sparse_properties[2048];
};
static bool compatible(HMODULE dll, const unsigned char *header) {
    auto create = (int (WINAPI*)(const InstanceInfo*, const void*, void**))GetProcAddress(dll,"vkCreateInstance");
    auto destroy = (void (WINAPI*)(void*, const void*))GetProcAddress(dll,"vkDestroyInstance");
    auto enumerate = (int (WINAPI*)(void*, unsigned*, void**))GetProcAddress(dll,"vkEnumeratePhysicalDevices");
    auto get = (void (WINAPI*)(void*, Properties*))GetProcAddress(dll,"vkGetPhysicalDeviceProperties");
    if (!create || !destroy || !enumerate || !get) return false;
    void *instance = nullptr;
    InstanceInfo info;
    if (create(&info, nullptr, &instance) != 0) return false;
    void *devices[16] = {};
    unsigned count = 16;
    bool found = false;
    if (enumerate(instance, &count, devices) == 0) {
        for (unsigned i = 0; i < count; ++i) {
            Properties p{};
            get(devices[i], &p);
            if (!memcmp(header + 16, &p.vendor, 8) && !memcmp(header + 24, &p.driver, 4)
                && !memcmp(header + 28, p.uuid, 16)) found = true;
        }
    }
    destroy(instance, nullptr);
    return found;
}

static void prepare(HINSTANCE app) {
    wchar_t roaming[32768];
    DWORD size = GetEnvironmentVariableW(L"APPDATA",roaming,32768);
    if (!size || size >= 32768 || !fs::path(roaming).is_absolute()) return;
    fs::path folder = fs::path(roaming)/L"Godot"/L"app_userdata"/L"Housecat The Depot"/L"vulkan";
    fs::path output = folder/L"pipelines.forward_plus.amd_radeon_rx_6800_xt.cache";
    if (fs::exists(output)) { note("GRAPHICS existing local pipelines retained\n"); return; }
    auto resource = FindResourceW(app, MAKEINTRESOURCEW(101), RT_RCDATA);
    if (!resource) return;
    DWORD bytes = SizeofResource(app,resource);
    const auto data = (const unsigned char*)LockResource(LoadResource(app,resource));
    if (!data || bytes < 80) return;
    auto dll = LoadLibraryExW(L"vulkan-1.dll", nullptr, LOAD_LIBRARY_SEARCH_SYSTEM32);
    if (!dll) return;
    bool ok = compatible(dll, data);
    FreeLibrary(dll);
    if (!ok) { note("GRAPHICS different device or driver, using normal startup\n"); return; }
    fs::create_directories(folder);
    auto temp = output.wstring() + L"." + std::to_wstring(GetCurrentProcessId()) + L".tmp";
    HANDLE file = CreateFileW(temp.c_str(), GENERIC_WRITE, 0, nullptr, CREATE_NEW, FILE_ATTRIBUTE_NORMAL, nullptr);
    if (file == INVALID_HANDLE_VALUE) return;
    DWORD written = 0;
    bool complete = WriteFile(file, data, bytes, &written, nullptr) && written == bytes;
    CloseHandle(file);
    // MoveFile refuses to replace a cache another instance has just published.
    if (complete && MoveFileW(temp.c_str(), output.c_str())) {
        note("GRAPHICS installed matching RX 6800 XT pipelines\n");
    } else {
        DeleteFileW(temp.c_str());
    }
}

int WINAPI wWinMain(HINSTANCE app, HINSTANCE, PWSTR args, int) {
    wchar_t path[32768];
    DWORD n = GetModuleFileNameW(nullptr,path,32768);
    if (!n || n >= 32768) return 2;
    fs::path game = fs::path(path).parent_path()/L"game"/L"Housecat.exe";
    if (GetFileAttributesW(game.c_str()) != INVALID_FILE_ATTRIBUTES) {
        try { prepare(app); } catch (...) { note("GRAPHICS using normal startup\n"); }
        STARTUPINFOW si{};
        si.cb = sizeof(si);
        PROCESS_INFORMATION pi{};
        std::wstring command = L"\"" + game.wstring() + L"\" --rendering-driver vulkan " + args;
        if (CreateProcessW(game.c_str(),command.data(),nullptr,nullptr,TRUE,0,nullptr,
                           game.parent_path().c_str(),&si,&pi)) {
            CloseHandle(pi.hThread);
            WaitForSingleObject(pi.hProcess, INFINITE);
            DWORD result = 1;
            GetExitCodeProcess(pi.hProcess,&result);
            CloseHandle(pi.hProcess);
            return (int)result;
        }
    }
    MessageBoxW(nullptr,L"Keep the game folder beside Housecat.exe. Extract the whole ZIP before playing.",L"Housecat",MB_ICONERROR);
    return 2;
}
