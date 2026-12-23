shader_type canvas_item;
// Bends a plant in the breeze. The bottom edge stays planted.
uniform float amount = 5.0;

void vertex() {
	float place = (MODEL_MATRIX * vec4(0.0, 0.0, 0.0, 1.0)).x;
	float height = 1.0 - UV.y;
	VERTEX.x += (sin(TIME * 1.7 + place * 0.011) + 0.4 * sin(TIME * 3.9 + place * 0.03)) * amount * height * height;
}
