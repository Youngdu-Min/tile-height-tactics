shader_type spatial;
// 뒤를 가리고 있어 잠시 반투명해진 타일 기둥
render_mode depth_draw_never;

#define SEE_THROUGH
#include "res://shaders/tile_body.gdshaderinc"
