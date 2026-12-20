#pragma once

#include <godot_cpp/classes/node.hpp>
#include <godot_cpp/variant/array.hpp>
#include <godot_cpp/variant/dictionary.hpp>
#include <godot_cpp/variant/packed_byte_array.hpp>
#include <godot_cpp/variant/packed_float32_array.hpp>
#include <godot_cpp/variant/packed_float64_array.hpp>
#include <godot_cpp/variant/packed_int32_array.hpp>
#include <godot_cpp/variant/packed_int64_array.hpp>
#include <godot_cpp/variant/packed_vector2_array.hpp>
#include <godot_cpp/variant/rid.hpp>

#include <cstdint>
#include <algorithm>
#include <unordered_map>
#include <vector>

namespace godot {

class EnemyWorld : public Node {
	GDCLASS(EnemyWorld, Node)

public:
	enum Flag : uint32_t {
		F_DEAD = 1u << 0,
		F_FROZEN = 1u << 1,
		F_ROOTED = 1u << 2,
		F_ATTACK_LOCK = 1u << 3,
		F_ABILITY_LOCK = 1u << 4,
		F_RANGED = 1u << 5,
		F_BOSS = 1u << 6,
		F_GHOST_INVISIBLE = 1u << 7,
		F_STATUS_ACTIVE = 1u << 8,
		F_NO_SIM = 1u << 9,
		F_FEAR_FLEE = 1u << 10,
		F_FEAR_WANDER = 1u << 11,
		F_UNTARGETABLE = 1u << 12,
		F_PUPPET = 1u << 13,
		F_ANCHORED = 1u << 14,
	};

	enum TargetKind : int32_t {
		T_PLAYER = 0,
		T_REMOTE = 1,
		T_ALLY = 2,
		T_TREE = 3,
		T_ALLY_TAUNT = 4,
	};

	enum EventType : int32_t {
		E_MELEE = 0,
		E_BARRIER_HIT = 1,
		E_GHOST_REVEAL = 2,
		E_RANGED_FIRE = 3,
		E_HOMING_FIRE = 4,
		E_TAUNT_LOST = 5,
		E_LOCO = 6,
	};

	enum AnimState : int32_t {
		A_WALK = 0,
		A_IDLE = 1,
		A_OTHER = 2,
		A_HOLD = 3,
	};

private:
	std::vector<uint8_t> alive;
	std::vector<uint64_t> node_id, sprite_id, anim_sprite_id;
	std::vector<float> px, py;
	std::vector<float> prev_x, prev_y;
	std::vector<int32_t> cur_target;
	std::vector<float> ivx, ivy;
	std::vector<float> kvx, kvy;
	std::vector<float> sepx, sepy;
	std::vector<float> sep_tx, sep_ty;
	std::vector<float> radius, speed, speed_mult, rage_mult;
	std::vector<uint32_t> flags;
	std::vector<float> contact_interval, contact_timer;
	std::vector<int32_t> target;
	std::vector<int32_t> closest;
	std::vector<float> target_dist;
	std::vector<float> ai_true_contact, ai_min_sep, ai_accum;
	std::vector<uint8_t> has_decision, wandering, routing;
	std::vector<int32_t> facing_row;
	std::vector<uint8_t> face_left;
	std::vector<float> anim_t, anim_fps, walk_anim_mult;
	std::vector<double> anim_td, anim_fps_d;
	double step_dd = 0.0;
	bool tick_open = false;
	std::vector<int32_t> anim_cols, anim_state;
	std::vector<uint8_t> anim_walking;
	std::vector<uint8_t> anim_idle_tex;
	std::vector<uint8_t> anim_pending;
	std::vector<float> loco_px, loco_py, loco_speed, idle_timer;
	std::vector<uint8_t> loco_init;
	std::vector<int8_t> view_flip;
	std::vector<uint8_t> line_blocked;
	std::vector<int32_t> line_target;
	std::vector<float> view_x, view_y;
	std::vector<int32_t> view_frame;
	std::vector<uint64_t> taunt_id;
	std::vector<uint64_t> zone_focus_id;
	std::vector<float> taunt_t;
	std::vector<float> fear_x, fear_y, fear_wdx, fear_wdy, fear_retarget;
	std::vector<float> ranged_range, ranged_interval, homing_interval, ranged_timer;
	std::vector<uint64_t> los_target;
	std::vector<double> los_until;
	std::vector<uint8_t> los_value;
	std::vector<float> stuck_timer, stuck_x, stuck_y, stuck_side;
	std::vector<uint8_t> is_stuck;
	std::vector<float> wander_x, wander_y, wander_timer;
	std::vector<uint8_t> wander_moving;
	std::vector<uint8_t> dormant, goal_on;
	std::vector<uint8_t> face_lock;
	std::vector<float> goal_x, goal_y, goal_mult;
	std::vector<int64_t> last_kb_msec;
	std::vector<float> hit_radius;
	std::vector<float> aim_lift;
	float bucket_max_lift = 0.0f;
	std::vector<uint8_t> hit_inside;
	std::vector<uint8_t> fog_init;
	std::vector<float> fog_vis;
	std::vector<float> net_x, net_y, net_vx, net_vy, net_t;
	std::vector<uint8_t> net_received;
	bool fog_active = false;
	PackedVector2Array fog_sources;
	float fog_radius = 1.0f, fog_width_scale = 1.0f, fog_softness = 0.1f;

	std::vector<uint64_t> foot_vis_id;
	std::vector<float> foot_local;
	std::vector<uint8_t> foot_known;
	std::vector<uint64_t> dp_vis_id;
	std::vector<double> dp_foot_local, dp_half_w, dp_height;
	std::vector<uint8_t> dp_state;
	std::vector<uint64_t> dp_prev;
	std::vector<int32_t> dp_pool_of;
	std::vector<int32_t> dp_pending;
	std::vector<int32_t> draw_given, draw_tree;
	std::vector<double> draw_y;
	static constexpr double DRAW_SLACK = 6.0;
	static constexpr double DRAW_Y_NONE = -1e30;
	int32_t draw_calls = 0;
	struct DrawEnt {
		float y;
		int32_t idx;
		RID rid;
		uint64_t id;
		int32_t slot;
	};
	std::vector<DrawEnt> draw_ents;
	std::vector<int32_t> draw_idx;
	std::vector<uint64_t> draw_last;
	std::vector<int32_t> draw_last_idx;
	std::vector<uint8_t> mm_seen;

	std::vector<int32_t> free_slots;
	int32_t slot_count = 0;
	int32_t live_count = 0;

	std::vector<uint8_t> blocked;
	std::vector<uint8_t> fog_blocked;
	int gox = 0, goy = 0, gw = 0, gh = 0;
	float cell = 16.0f, lox = 0.0f, loy = 0.0f;

	std::vector<float> tx, ty, t_body, t_zone;
	std::vector<int32_t> t_kind;
	std::vector<uint8_t> t_targetable, t_ghost;
	std::vector<uint64_t> t_id;
	int32_t tree_index = -1;
	float body_block_scale = 1.0f;
	int64_t hit_enter_total = 0;
	float probe_x = 0.0f, probe_y = 0.0f, probe_r = -1.0f;
	bool merchant_active = false;
	float merchant_x = 0.0f, merchant_y = 0.0f, merchant_r = 0.0f;
	std::vector<float> bz_x, bz_y, bz_r;

	struct Flow {
		std::vector<int32_t> dist, stamp;
		int32_t gen = 0;
		int cx = -99999, cy = -99999;
		uint64_t owner = 0;
	};
	std::vector<Flow> flows;
	std::vector<int32_t> bfs_queue;

	std::vector<int32_t> bucket_head, bucket_next, used_buckets;
	int bw = 0, bh = 0;
	float box = 0.0f, boy = 0.0f;
	float sep_cell_cache = 24.0f;
	float bucket_max_r = 0.0f;
	bool buckets_dirty = true;
	std::vector<int32_t> fresh_slots;
	void ensure_query_ready();
	std::vector<float> ext_x, ext_y, ext_r;
	std::vector<int32_t> q_slots;
	std::vector<float> q_keys;

	PackedInt32Array ev_data;
	uint64_t frame = 0;
	double world_time = 0.0;
	uint64_t rng_state = 0x9E3779B97F4A7C15ull;
	double last_step_ms = 0.0;
	double last_view_ms = 0.0;

	void ensure_capacity(int32_t n);
	inline bool solid_cell(int cx, int cy) const;
	inline bool fog_solid_cell(int cx, int cy) const;
	inline bool solid_world(float x, float y) const;
	void rebuild_flow(int32_t t);
	bool cells_line_blocked(float ax, float ay, float bx, float by) const;
	bool world_line_blocked(float ax, float ay, float bx, float by) const;
	bool los_clear(float ax, float ay, float bx, float by) const;
	bool flow_waypoint(int32_t t, float x, float y, float &wx, float &wy) const;
	int32_t find_closest(int32_t i) const;
	std::unordered_map<uint64_t, std::vector<uint64_t>> stealth;
	std::vector<float> region_rects;
	std::vector<uint8_t> t_region;
	inline uint8_t region_of(float x, float y) const {
		for (size_t k = 0; k + 3 < region_rects.size(); k += 4) {
			if (x >= region_rects[k] && y >= region_rects[k + 1] && x < region_rects[k] + region_rects[k + 2] && y < region_rects[k + 1] + region_rects[k + 3]) {
				return (uint8_t)(k / 4 + 1);
			}
		}
		return 0;
	}
	inline bool concealed_from(int32_t i, int32_t t) const {
		if (!region_rects.empty() && t >= 0 && t < (int32_t)t_region.size() && region_of(px[i], py[i]) != t_region[t]) {
			return true;
		}
		if (stealth.empty()) {
			return false;
		}
		const auto it = stealth.find(t_id[t]);
		return it != stealth.end() && !std::binary_search(it->second.begin(), it->second.end(), node_id[i]);
	}
	inline bool concealed_ai(int32_t i, int32_t t) const {
		return concealed_from(i, t) && !(t >= 0 && t < (int32_t)t_id.size() && zone_focus_id[i] != 0 && zone_focus_id[i] == t_id[t]);
	}
	int32_t apply_overrides(int32_t i, int32_t t);
	bool has_los(int32_t i, int32_t t);
	void rebuild_buckets();
	void compute_separation(int32_t i);
	void update_stuck(int32_t i, float dt, bool moving_intent);
	void steer(int32_t i, float &dx, float &dy) const;
	void wander_velocity(int32_t i, float delta, float &vx, float &vy);
	void process_ranged(int32_t i, int32_t t, float dist, float delta);
	void face(int32_t i, float dx, float dy);
	void face_apply(int32_t i, float dx, float dy);
	void push_event(int32_t type, int32_t slot, int32_t t);
	inline float randf();
	inline float randf_range(float a, float b) { return a + (b - a) * randf(); }
	void write_views();
	void step_puppet(int32_t i, float delta);
	void push_out_of_zones(int32_t i, int32_t skip_ghost_target);
	void push_out_of_blocks(int32_t i);
	void step_loco_anim(int32_t i, float delta);
	void write_hold_frame(int32_t i);
	void sync_external_moves();
	void collect_candidates(float minx, float miny, float maxx, float maxy);
	bool fog_ray_blocked(float ax, float ay, float bx, float by) const;
	float fog_visibility_at(float x, float y) const;

protected:
	static void _bind_methods();

public:
	void set_grid(const PackedByteArray &p_blocked, const Vector2i &p_origin, const Vector2i &p_size, float p_cell,
			const Vector2 &p_layer_origin, const PackedByteArray &p_fog_blocked = PackedByteArray());
	void set_dormant(int32_t s, bool on);
	void set_face_lock(int32_t s, bool on);
	bool is_face_locked(int32_t s) const;
	void set_goal(int32_t s, float x, float y, float mult);
	bool is_dormant(int32_t s) const;
	void set_stealth(const PackedInt64Array &p_target_ids, const Array &p_reveals);
	void set_targets(const PackedVector2Array &p_pos, const PackedInt32Array &p_kind, const PackedByteArray &p_targetable,
			const PackedByteArray &p_ghost, const PackedFloat32Array &p_body, const PackedFloat32Array &p_zone,
			const PackedInt64Array &p_ids);
	void set_merchant_zone(bool p_active, const Vector2 &p_pos, float p_radius);
	void set_block_zones(const PackedVector2Array &p_pos, const PackedFloat32Array &p_radius);
	int32_t block_zone_count() const { return (int32_t)bz_r.size(); }
	void set_region_rects(const PackedFloat32Array &p_rects);
	int32_t get_region_of(const Vector2 &p_pos) const { return region_of(p_pos.x, p_pos.y); }
	void set_body_block_scale(float p_scale) { body_block_scale = p_scale; }
	void set_extra_bodies(const PackedVector2Array &p_pos, const PackedFloat32Array &p_radius);
	void set_hit_probe(const Vector2 &p_center, float p_radius) {
		probe_x = p_center.x;
		probe_y = p_center.y;
		probe_r = p_radius;
	}
	void set_seed(int64_t p_seed) { rng_state = (uint64_t)p_seed * 0x9E3779B97F4A7C15ull + 1; }

	int32_t add_enemy(Object *p_node, Object *p_sprite, const Vector2 &p_pos, const Dictionary &p_params);
	void remove_enemy(int32_t p_slot);

	void set_flags(int32_t p_slot, int64_t p_flags);
	int64_t get_flags(int32_t p_slot) const;
	void set_speed(int32_t p_slot, float p_speed);
	void set_radius(int32_t p_slot, float p_radius);
	void set_hit_radius(int32_t p_slot, float p_radius);
	void set_aim_lift(int32_t p_slot, float p_lift);
	void set_speed_mult(int32_t p_slot, float p_mult);
	void set_rage_mult(int32_t p_slot, float p_mult);
	void set_position(int32_t p_slot, const Vector2 &p_pos);
	void set_knockback(int32_t p_slot, const Vector2 &p_vel);
	Vector2 get_knockback(int32_t p_slot) const;
	void set_anim(int32_t p_slot, int32_t p_cols, float p_fps, bool p_walking, float p_walk_mult);
	void set_anim_state(int32_t p_slot, int32_t p_state, int32_t p_cols, double p_fps, float p_walk_mult, bool p_idle_tex);
	void set_contact(int32_t p_slot, float p_interval, float p_timer);
	void set_ranged(int32_t p_slot, float p_range, float p_interval, float p_homing_interval);
	void set_fear_source(int32_t p_slot, const Vector2 &p_pos);
	void set_taunt(int32_t p_slot, int64_t p_taunter_id, float p_duration);
	float get_taunt_time(int32_t p_slot) const;
	void set_contact_timer(int32_t p_slot, float p_t);
	float get_contact_timer(int32_t p_slot) const;
	void set_ranged_timer(int32_t p_slot, float p_t);
	float get_ranged_timer(int32_t p_slot) const;
	void force_think(int32_t p_slot);
	void set_face(int32_t p_slot, const Vector2 &p_dir);
	void set_net_target(int32_t p_slot, const Vector2 &p_pos, const Vector2 &p_vel);
	float get_net_time(int32_t p_slot) const;

	void apply_knockback_force(int32_t p_slot, const Vector2 &p_dir, float p_force);
	void apply_knockback_distance(int32_t p_slot, const Vector2 &p_dir, float p_distance);
	void apply_skill_push(int32_t p_slot, const Vector2 &p_dir, float p_distance);

	Vector2 get_position(int32_t p_slot) const;
	Vector2 get_prev_position(int32_t p_slot) const;
	int32_t get_target(int32_t p_slot) const;
	float get_target_dist(int32_t p_slot) const;
	int32_t get_facing_row(int32_t p_slot) const;
	bool get_face_left(int32_t p_slot) const;
	bool is_wandering(int32_t p_slot) const;
	int32_t get_count() const { return live_count; }
	int64_t get_hit_enter_total() const { return hit_enter_total; }
	bool is_solid_at(const Vector2 &p_pos) const { return solid_world(p_pos.x, p_pos.y); }
	bool is_line_blocked(const Vector2 &p_from, const Vector2 &p_to) const {
		return world_line_blocked(p_from.x, p_from.y, p_to.x, p_to.y);
	}
	bool is_los_clear(const Vector2 &p_from, const Vector2 &p_to) const { return los_clear(p_from.x, p_from.y, p_to.x, p_to.y); }
	PackedVector2Array get_positions() const;

	Array query_circle(const Vector2 &p_center, float p_radius);
	Array query_segment(const Vector2 &p_from, const Vector2 &p_to, float p_radius);
	Array query_points(const Vector2 &p_center, float p_radius);

	void fog_update(const PackedVector2Array &p_sources, float p_radius, float p_width_scale, float p_softness,
			float p_hide_below, int32_t p_interval, int64_t p_frame);
	void fog_reset();
	Object *query_nearest(const Vector2 &p_origin, float p_min_vis);

	Array foot_missing();
	void set_foot(int32_t p_slot, Object *p_visual, float p_local);
	void draw_order(Object *p_parent, const Array &p_extras, const PackedFloat32Array &p_extras_foot);
	Array get_last_draw_order() const;
	double sticky_foot(int32_t p_slot, double p_foot);
	Array depth_scan(const PackedFloat64Array &p_chars, const Array &p_ex_nodes, const PackedFloat64Array &p_ex_data,
			const PackedByteArray &p_ex_want, const PackedFloat64Array &p_params, bool p_second_pass);
	Array depth_pending() const;
	void depth_set(int32_t p_slot, Object *p_visual, double p_foot_local, double p_half_w, double p_height, bool p_measured);
	void depth_seed(const PackedInt64Array &p_ids);
	PackedVector2Array minimap_points(const Vector2 &p_center, float p_world_per_px, float p_max_r, float p_min_vis);

	void step(double p_delta);
	void end_tick();
	PackedInt32Array pop_events();
	double get_last_step_ms() const { return last_step_ms; }
	double get_last_view_ms() const { return last_view_ms; }
};

}

VARIANT_ENUM_CAST(EnemyWorld::Flag);
VARIANT_ENUM_CAST(EnemyWorld::TargetKind);
VARIANT_ENUM_CAST(EnemyWorld::EventType);
VARIANT_ENUM_CAST(EnemyWorld::AnimState);
