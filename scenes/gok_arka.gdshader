shader_type canvas_item;

uniform vec2 suzulme = vec2(0.0);
uniform float salinim = 0.0;

const float HIZ = 6.2831853 / 30.0;
const float DALGA = 0.011;

void vertex() {
	if (salinim > 0.0) {
		float x = (MODEL_MATRIX * vec4(0.0, 0.0, 0.0, 1.0)).x;
		VERTEX.x += sin(TIME * HIZ + x * DALGA) * salinim;
		VERTEX.y += sin(TIME * HIZ * 0.75 + x * DALGA * 1.7) * salinim * 0.35;
	}
	UV -= suzulme * TIME * TEXTURE_PIXEL_SIZE;
}
