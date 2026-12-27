shader_type spatial;
render_mode blend_mix, depth_draw_never;
// The same words without a plate: paint on whatever is behind them.
#define BARE
#include "res://shaders/depot/steel_words.gdshaderinc"
