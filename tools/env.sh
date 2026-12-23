# Shared by all tools: where the project and the Godot program are.
ROOT="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd -W)"
GDEXE=$(ls "$LOCALAPPDATA"/Microsoft/WinGet/Packages/GodotEngine.GodotEngine_*/Godot_v*_console.exe 2>/dev/null | sort | tail -1)
GAME="$ROOT/game"
clean_log() { grep -avP "^Godot Engine v|^Vulkan [0-9]|^\s*$|OpenGL API|GDScript backtrace|^\s+\[[0-9]+\]|Unreferenced static|RID allocations|PagedAllocator|leaked|Leaked|at: (_free_rids|finalize|cleanup|~|unref)|\x1b\[" "$1" | awk '!seen[$0]++' | cut -c1-${WIDE:-240} | head -${LINES_MAX:-60}; }
