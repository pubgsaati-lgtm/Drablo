shader_type canvas_item;
uniform float strength = 1.0;
uniform float phase = 0.0;
void vertex() {
 VERTEX.x += sin(TIME * 1.3 + phase) * strength * pow(1.0 - UV.y, 2.0) * 3.0;
}
