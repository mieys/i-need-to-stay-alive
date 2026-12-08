shader_type canvas_item;

uniform sampler2D history : hint_screen_texture, filter_linear;

uniform vec2 sources[8];
uniform int source_count = 0;

uniform vec2 half_extent = vec2(0.3, 0.4);

uniform float edge_softness : hint_range(0.0, 1.0) = 0.2;

uniform vec2 shift_uv = vec2(0.0);
uniform float history_keep : hint_range(0.0, 1.0) = 1.0;

uniform float up_step = 0.03;
uniform float down_step = 0.02;

uniform sampler2D occluders : filter_nearest, repeat_disable;
uniform bool occluder_enabled = false;
uniform vec2 occluder_grid_origin = vec2(0.0);
uniform vec2 occluder_grid_size = vec2(1.0);
uniform vec2 uv_to_cell_scale = vec2(1.0);
uniform vec2 uv_to_cell_offset = vec2(0.0);
uniform vec2 source_cells[8];
uniform float min_wall_crossing = 0.75;

bool is_occluder(ivec2 cell) {
	vec2 rel = vec2(cell) - occluder_grid_origin;
	if (rel.x < 0.0 || rel.y < 0.0 || rel.x >= occluder_grid_size.x || rel.y >= occluder_grid_size.y) {
		return false;
	}
	return texelFetch(occluders, ivec2(rel), 0).r > 0.5;
}

bool ray_blocked(vec2 a, vec2 b) {
	vec2 d = b - a;
	ivec2 cell = ivec2(floor(a));
	ivec2 end_cell = ivec2(floor(b));
	ivec2 stp = ivec2(d.x > 0.0 ? 1 : -1, d.y > 0.0 ? 1 : -1);
	vec2 inv = 1.0 / max(abs(d), vec2(0.000001));
	vec2 to_edge = vec2(
		d.x > 0.0 ? float(cell.x + 1) - a.x : a.x - float(cell.x),
		d.y > 0.0 ? float(cell.y + 1) - a.y : a.y - float(cell.y));
	vec2 t_max = to_edge * inv;
	float ray_length = length(d);
	bool ignore_exit = is_occluder(cell);
	bool entered = ignore_exit;
	float t_enter = 0.0;
	for (int i = 0; i < 96; i++) {
		if (cell == end_cell || min(t_max.x, t_max.y) > 1.0) {
			break;
		}
		float t_cross = min(t_max.x, t_max.y);
		if (t_max.x < t_max.y) {
			cell.x += stp.x;
			t_max.x += inv.x;
		} else {
			cell.y += stp.y;
			t_max.y += inv.y;
		}
		if (is_occluder(cell)) {
			if (!entered) {
				entered = true;
				t_enter = t_cross;
			}
		} else if (entered) {
			if (ignore_exit) {
				ignore_exit = false;
				entered = false;
				continue;
			}
			if ((t_cross - t_enter) * ray_length >= min_wall_crossing) {
				return true;
			}
			entered = false;
		}
	}
	return false;
}

void fragment() {
	float half_band = max(edge_softness, 0.01) * 0.5;
	vec2 pixel_cell = UV * uv_to_cell_scale + uv_to_cell_offset;

	float target_v = 0.0;
	for (int i = 0; i < 8; i++) {
		if (i >= source_count) {
			break;
		}
		float dist = length((UV - sources[i]) / half_extent);
		float vis = 1.0 - smoothstep(1.0 - half_band, 1.0 + half_band, dist);
		if (vis <= target_v) {
			continue;
		}
		if (occluder_enabled && ray_blocked(source_cells[i], pixel_cell)) {
			continue;
		}
		target_v = vis;
	}

	float old_v = texture(history, SCREEN_UV + shift_uv).r * history_keep;
	float v = target_v > old_v ? min(old_v + up_step, target_v) : max(old_v - down_step, target_v);
	COLOR = vec4(v, v, v, 1.0);
}
