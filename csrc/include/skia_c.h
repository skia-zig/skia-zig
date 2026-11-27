#ifndef SKIA_ZIG_C_H
#define SKIA_ZIG_C_H

#include <stdbool.h>
#include <stddef.h>
#include <stdint.h>

#ifdef __cplusplus
extern "C" {
#endif

#define SKZ_ABI_MAJOR 1u
#define SKZ_ABI_MINOR 0u

typedef struct skz_abi_version {
    uint32_t major;
    uint32_t minor;
} skz_abi_version_t;

// Value descriptors (layout-verified via static_assert in sk_internal.h)
typedef struct skz_ipoint { int32_t x, y; } skz_ipoint_t;
typedef struct skz_point { float x, y; } skz_point_t;
typedef struct skz_point3 { float x, y, z; } skz_point3_t;
typedef struct skz_isize { int32_t width, height; } skz_isize_t;
typedef struct skz_size { float width, height; } skz_size_t;
typedef struct skz_irect { int32_t left, top, right, bottom; } skz_irect_t;
typedef struct skz_rect { float left, top, right, bottom; } skz_rect_t;
typedef struct skz_rrect { skz_rect_t rect; skz_point_t radii[4]; } skz_rrect_t;
typedef struct skz_matrix { float mat[9]; } skz_matrix_t;
typedef struct skz_m44 { float col[16]; } skz_m44_t;
typedef struct skz_rsxform { float scos, ssin, tx, ty; } skz_rsxform_t;
typedef struct skz_color4f { float r, g, b, a; } skz_color4f_t;

// Opaque handle types
typedef struct skz_color_space skz_color_space_t;
typedef struct skz_data skz_data_t;
typedef struct skz_memory_stream skz_memory_stream_t;
typedef struct skz_dynamic_wstream skz_dynamic_wstream_t;
typedef struct skz_paint skz_paint_t;
typedef struct skz_path skz_path_t;
typedef struct skz_path_builder skz_path_builder_t;
typedef struct skz_path_measure skz_path_measure_t;
typedef struct skz_path_iter skz_path_iter_t;
typedef struct skz_contour_measure_iter skz_contour_measure_iter_t;
typedef struct skz_contour_measure skz_contour_measure_t;
typedef struct skz_op_builder skz_op_builder_t;
typedef struct skz_surface skz_surface_t;
typedef struct skz_canvas skz_canvas_t;
typedef struct skz_owned_canvas skz_owned_canvas_t;
typedef struct skz_region skz_region_t;
typedef struct skz_image skz_image_t;
typedef struct skz_bitmap skz_bitmap_t;
typedef struct skz_codec skz_codec_t;
typedef struct skz_shader skz_shader_t;
typedef struct skz_color_filter skz_color_filter_t;
typedef struct skz_mask_filter skz_mask_filter_t;
typedef struct skz_image_filter skz_image_filter_t;
typedef struct skz_path_effect skz_path_effect_t;
typedef struct skz_blender skz_blender_t;
typedef struct skz_runtime_effect skz_runtime_effect_t;
typedef struct skz_picture skz_picture_t;
typedef struct skz_picture_recorder skz_picture_recorder_t;
typedef struct skz_vertices skz_vertices_t;
typedef struct skz_font_mgr skz_font_mgr_t;
typedef struct skz_font_style_set skz_font_style_set_t;
typedef struct skz_typeface skz_typeface_t;
typedef struct skz_font skz_font_t;
typedef struct skz_text_blob skz_text_blob_t;
typedef struct skz_text_blob_builder skz_text_blob_builder_t;
typedef struct skz_typeface_font_provider skz_typeface_font_provider_t;
typedef struct skz_font_collection skz_font_collection_t;
typedef struct skz_paragraph_style skz_paragraph_style_t;
typedef struct skz_text_style skz_text_style_t;
typedef struct skz_paragraph_builder skz_paragraph_builder_t;
typedef struct skz_paragraph skz_paragraph_t;
typedef struct skz_document skz_document_t;
typedef struct skz_pdf_structure_element skz_pdf_structure_element_t;
typedef struct skz_resource_provider skz_resource_provider_t;
typedef struct skz_svg_dom skz_svg_dom_t;
typedef struct skz_svg_canvas skz_svg_canvas_t;
typedef struct skz_skottie_animation skz_skottie_animation_t;
typedef struct skz_skottie_slot_manager skz_skottie_slot_manager_t;
typedef struct skz_direct_context skz_direct_context_t;
typedef struct skz_backend_texture skz_backend_texture_t;
typedef struct skz_graphite_context skz_graphite_context_t;
typedef struct skz_graphite_recorder skz_graphite_recorder_t;
typedef struct skz_graphite_recording skz_graphite_recording_t;
typedef struct skz_graphite_texture_info skz_graphite_texture_info_t;
typedef struct skz_graphite_backend_texture skz_graphite_backend_texture_t;
typedef struct skz_graphite_backend_semaphore skz_graphite_backend_semaphore_t;
typedef struct skz_graphite_precompile_context skz_graphite_precompile_context_t;
typedef struct skz_graphite_paint_options skz_graphite_paint_options_t;
typedef struct skz_graphite_precompile_shader skz_graphite_precompile_shader_t;
typedef struct skz_graphite_precompile_color_filter skz_graphite_precompile_color_filter_t;
typedef struct skz_graphite_precompile_image_filter skz_graphite_precompile_image_filter_t;
typedef struct skz_graphite_precompile_blender skz_graphite_precompile_blender_t;
typedef struct skz_mesh_spec skz_mesh_spec_t;
typedef struct skz_mesh_vertex_buffer skz_mesh_vertex_buffer_t;
typedef struct skz_mesh_index_buffer skz_mesh_index_buffer_t;
typedef struct skz_mesh skz_mesh_t;

typedef struct skz_image_info {
    int32_t width;
    int32_t height;
    int color_type;
    int alpha_type;
    skz_color_space_t* color_space;
} skz_image_info_t;

typedef struct skz_sampling_options {
    int32_t max_aniso;
    bool use_cubic;
    float cubic_b;
    float cubic_c;
    int filter;
    int mipmap;
} skz_sampling_options_t;

typedef struct skz_surface_props {
    uint32_t flags;
    int pixel_geometry;
} skz_surface_props_t;

typedef struct skz_font_style {
    int32_t weight;
    int32_t width;
    int slant;
} skz_font_style_t;

typedef struct skz_font_metrics {
    uint32_t flags;
    float top;
    float ascent;
    float descent;
    float bottom;
    float leading;
    float avg_char_width;
    float max_char_width;
    float x_min;
    float x_max;
    float x_height;
    float cap_height;
    float underline_thickness;
    float underline_position;
    float strikeout_thickness;
    float strikeout_position;
} skz_font_metrics_t;

typedef struct skz_pdf_date_time {
    int16_t time_zone_minutes;
    uint16_t year;
    uint8_t month;
    uint8_t day_of_week;
    uint8_t day;
    uint8_t hour;
    uint8_t minute;
    uint8_t second;
} skz_pdf_date_time_t;

typedef struct skz_pdf_metadata {
    const char* title;
    const char* author;
    const char* subject;
    const char* keywords;
    const char* creator;
    const char* producer;
    const char* lang;
    skz_pdf_date_time_t creation;
    skz_pdf_date_time_t modified;
    float raster_dpi;
    bool pdfa;
    int32_t encoding_quality;
    int compression_level;
    skz_pdf_structure_element_t* structure_tree_root;
    int outline;
} skz_pdf_metadata_t;

typedef struct skz_position_with_affinity {
    int32_t position;
    int affinity;
} skz_position_with_affinity_t;

typedef struct skz_text_range {
    size_t start;
    size_t end;
} skz_text_range_t;

typedef struct skz_high_contrast_config {
    bool grayscale;
    int invert_style;
    float contrast;
} skz_high_contrast_config_t;

typedef struct skz_transfer_fn {
    float g, a, b, c, d, e, f;
} skz_transfer_fn_t;

typedef struct skz_path_iter_rec {
    skz_point_t pts[4];
    float conic_weight;
    int verb;
    uint8_t point_count;
} skz_path_iter_rec_t;

typedef struct skz_gradient_interpolation {
    bool in_premul;
    uint8_t color_space;
    uint8_t hue_method;
} skz_gradient_interpolation_t;

typedef struct skz_runtime_uniform_info {
    const char* name;
    size_t name_len;
    size_t offset;
    int type;
    int32_t count;
    uint32_t flags;
} skz_runtime_uniform_info_t;

typedef struct skz_runtime_child_info {
    const char* name;
    size_t name_len;
    int type;
    int32_t index;
} skz_runtime_child_info_t;

typedef struct skz_codec_frame_info {
    int32_t required_frame;
    int32_t duration_ms;
    bool fully_received;
    int alpha_type;
    bool has_alpha_within_bounds;
    int disposal_method;
    int blend;
    skz_irect_t frame_rect;
} skz_codec_frame_info_t;

typedef struct skz_encoder_frame {
    skz_image_info_t info;
    const void* pixels;
    size_t row_bytes;
    int32_t duration_ms;
} skz_encoder_frame_t;

typedef struct skz_variation_coordinate {
    uint32_t axis;
    float value;
} skz_variation_coordinate_t;

typedef struct skz_text_blob_run_buffer {
    uint16_t* glyphs;
    float* pos;
    char* utf8text;
    uint32_t* clusters;
} skz_text_blob_run_buffer_t;

typedef struct skz_text_box {
    skz_rect_t rect;
    int direction;
} skz_text_box_t;

typedef struct skz_text_shadow {
    uint32_t color;
    skz_point_t offset;
    double blur_sigma;
} skz_text_shadow_t;

typedef struct skz_placeholder_style {
    float width;
    float height;
    int alignment;
    int baseline;
    float baseline_offset;
} skz_placeholder_style_t;

typedef struct skz_strut_style {
    const char* const* families;
    size_t family_count;
    skz_font_style_t font_style;
    float font_size;
    float height;
    float leading;
    bool enabled;
    bool force_height;
    bool height_override;
    bool half_leading;
} skz_strut_style_t;

typedef struct skz_line_metrics {
    size_t start_index;
    size_t end_index;
    size_t end_excluding_whitespace;
    size_t end_including_newline;
    bool hard_break;
    double ascent;
    double descent;
    double unscaled_ascent;
    double height;
    double width;
    double left;
    double baseline;
    size_t line_number;
} skz_line_metrics_t;

typedef struct skz_lattice {
    const int32_t* x_divs;
    const int32_t* y_divs;
    const uint8_t* rect_types;
    int32_t x_count;
    int32_t y_count;
    const skz_irect_t* bounds;
    const uint32_t* colors;
} skz_lattice_t;

typedef struct skz_runtime_child {
    int kind; // 0 = none, 1 = shader, 2 = color_filter, 3 = blender
    void* ptr;
} skz_runtime_child_t;

typedef struct skz_variation_axis {
    uint32_t tag;
    float min;
    float def;
    float max;
    bool hidden;
} skz_variation_axis_t;

typedef struct skz_shaper_feature {
    uint32_t tag;
    uint32_t value;
    size_t start;
    size_t end;
} skz_shaper_feature_t;

typedef struct skz_glyph_cluster_info {
    skz_rect_t bounds;
    skz_text_range_t text_range;
    int direction;
} skz_glyph_cluster_info_t;

typedef struct skz_paragraph_visitor_info {
    skz_point_t origin;
    float advance_x;
    int32_t count;
    const uint16_t* glyphs;
    const skz_point_t* positions;
    const uint32_t* utf8_starts;
    uint32_t flags;
} skz_paragraph_visitor_info_t;

typedef void (*skz_paragraph_visitor_fn)(void* ctx, int32_t line_number, const skz_paragraph_visitor_info_t* info);
typedef void (*skz_skottie_marker_fn)(void* ctx, const char* name, float t0, float t1);
typedef void* (*skz_gl_get_proc_fn)(void* ctx, const char* name);
typedef void* (*skz_vk_get_proc_fn)(void* ctx, const char* name, void* instance, void* device);
typedef void (*skz_async_read_pixels_fn)(void* ctx, int32_t plane_count, const void* const* plane_data, const size_t* plane_row_bytes);
typedef void (*skz_graphite_finished_fn)(void* ctx, bool success);
typedef void (*skz_graphite_pipeline_caching_fn)(void* ctx, int op, const char* label, size_t label_len, uint32_t unique_key_hash, bool from_precompile, skz_data_t* pipeline_data);
typedef skz_data_t* (*skz_graphite_pipeline_load_fn)(void* ctx);
typedef void (*skz_graphite_pipeline_store_fn)(void* ctx, const void* data, size_t len);
typedef skz_graphite_backend_texture_t* (*skz_graphite_promise_fulfill_fn)(void* ctx, void** out_texture_release_ctx);
typedef void (*skz_graphite_promise_release_fn)(void* ctx);
typedef skz_data_t* (*skz_gpu_cache_load_fn)(void* ctx, const void* key, size_t key_len);
typedef void (*skz_gpu_cache_store_fn)(void* ctx, const void* key, size_t key_len, const void* data, size_t data_len);

typedef struct skz_gpu_context_options {
    int32_t executor_threads;
    size_t glyph_cache_texture_maximum_bytes;
    size_t minimum_staging_buffer_size;
    int32_t max_texture_size_override;
    bool avoid_stencil_buffers;
    bool allow_path_mask_caching;
    int shader_cache_strategy; // 0 = SkSL, 1 = BackendSource, 2 = BackendBinary
    void* cache_ctx;
    skz_gpu_cache_load_fn cache_load;
    skz_gpu_cache_store_fn cache_store;
} skz_gpu_context_options_t;

typedef struct skz_mesh_attribute {
    uint32_t type; // 0=float, 1=float2, 2=float3, 3=float4, 4=ubyte4_unorm
    size_t offset;
    const char* name;
} skz_mesh_attribute_t;

typedef struct skz_mesh_varying {
    uint32_t type; // 0=float, 1=float2, 2=float3, 3=float4, 4=half, 5=half2, 6=half3, 7=half4
    const char* name;
} skz_mesh_varying_t;

typedef struct skz_gainmap_info {
    skz_color4f_t gainmap_ratio_min;
    skz_color4f_t gainmap_ratio_max;
    skz_color4f_t gainmap_gamma;
    skz_color4f_t epsilon_sdr;
    skz_color4f_t epsilon_hdr;
    float display_ratio_sdr;
    float display_ratio_hdr;
    int base_image_type; // 0 = SDR, 1 = HDR
    int type;            // 0 = Default, 1 = Apple
    skz_color_space_t* gainmap_math_color_space;
} skz_gainmap_info_t;

typedef struct skz_graphite_context_options {
    uint8_t internal_multisample_count; // 0 = default (4), or 1/2/4/8/16
    size_t gpu_budget_bytes;            // 0 = default (256 MiB)
    bool require_ordered_recordings;
    bool disable_driver_correctness_workarounds;
    bool set_backend_labels;
    bool avoid_depth_mode;
    int32_t executor_threads;           // 0 = main thread, >0 = FIFO thread pool for parallel pipeline compilation
    void* pipeline_callback_ctx;
    skz_graphite_pipeline_caching_fn pipeline_callback;
    void* persistent_storage_ctx;
    skz_graphite_pipeline_load_fn persistent_storage_load;
    skz_graphite_pipeline_store_fn persistent_storage_store;
} skz_graphite_context_options_t;

typedef struct skz_graphite_recorder_options {
    size_t gpu_budget_bytes;          // 0 = default (256 MiB)
    int8_t require_ordered_recordings; // -1 = inherit context default, 0 = false, 1 = true
} skz_graphite_recorder_options_t;

typedef struct skz_graphite_insert_recording_info {
    skz_graphite_recording_t* recording;
    skz_surface_t* target_surface;
    skz_ipoint_t target_translation;
    skz_irect_t target_clip;
    const skz_graphite_backend_semaphore_t* const* wait_semaphores;
    size_t wait_semaphore_count;
    const skz_graphite_backend_semaphore_t* const* signal_semaphores;
    size_t signal_semaphore_count;
    void* finished_ctx;
    skz_graphite_finished_fn finished_proc;
} skz_graphite_insert_recording_info_t;

typedef struct skz_graphite_render_pass_props {
    int depth_stencil_flags;
    int color_type;
    skz_color_space_t* color_space;
    bool requires_msaa;
} skz_graphite_render_pass_props_t;

typedef struct skz_yuva_info {
    int32_t width;
    int32_t height;
    int plane_config;
    int subsampling;
    int yuv_color_space;
    int origin;
} skz_yuva_info_t;

typedef struct skz_yuva_plane {
    skz_image_info_t info;
    const void* pixels;
    size_t row_bytes;
} skz_yuva_plane_t;

// Version & Features
skz_abi_version_t skz_get_abi_version(void);
uint32_t skz_get_feature_flags(void);

// Graphics global cache control
void skz_graphics_init(void);
size_t skz_graphics_get_font_cache_limit(void);
size_t skz_graphics_set_font_cache_limit(size_t bytes);
size_t skz_graphics_get_font_cache_used(void);
void skz_graphics_purge_font_cache(void);
size_t skz_graphics_get_resource_cache_total_byte_limit(void);
size_t skz_graphics_set_resource_cache_total_byte_limit(size_t new_limit);
size_t skz_graphics_get_resource_cache_total_bytes_used(void);
void skz_graphics_purge_resource_cache(void);
void skz_graphics_purge_all_caches(void);

// ColorSpace
skz_color_space_t* skz_color_space_make_srgb(void);
skz_color_space_t* skz_color_space_make_srgb_linear(void);
skz_color_space_t* skz_color_space_make_display_p3(void);
skz_color_space_t* skz_color_space_make_rec2020(void);
skz_color_space_t* skz_color_space_make_rgb(const skz_transfer_fn_t* transfer_fn, const float gamut_3x3[9]);
skz_color_space_t* skz_color_space_make_icc(const void* data, size_t len);
skz_color_space_t* skz_color_space_make_linear_gamma(const skz_color_space_t* cs);
skz_color_space_t* skz_color_space_make_srgb_gamma(const skz_color_space_t* cs);
bool skz_color_space_is_srgb(const skz_color_space_t* cs);
bool skz_color_space_gamma_close_to_srgb(const skz_color_space_t* cs);
bool skz_color_space_gamma_is_linear(const skz_color_space_t* cs);
bool skz_color_space_equals(const skz_color_space_t* a, const skz_color_space_t* b);
void skz_color_space_ref(skz_color_space_t* cs);
void skz_color_space_unref(skz_color_space_t* cs);

// Data & Streams
skz_data_t* skz_data_new_empty(void);
skz_data_t* skz_data_new_with_copy(const void* data, size_t len);
skz_data_t* skz_data_new_from_file(const char* path);
size_t skz_data_size(const skz_data_t* data);
const uint8_t* skz_data_bytes(const skz_data_t* data);
void skz_data_ref(skz_data_t* data);
void skz_data_unref(skz_data_t* data);

skz_memory_stream_t* skz_memory_stream_new_with_copy(const void* data, size_t len);
skz_memory_stream_t* skz_memory_stream_new_from_data(skz_data_t* data);
void skz_memory_stream_destroy(skz_memory_stream_t* stream);
size_t skz_memory_stream_get_length(const skz_memory_stream_t* stream);
size_t skz_memory_stream_get_position(const skz_memory_stream_t* stream);
size_t skz_memory_stream_read(skz_memory_stream_t* stream, void* buf, size_t size);
bool skz_memory_stream_rewind(skz_memory_stream_t* stream);

skz_dynamic_wstream_t* skz_dynamic_wstream_new(void);
void skz_dynamic_wstream_destroy(skz_dynamic_wstream_t* stream);
bool skz_dynamic_wstream_write(skz_dynamic_wstream_t* stream, const void* data, size_t len);
size_t skz_dynamic_wstream_bytes_written(const skz_dynamic_wstream_t* stream);
skz_data_t* skz_dynamic_wstream_detach_as_data(skz_dynamic_wstream_t* stream);
void skz_dynamic_wstream_copy_to(const skz_dynamic_wstream_t* stream, void* dst);
void skz_dynamic_wstream_reset(skz_dynamic_wstream_t* stream);

// Paint
skz_paint_t* skz_paint_new(void);
skz_paint_t* skz_paint_clone(const skz_paint_t* paint);
void skz_paint_destroy(skz_paint_t* paint);
void skz_paint_reset(skz_paint_t* paint);
bool skz_paint_is_anti_alias(const skz_paint_t* paint);
void skz_paint_set_anti_alias(skz_paint_t* paint, bool aa);
bool skz_paint_is_dither(const skz_paint_t* paint);
void skz_paint_set_dither(skz_paint_t* paint, bool dither);
int skz_paint_get_style(const skz_paint_t* paint);
void skz_paint_set_style(skz_paint_t* paint, int style);
uint32_t skz_paint_get_color(const skz_paint_t* paint);
void skz_paint_set_color(skz_paint_t* paint, uint32_t color);
skz_color4f_t skz_paint_get_color4f(const skz_paint_t* paint);
void skz_paint_set_color4f(skz_paint_t* paint, skz_color4f_t color, skz_color_space_t* cs);
float skz_paint_get_alphaf(const skz_paint_t* paint);
void skz_paint_set_alphaf(skz_paint_t* paint, float alpha);
float skz_paint_get_stroke_width(const skz_paint_t* paint);
void skz_paint_set_stroke_width(skz_paint_t* paint, float width);
float skz_paint_get_stroke_miter(const skz_paint_t* paint);
void skz_paint_set_stroke_miter(skz_paint_t* paint, float miter);
int skz_paint_get_stroke_cap(const skz_paint_t* paint);
void skz_paint_set_stroke_cap(skz_paint_t* paint, int cap);
int skz_paint_get_stroke_join(const skz_paint_t* paint);
void skz_paint_set_stroke_join(skz_paint_t* paint, int join);
int skz_paint_get_blend_mode(const skz_paint_t* paint);
void skz_paint_set_blend_mode(skz_paint_t* paint, int mode);
void skz_paint_set_shader(skz_paint_t* paint, skz_shader_t* shader);
void skz_paint_set_color_filter(skz_paint_t* paint, skz_color_filter_t* filter);
void skz_paint_set_mask_filter(skz_paint_t* paint, skz_mask_filter_t* filter);
void skz_paint_set_image_filter(skz_paint_t* paint, skz_image_filter_t* filter);
void skz_paint_set_path_effect(skz_paint_t* paint, skz_path_effect_t* effect);
void skz_paint_set_blender(skz_paint_t* paint, skz_blender_t* blender);
skz_path_t* skz_paint_get_fill_path(const skz_paint_t* paint, const skz_path_t* src);

// Path, PathBuilder, PathOps, PathMeasure
skz_path_builder_t* skz_path_builder_new(void);
void skz_path_builder_destroy(skz_path_builder_t* b);
void skz_path_builder_reset(skz_path_builder_t* b);
void skz_path_builder_set_fill_type(skz_path_builder_t* b, int fill_type);
void skz_path_builder_move_to(skz_path_builder_t* b, float x, float y);
void skz_path_builder_rmove_to(skz_path_builder_t* b, float dx, float dy);
void skz_path_builder_line_to(skz_path_builder_t* b, float x, float y);
void skz_path_builder_rline_to(skz_path_builder_t* b, float dx, float dy);
void skz_path_builder_quad_to(skz_path_builder_t* b, float x1, float y1, float x2, float y2);
void skz_path_builder_rquad_to(skz_path_builder_t* b, float dx1, float dy1, float dx2, float dy2);
void skz_path_builder_conic_to(skz_path_builder_t* b, float x1, float y1, float x2, float y2, float w);
void skz_path_builder_cubic_to(skz_path_builder_t* b, float x1, float y1, float x2, float y2, float x3, float y3);
void skz_path_builder_rcubic_to(skz_path_builder_t* b, float dx1, float dy1, float dx2, float dy2, float dx3, float dy3);
void skz_path_builder_arc_to_oval(skz_path_builder_t* b, skz_rect_t oval, float start_deg, float sweep_deg, bool force_move_to);
void skz_path_builder_arc_to_rotated(skz_path_builder_t* b, float rx, float ry, float x_axis_rotate, int large_arc, int sweep, float x, float y);
void skz_path_builder_close(skz_path_builder_t* b);
void skz_path_builder_add_rect(skz_path_builder_t* b, skz_rect_t rect, int dir);
void skz_path_builder_add_oval(skz_path_builder_t* b, skz_rect_t oval, int dir);
void skz_path_builder_add_circle(skz_path_builder_t* b, float x, float y, float radius, int dir);
void skz_path_builder_add_rrect(skz_path_builder_t* b, const skz_rrect_t* rrect, int dir);
void skz_path_builder_add_arc(skz_path_builder_t* b, skz_rect_t oval, float start_deg, float sweep_deg);
void skz_path_builder_add_polygon(skz_path_builder_t* b, const skz_point_t* pts, size_t count, bool is_closed);
void skz_path_builder_add_path(skz_path_builder_t* b, const skz_path_t* path);
void skz_path_builder_offset(skz_path_builder_t* b, float dx, float dy);
void skz_path_builder_transform(skz_path_builder_t* b, const skz_matrix_t* matrix);
skz_path_t* skz_path_builder_snapshot(const skz_path_builder_t* b);
skz_path_t* skz_path_builder_detach(skz_path_builder_t* b);

skz_path_t* skz_path_new_empty(void);
skz_path_t* skz_path_clone(const skz_path_t* path);
void skz_path_destroy(skz_path_t* path);
skz_path_t* skz_path_from_svg_string(const char* str);
skz_data_t* skz_path_to_svg_string(const skz_path_t* path);
bool skz_path_is_empty(const skz_path_t* path);
int32_t skz_path_count_points(const skz_path_t* path);
int32_t skz_path_count_verbs(const skz_path_t* path);
int skz_path_get_fill_type(const skz_path_t* path);
skz_rect_t skz_path_get_bounds(const skz_path_t* path);
skz_rect_t skz_path_compute_tight_bounds(const skz_path_t* path);
bool skz_path_contains(const skz_path_t* path, float x, float y);
skz_path_t* skz_path_make_transform(const skz_path_t* path, const skz_matrix_t* matrix);
skz_path_t* skz_path_make_offset(const skz_path_t* path, float dx, float dy);
bool skz_path_is_convex(const skz_path_t* path);
bool skz_path_is_finite(const skz_path_t* path);
bool skz_path_is_rect(const skz_path_t* path, skz_rect_t* out_rect);
bool skz_path_is_oval(const skz_path_t* path, skz_rect_t* out_bounds);
bool skz_path_is_rrect(const skz_path_t* path, skz_rrect_t* out_rrect);
bool skz_path_is_interpolatable(const skz_path_t* path, const skz_path_t* compare);
skz_path_t* skz_path_interpolate(const skz_path_t* path, const skz_path_t* ending, float weight);
skz_data_t* skz_path_serialize(const skz_path_t* path);
skz_path_t* skz_path_deserialize(const void* data, size_t len);
skz_path_iter_t* skz_path_iter_new(const skz_path_t* path);
void skz_path_iter_destroy(skz_path_iter_t* it);
bool skz_path_iter_next(skz_path_iter_t* it, skz_path_iter_rec_t* out_rec);
skz_contour_measure_iter_t* skz_contour_measure_iter_new(const skz_path_t* path, bool force_closed, float res_scale);
void skz_contour_measure_iter_destroy(skz_contour_measure_iter_t* it);
skz_contour_measure_t* skz_contour_measure_iter_next(skz_contour_measure_iter_t* it);
void skz_contour_measure_ref(skz_contour_measure_t* cm);
void skz_contour_measure_unref(skz_contour_measure_t* cm);
float skz_contour_measure_length(const skz_contour_measure_t* cm);
bool skz_contour_measure_is_closed(const skz_contour_measure_t* cm);
bool skz_contour_measure_get_pos_tan(const skz_contour_measure_t* cm, float distance, skz_point_t* pos, skz_point_t* tan);
bool skz_contour_measure_get_matrix(const skz_contour_measure_t* cm, float distance, skz_matrix_t* matrix, uint32_t flags);
skz_path_t* skz_contour_measure_get_segment(const skz_contour_measure_t* cm, float start_d, float stop_d, bool start_with_move_to);
skz_path_t* skz_path_op(const skz_path_t* one, const skz_path_t* two, int op);
skz_path_t* skz_path_simplify(const skz_path_t* path);
skz_path_t* skz_path_as_winding(const skz_path_t* path);
skz_path_t* skz_path_fill_with_paint(const skz_path_t* src, const skz_paint_t* paint, const skz_rect_t* cull_rect, const skz_matrix_t* ctm, bool* out_is_fill);

skz_op_builder_t* skz_op_builder_new(void);
void skz_op_builder_destroy(skz_op_builder_t* b);
void skz_op_builder_add(skz_op_builder_t* b, const skz_path_t* path, int op);
skz_path_t* skz_op_builder_resolve(skz_op_builder_t* b);

skz_path_measure_t* skz_path_measure_new(const skz_path_t* path, bool force_closed, float res_scale);
void skz_path_measure_destroy(skz_path_measure_t* m);
float skz_path_measure_get_length(skz_path_measure_t* m);
bool skz_path_measure_get_pos_tan(skz_path_measure_t* m, float distance, skz_point_t* pos, skz_point_t* tan);
skz_path_t* skz_path_measure_get_segment(skz_path_measure_t* m, float start_d, float stop_d, bool start_with_move_to);
bool skz_path_measure_is_closed(skz_path_measure_t* m);
bool skz_path_measure_next_contour(skz_path_measure_t* m);

// Region
skz_region_t* skz_region_new(void);
void skz_region_destroy(skz_region_t* r);
bool skz_region_is_empty(const skz_region_t* r);
bool skz_region_is_rect(const skz_region_t* r);
bool skz_region_is_complex(const skz_region_t* r);
skz_irect_t skz_region_get_bounds(const skz_region_t* r);
bool skz_region_set_empty(skz_region_t* r);
bool skz_region_set_rect(skz_region_t* r, skz_irect_t rect);
bool skz_region_set_path(skz_region_t* r, const skz_path_t* path, const skz_region_t* clip);
bool skz_region_contains_point(const skz_region_t* r, int32_t x, int32_t y);
bool skz_region_op_rect(skz_region_t* r, skz_irect_t rect, int op);
bool skz_region_op_region(skz_region_t* r, const skz_region_t* other, int op);
skz_path_t* skz_region_get_boundary_path(const skz_region_t* r);

// Surface & Canvas
skz_surface_t* skz_surface_make_raster(const skz_image_info_t* info, size_t row_bytes, const skz_surface_props_t* props);
skz_surface_t* skz_surface_make_raster_direct(const skz_image_info_t* info, void* pixels, size_t row_bytes, const skz_surface_props_t* props);
skz_surface_t* skz_surface_make_raster_n32_premul(int32_t width, int32_t height);
void skz_surface_ref(skz_surface_t* surface);
void skz_surface_unref(skz_surface_t* surface);
int32_t skz_surface_width(const skz_surface_t* surface);
int32_t skz_surface_height(const skz_surface_t* surface);
skz_canvas_t* skz_surface_get_canvas(skz_surface_t* surface);
skz_image_t* skz_surface_make_image_snapshot(skz_surface_t* surface);
skz_image_t* skz_surface_make_image_snapshot_bounds(skz_surface_t* surface, skz_irect_t bounds);
bool skz_surface_read_pixels(skz_surface_t* surface, const skz_image_info_t* dst_info, void* dst_pixels, size_t dst_row_bytes, int32_t src_x, int32_t src_y);
void skz_surface_write_pixels(skz_surface_t* surface, const skz_image_info_t* src_info, const void* src_pixels, size_t src_row_bytes, int32_t dst_x, int32_t dst_y);
void skz_surface_async_rescale_and_read_pixels(skz_surface_t* surface, const skz_image_info_t* dst_info, skz_irect_t src_rect, int rescale_gamma, int rescale_mode, void* ctx, skz_async_read_pixels_fn cb);
void skz_surface_async_rescale_and_read_pixels_yuv420(skz_surface_t* surface, int yuv_color_space, skz_color_space_t* dst_cs, skz_irect_t src_rect, skz_isize_t dst_size, int rescale_gamma, int rescale_mode, void* ctx, skz_async_read_pixels_fn cb);

int32_t skz_canvas_save(skz_canvas_t* canvas);
int32_t skz_canvas_save_layer(skz_canvas_t* canvas, const skz_rect_t* bounds, const skz_paint_t* paint);
int32_t skz_canvas_save_layer_alpha(skz_canvas_t* canvas, const skz_rect_t* bounds, uint8_t alpha);
int32_t skz_canvas_save_layer_backdrop(skz_canvas_t* canvas, const skz_rect_t* bounds, const skz_paint_t* paint, const skz_image_filter_t* backdrop);
int32_t skz_canvas_save_layer_rec(skz_canvas_t* canvas, const skz_rect_t* bounds, const skz_paint_t* paint, const skz_image_filter_t* backdrop, uint32_t flags);
void skz_canvas_restore(skz_canvas_t* canvas);
void skz_canvas_restore_to_count(skz_canvas_t* canvas, int32_t count);
int32_t skz_canvas_get_save_count(const skz_canvas_t* canvas);
void skz_canvas_translate(skz_canvas_t* canvas, float dx, float dy);
void skz_canvas_scale(skz_canvas_t* canvas, float sx, float sy);
void skz_canvas_rotate(skz_canvas_t* canvas, float degrees);
void skz_canvas_rotate_at(skz_canvas_t* canvas, float degrees, float px, float py);
void skz_canvas_skew(skz_canvas_t* canvas, float sx, float sy);
void skz_canvas_concat(skz_canvas_t* canvas, const skz_matrix_t* matrix);
void skz_canvas_concat_m44(skz_canvas_t* canvas, const skz_m44_t* m44);
void skz_canvas_set_matrix(skz_canvas_t* canvas, const skz_matrix_t* matrix);
void skz_canvas_reset_matrix(skz_canvas_t* canvas);
skz_matrix_t skz_canvas_get_total_matrix(const skz_canvas_t* canvas);
void skz_canvas_clip_rect(skz_canvas_t* canvas, skz_rect_t rect, int op, bool aa);
void skz_canvas_clip_rrect(skz_canvas_t* canvas, const skz_rrect_t* rrect, int op, bool aa);
void skz_canvas_clip_path(skz_canvas_t* canvas, const skz_path_t* path, int op, bool aa);
void skz_canvas_clip_region(skz_canvas_t* canvas, const skz_region_t* region, int op);
skz_rect_t skz_canvas_get_local_clip_bounds(const skz_canvas_t* canvas);
skz_irect_t skz_canvas_get_device_clip_bounds(const skz_canvas_t* canvas);
bool skz_canvas_is_clip_empty(const skz_canvas_t* canvas);
bool skz_canvas_is_clip_rect(const skz_canvas_t* canvas);
bool skz_canvas_quick_reject_rect(const skz_canvas_t* canvas, skz_rect_t rect);
bool skz_canvas_quick_reject_path(const skz_canvas_t* canvas, const skz_path_t* path);
void skz_canvas_clear(skz_canvas_t* canvas, uint32_t color);
void skz_canvas_clear_color4f(skz_canvas_t* canvas, skz_color4f_t color);
void skz_canvas_draw_color(skz_canvas_t* canvas, uint32_t color, int mode);
void skz_canvas_draw_paint(skz_canvas_t* canvas, const skz_paint_t* paint);
void skz_canvas_draw_point(skz_canvas_t* canvas, float x, float y, const skz_paint_t* paint);
void skz_canvas_draw_points(skz_canvas_t* canvas, int mode, size_t count, const skz_point_t* pts, const skz_paint_t* paint);
void skz_canvas_draw_line(skz_canvas_t* canvas, float x0, float y0, float x1, float y1, const skz_paint_t* paint);
void skz_canvas_draw_rect(skz_canvas_t* canvas, skz_rect_t rect, const skz_paint_t* paint);
void skz_canvas_draw_irect(skz_canvas_t* canvas, skz_irect_t rect, const skz_paint_t* paint);
void skz_canvas_draw_region(skz_canvas_t* canvas, const skz_region_t* region, const skz_paint_t* paint);
void skz_canvas_draw_oval(skz_canvas_t* canvas, skz_rect_t oval, const skz_paint_t* paint);
void skz_canvas_draw_rrect(skz_canvas_t* canvas, const skz_rrect_t* rrect, const skz_paint_t* paint);
void skz_canvas_draw_drrect(skz_canvas_t* canvas, const skz_rrect_t* outer, const skz_rrect_t* inner, const skz_paint_t* paint);
void skz_canvas_draw_circle(skz_canvas_t* canvas, float cx, float cy, float radius, const skz_paint_t* paint);
void skz_canvas_draw_arc(skz_canvas_t* canvas, skz_rect_t oval, float start_deg, float sweep_deg, bool use_center, const skz_paint_t* paint);
void skz_canvas_draw_round_rect(skz_canvas_t* canvas, skz_rect_t rect, float rx, float ry, const skz_paint_t* paint);
void skz_canvas_draw_path(skz_canvas_t* canvas, const skz_path_t* path, const skz_paint_t* paint);
void skz_canvas_draw_image(skz_canvas_t* canvas, const skz_image_t* img, float left, float top, const skz_sampling_options_t* sampling, const skz_paint_t* paint);
void skz_canvas_draw_image_rect(skz_canvas_t* canvas, const skz_image_t* img, const skz_rect_t* src, skz_rect_t dst, const skz_sampling_options_t* sampling, const skz_paint_t* paint, int constraint);
void skz_canvas_draw_simple_text(skz_canvas_t* canvas, const void* text, size_t byte_len, int encoding, float x, float y, const skz_font_t* font, const skz_paint_t* paint);
void skz_canvas_draw_glyphs(skz_canvas_t* canvas, size_t count, const uint16_t* glyphs, const skz_point_t* positions, skz_point_t origin, const skz_font_t* font, const skz_paint_t* paint);
void skz_canvas_draw_text_blob(skz_canvas_t* canvas, const skz_text_blob_t* blob, float x, float y, const skz_paint_t* paint);
void skz_canvas_draw_picture(skz_canvas_t* canvas, const skz_picture_t* pic, const skz_matrix_t* matrix, const skz_paint_t* paint);
void skz_canvas_draw_vertices(skz_canvas_t* canvas, const skz_vertices_t* vertices, int mode, const skz_paint_t* paint);
skz_owned_canvas_t* skz_canvas_new_from_bitmap(const skz_bitmap_t* bm);
skz_canvas_t* skz_owned_canvas_as_canvas(skz_owned_canvas_t* oc);
void skz_owned_canvas_destroy(skz_owned_canvas_t* oc);
skz_isize_t skz_canvas_get_base_layer_size(const skz_canvas_t* canvas);
void skz_canvas_clip_shader(skz_canvas_t* canvas, skz_shader_t* shader, int op);
void skz_canvas_draw_image_nine(skz_canvas_t* canvas, const skz_image_t* img, skz_irect_t center, skz_rect_t dst, int filter_mode, const skz_paint_t* paint);
void skz_canvas_draw_image_lattice(skz_canvas_t* canvas, const skz_image_t* img, const skz_lattice_t* lattice, skz_rect_t dst, int filter_mode, const skz_paint_t* paint);
void skz_canvas_draw_atlas(skz_canvas_t* canvas, const skz_image_t* atlas, const skz_rsxform_t* xforms, const skz_rect_t* tex, const uint32_t* colors, size_t count, int mode, const skz_sampling_options_t* sampling, const skz_rect_t* cull_rect, const skz_paint_t* paint);
void skz_canvas_draw_patch(skz_canvas_t* canvas, const skz_point_t cubics[12], const uint32_t* colors_4, const skz_point_t* tex_4, int mode, const skz_paint_t* paint);
void skz_canvas_annotate_url(skz_canvas_t* canvas, skz_rect_t rect, const char* url, size_t url_len);
void skz_canvas_annotate_named_destination(skz_canvas_t* canvas, skz_point_t pt, const char* name, size_t name_len);
void skz_canvas_annotate_link_to_destination(skz_canvas_t* canvas, skz_rect_t rect, const char* name, size_t name_len);
void skz_canvas_draw_shadow(skz_canvas_t* canvas, const skz_path_t* path, skz_point3_t z_plane_params, skz_point3_t light_pos, float light_radius, uint32_t ambient_color, uint32_t spot_color, uint32_t flags);
void skz_shadow_compute_tonal_colors(uint32_t in_ambient, uint32_t in_spot, uint32_t* out_ambient, uint32_t* out_spot);

// Image, Bitmap, Encode, Codec
skz_image_t* skz_image_from_raster_copy(const skz_image_info_t* info, const void* pixels, size_t row_bytes);
skz_image_t* skz_image_from_encoded(skz_data_t* data);
int32_t skz_image_width(const skz_image_t* img);
int32_t skz_image_height(const skz_image_t* img);
uint32_t skz_image_unique_id(const skz_image_t* img);
bool skz_image_is_texture_backed(const skz_image_t* img);
bool skz_image_read_pixels(const skz_image_t* img, skz_direct_context_t* ctx, const skz_image_info_t* dst_info, void* dst_pixels, size_t dst_row_bytes, int32_t src_x, int32_t src_y);
skz_image_t* skz_image_make_subset(const skz_image_t* img, skz_irect_t subset);
skz_image_t* skz_image_make_raster_image(const skz_image_t* img, skz_direct_context_t* ctx);
skz_image_t* skz_image_make_non_texture_image(const skz_image_t* img, skz_direct_context_t* ctx);
skz_image_t* skz_image_make_with_filter(const skz_image_t* img, const skz_image_filter_t* filter, skz_irect_t subset, skz_irect_t clip_bounds, skz_irect_t* out_subset, skz_ipoint_t* out_offset);
bool skz_pixmap_scale_pixels(const skz_image_info_t* src_info, const void* src_pixels, size_t src_row_bytes, const skz_image_info_t* dst_info, void* dst_pixels, size_t dst_row_bytes, const skz_sampling_options_t* sampling);
skz_shader_t* skz_image_make_shader(const skz_image_t* img, int tmx, int tmy, const skz_sampling_options_t* sampling, const skz_matrix_t* local_matrix);
void skz_image_ref(skz_image_t* img);
void skz_image_unref(skz_image_t* img);

skz_bitmap_t* skz_bitmap_new(void);
void skz_bitmap_destroy(skz_bitmap_t* bm);
bool skz_bitmap_alloc_pixels(skz_bitmap_t* bm, const skz_image_info_t* info);
int32_t skz_bitmap_width(const skz_bitmap_t* bm);
int32_t skz_bitmap_height(const skz_bitmap_t* bm);
size_t skz_bitmap_row_bytes(const skz_bitmap_t* bm);
void* skz_bitmap_get_pixels(const skz_bitmap_t* bm);
void skz_bitmap_erase_color(skz_bitmap_t* bm, uint32_t color);
bool skz_bitmap_read_pixels(const skz_bitmap_t* bm, const skz_image_info_t* dst_info, void* dst_pixels, size_t dst_row_bytes, int32_t src_x, int32_t src_y);
skz_bitmap_t* skz_bitmap_extract_subset(const skz_bitmap_t* bm, skz_irect_t subset);
skz_image_t* skz_bitmap_as_image(const skz_bitmap_t* bm);
skz_shader_t* skz_bitmap_make_shader(const skz_bitmap_t* bm, int tmx, int tmy, const skz_sampling_options_t* sampling, const skz_matrix_t* local_matrix);

skz_data_t* skz_encode_png_pixmap(const skz_image_info_t* info, const void* pixels, size_t row_bytes, int32_t zlib_level);
skz_data_t* skz_encode_jpeg_pixmap(const skz_image_info_t* info, const void* pixels, size_t row_bytes, int32_t quality);
skz_data_t* skz_encode_webp_pixmap(const skz_image_info_t* info, const void* pixels, size_t row_bytes, float quality, bool lossless);
skz_data_t* skz_encode_png_image(skz_direct_context_t* ctx, const skz_image_t* img, int32_t zlib_level);
skz_data_t* skz_encode_jpeg_image(skz_direct_context_t* ctx, const skz_image_t* img, int32_t quality);
skz_data_t* skz_encode_webp_image(skz_direct_context_t* ctx, const skz_image_t* img, float quality, bool lossless);
skz_data_t* skz_encode_animated_webp(const skz_encoder_frame_t* frames, size_t count, float quality, bool lossless);

skz_codec_t* skz_codec_new_from_data(skz_data_t* data);
void skz_codec_destroy(skz_codec_t* codec);
skz_image_info_t skz_codec_get_info(const skz_codec_t* codec);
int skz_codec_get_origin(const skz_codec_t* codec);
skz_isize_t skz_codec_get_scaled_dimensions(const skz_codec_t* codec, float desired_scale);
int skz_codec_get_encoded_format(const skz_codec_t* codec);
int32_t skz_codec_get_frame_count(skz_codec_t* codec);
int32_t skz_codec_get_repetition_count(skz_codec_t* codec);
bool skz_codec_get_frame_info(const skz_codec_t* codec, int32_t index, skz_codec_frame_info_t* out_info);
int skz_codec_get_pixels(skz_codec_t* codec, const skz_image_info_t* dst_info, void* dst_pixels, size_t dst_row_bytes);
int skz_codec_get_pixels_frame(skz_codec_t* codec, const skz_image_info_t* dst_info, void* dst_pixels, size_t dst_row_bytes, int32_t frame_index, int32_t prior_frame);
int skz_codec_start_incremental_decode(skz_codec_t* codec, const skz_image_info_t* dst_info, void* dst_pixels, size_t dst_row_bytes, int32_t frame_index, int32_t prior_frame);
int skz_codec_incremental_decode(skz_codec_t* codec, int32_t* out_rows_decoded);

// Effects & SkSL
void skz_shader_ref(skz_shader_t* s);
void skz_shader_unref(skz_shader_t* s);
skz_shader_t* skz_shader_make_empty(void);
skz_shader_t* skz_shader_make_color(uint32_t color);
skz_shader_t* skz_shader_make_color4f(skz_color4f_t color, skz_color_space_t* cs);
skz_shader_t* skz_shader_make_blend(int mode, skz_shader_t* dst, skz_shader_t* src);
skz_shader_t* skz_shader_make_linear_gradient(skz_point_t p0, skz_point_t p1, const skz_color4f_t* colors, const float* pos, size_t count, int mode, const skz_matrix_t* local_matrix);
skz_shader_t* skz_shader_make_radial_gradient(skz_point_t center, float radius, const skz_color4f_t* colors, const float* pos, size_t count, int mode, const skz_matrix_t* local_matrix);
skz_shader_t* skz_shader_make_two_point_conical_gradient(skz_point_t start, float start_r, skz_point_t end, float end_r, const skz_color4f_t* colors, const float* pos, size_t count, int mode, const skz_matrix_t* local_matrix);
skz_shader_t* skz_shader_make_sweep_gradient(skz_point_t center, float start_angle, float end_angle, const skz_color4f_t* colors, const float* pos, size_t count, int mode, const skz_matrix_t* local_matrix);
skz_shader_t* skz_shader_make_linear_gradient_ex(skz_point_t p0, skz_point_t p1, const skz_color4f_t* colors, const float* pos, size_t count, int mode, skz_color_space_t* cs, const skz_gradient_interpolation_t* interp, const skz_matrix_t* local_matrix);
skz_shader_t* skz_shader_make_radial_gradient_ex(skz_point_t center, float radius, const skz_color4f_t* colors, const float* pos, size_t count, int mode, skz_color_space_t* cs, const skz_gradient_interpolation_t* interp, const skz_matrix_t* local_matrix);
skz_shader_t* skz_shader_make_two_point_conical_gradient_ex(skz_point_t start, float start_r, skz_point_t end, float end_r, const skz_color4f_t* colors, const float* pos, size_t count, int mode, skz_color_space_t* cs, const skz_gradient_interpolation_t* interp, const skz_matrix_t* local_matrix);
skz_shader_t* skz_shader_make_sweep_gradient_ex(skz_point_t center, float start_angle, float end_angle, const skz_color4f_t* colors, const float* pos, size_t count, int mode, skz_color_space_t* cs, const skz_gradient_interpolation_t* interp, const skz_matrix_t* local_matrix);
skz_shader_t* skz_shader_make_fractal_noise(float freq_x, float freq_y, int32_t octaves, float seed, const skz_isize_t* tile_size);
skz_shader_t* skz_shader_make_turbulence(float freq_x, float freq_y, int32_t octaves, float seed, const skz_isize_t* tile_size);
skz_shader_t* skz_shader_with_local_matrix(const skz_shader_t* s, const skz_matrix_t* local_matrix);

void skz_color_filter_ref(skz_color_filter_t* cf);
void skz_color_filter_unref(skz_color_filter_t* cf);
skz_color_filter_t* skz_color_filter_make_blend(uint32_t color, int mode);
skz_color_filter_t* skz_color_filter_make_blend4f(skz_color4f_t color, skz_color_space_t* cs, int mode);
skz_color_filter_t* skz_color_filter_make_matrix(const float row_major_20[20]);
skz_color_filter_t* skz_color_filter_make_hsla_matrix(const float row_major_20[20]);
skz_color_filter_t* skz_color_filter_make_compose(skz_color_filter_t* outer, skz_color_filter_t* inner);
skz_color_filter_t* skz_color_filter_make_lerp(float t, skz_color_filter_t* dst, skz_color_filter_t* src);
skz_color_filter_t* skz_color_filter_make_table(const uint8_t table[256]);
skz_color_filter_t* skz_color_filter_make_table_argb(const uint8_t* table_a, const uint8_t* table_r, const uint8_t* table_g, const uint8_t* table_b);
skz_color_filter_t* skz_color_filter_make_lighting(uint32_t mul, uint32_t add);
skz_color_filter_t* skz_color_filter_make_luma(void);
skz_color_filter_t* skz_color_filter_make_srgb_to_linear(void);
skz_color_filter_t* skz_color_filter_make_linear_to_srgb(void);
skz_color_filter_t* skz_color_filter_make_high_contrast(const skz_high_contrast_config_t* cfg);

void skz_mask_filter_ref(skz_mask_filter_t* mf);
void skz_mask_filter_unref(skz_mask_filter_t* mf);
skz_mask_filter_t* skz_mask_filter_make_blur(int style, float sigma, bool respect_ctm);
skz_mask_filter_t* skz_mask_filter_make_shader(skz_shader_t* shader);

void skz_image_filter_ref(skz_image_filter_t* f);
void skz_image_filter_unref(skz_image_filter_t* f);
skz_image_filter_t* skz_image_filter_make_blur(float sigma_x, float sigma_y, int tile_mode, skz_image_filter_t* input, const skz_rect_t* crop);
skz_image_filter_t* skz_image_filter_make_drop_shadow(float dx, float dy, float sigma_x, float sigma_y, uint32_t color, skz_image_filter_t* input, const skz_rect_t* crop);
skz_image_filter_t* skz_image_filter_make_drop_shadow_only(float dx, float dy, float sigma_x, float sigma_y, uint32_t color, skz_image_filter_t* input, const skz_rect_t* crop);
skz_image_filter_t* skz_image_filter_make_offset(float dx, float dy, skz_image_filter_t* input, const skz_rect_t* crop);
skz_image_filter_t* skz_image_filter_make_color_filter(skz_color_filter_t* cf, skz_image_filter_t* input, const skz_rect_t* crop);
skz_image_filter_t* skz_image_filter_make_compose(skz_image_filter_t* outer, skz_image_filter_t* inner);
skz_image_filter_t* skz_image_filter_make_blend(int mode, skz_image_filter_t* bg, skz_image_filter_t* fg, const skz_rect_t* crop);
skz_image_filter_t* skz_image_filter_make_blend_with_blender(skz_blender_t* blender, skz_image_filter_t* bg, skz_image_filter_t* fg, const skz_rect_t* crop);
skz_image_filter_t* skz_image_filter_make_arithmetic(float k1, float k2, float k3, float k4, bool enforce_pm, skz_image_filter_t* bg, skz_image_filter_t* fg, const skz_rect_t* crop);
skz_image_filter_t* skz_image_filter_make_crop(skz_rect_t rect, int tile_mode, skz_image_filter_t* input);
skz_image_filter_t* skz_image_filter_make_displacement_map(int x_channel, int y_channel, float scale, skz_image_filter_t* displacement, skz_image_filter_t* color, const skz_rect_t* crop);
skz_image_filter_t* skz_image_filter_make_image(skz_image_t* img, skz_rect_t src_rect, skz_rect_t dst_rect, const skz_sampling_options_t* sampling);
skz_image_filter_t* skz_image_filter_make_magnifier(skz_rect_t lens_bounds, float zoom_amount, float inset, const skz_sampling_options_t* sampling, skz_image_filter_t* input, const skz_rect_t* crop);
skz_image_filter_t* skz_image_filter_make_matrix_convolution(skz_isize_t kernel_size, const float* kernel, float gain, float bias, skz_ipoint_t kernel_offset, int tile_mode, bool convolve_alpha, skz_image_filter_t* input, const skz_rect_t* crop);
skz_image_filter_t* skz_image_filter_make_matrix_transform(const skz_matrix_t* matrix, const skz_sampling_options_t* sampling, skz_image_filter_t* input);
skz_image_filter_t* skz_image_filter_make_merge(skz_image_filter_t* const* filters, size_t count, const skz_rect_t* crop);
skz_image_filter_t* skz_image_filter_make_picture(skz_picture_t* pic, const skz_rect_t* target_rect);
skz_image_filter_t* skz_image_filter_make_shader(skz_shader_t* shader, bool dither, const skz_rect_t* crop);
skz_image_filter_t* skz_image_filter_make_tile(skz_rect_t src, skz_rect_t dst, skz_image_filter_t* input);
skz_image_filter_t* skz_image_filter_make_dilate(float rx, float ry, skz_image_filter_t* input, const skz_rect_t* crop);
skz_image_filter_t* skz_image_filter_make_erode(float rx, float ry, skz_image_filter_t* input, const skz_rect_t* crop);
skz_image_filter_t* skz_image_filter_make_distant_lit_diffuse(skz_point3_t dir, uint32_t light_color, float surface_scale, float kd, skz_image_filter_t* input, const skz_rect_t* crop);
skz_image_filter_t* skz_image_filter_make_point_lit_diffuse(skz_point3_t loc, uint32_t light_color, float surface_scale, float kd, skz_image_filter_t* input, const skz_rect_t* crop);
skz_image_filter_t* skz_image_filter_make_spot_lit_diffuse(skz_point3_t loc, skz_point3_t target, float falloff_exp, float cutoff_angle, uint32_t light_color, float surface_scale, float kd, skz_image_filter_t* input, const skz_rect_t* crop);
skz_image_filter_t* skz_image_filter_make_distant_lit_specular(skz_point3_t dir, uint32_t light_color, float surface_scale, float ks, float shininess, skz_image_filter_t* input, const skz_rect_t* crop);
skz_image_filter_t* skz_image_filter_make_point_lit_specular(skz_point3_t loc, uint32_t light_color, float surface_scale, float ks, float shininess, skz_image_filter_t* input, const skz_rect_t* crop);
skz_image_filter_t* skz_image_filter_make_spot_lit_specular(skz_point3_t loc, skz_point3_t target, float falloff_exp, float cutoff_angle, uint32_t light_color, float surface_scale, float ks, float shininess, skz_image_filter_t* input, const skz_rect_t* crop);
skz_image_filter_t* skz_image_filter_make_runtime_shader(const skz_runtime_effect_t* effect, const void* uniforms, size_t uniform_bytes, const char* child_shader_name, float sample_radius, skz_image_filter_t* input);

void skz_path_effect_ref(skz_path_effect_t* pe);
void skz_path_effect_unref(skz_path_effect_t* pe);
skz_path_effect_t* skz_path_effect_make_dash(const float* intervals, size_t count, float phase);
skz_path_effect_t* skz_path_effect_make_corner(float radius);
skz_path_effect_t* skz_path_effect_make_discrete(float seg_length, float dev, uint32_t seed);
skz_path_effect_t* skz_path_effect_make_trim(float start_t, float stop_t, int mode);
skz_path_effect_t* skz_path_effect_make_path_1d(const skz_path_t* path, float advance, float phase, int style);
skz_path_effect_t* skz_path_effect_make_line_2d(float width, const skz_matrix_t* matrix);
skz_path_effect_t* skz_path_effect_make_path_2d(const skz_matrix_t* matrix, const skz_path_t* path);
skz_path_effect_t* skz_path_effect_make_compose(skz_path_effect_t* outer, skz_path_effect_t* inner);
skz_path_effect_t* skz_path_effect_make_sum(skz_path_effect_t* first, skz_path_effect_t* second);
skz_path_t* skz_path_effect_filter_path(const skz_path_effect_t* pe, const skz_path_t* src, const skz_paint_t* paint, const skz_rect_t* cull_rect, const skz_matrix_t* ctm);

void skz_blender_ref(skz_blender_t* b);
void skz_blender_unref(skz_blender_t* b);
skz_blender_t* skz_blender_make_mode(int mode);
skz_blender_t* skz_blender_make_arithmetic(float k1, float k2, float k3, float k4, bool enforce_pm);

skz_runtime_effect_t* skz_runtime_effect_make_for_shader(const uint8_t* sksl, size_t len, skz_data_t** out_error);
skz_runtime_effect_t* skz_runtime_effect_make_for_color_filter(const uint8_t* sksl, size_t len, skz_data_t** out_error);
skz_runtime_effect_t* skz_runtime_effect_make_for_blender(const uint8_t* sksl, size_t len, skz_data_t** out_error);
size_t skz_runtime_effect_uniform_size(const skz_runtime_effect_t* effect);
size_t skz_runtime_effect_uniform_count(const skz_runtime_effect_t* effect);
bool skz_runtime_effect_get_uniform(const skz_runtime_effect_t* effect, size_t index, skz_runtime_uniform_info_t* out_info);
size_t skz_runtime_effect_child_count(const skz_runtime_effect_t* effect);
bool skz_runtime_effect_get_child(const skz_runtime_effect_t* effect, size_t index, skz_runtime_child_info_t* out_info);
skz_shader_t* skz_runtime_effect_make_shader(const skz_runtime_effect_t* effect, const void* uniforms, size_t uniform_bytes, skz_shader_t* const* child_shaders, size_t child_count, const skz_matrix_t* local_matrix);
skz_shader_t* skz_runtime_effect_make_shader_ex(const skz_runtime_effect_t* effect, const void* uniforms, size_t uniform_bytes, const skz_runtime_child_t* children, size_t child_count, const skz_matrix_t* local_matrix);
skz_color_filter_t* skz_runtime_effect_make_color_filter(const skz_runtime_effect_t* effect, const void* uniforms, size_t uniform_bytes);
skz_color_filter_t* skz_runtime_effect_make_color_filter_ex(const skz_runtime_effect_t* effect, const void* uniforms, size_t uniform_bytes, const skz_runtime_child_t* children, size_t child_count);
skz_blender_t* skz_runtime_effect_make_blender(const skz_runtime_effect_t* effect, const void* uniforms, size_t uniform_bytes);
skz_blender_t* skz_runtime_effect_make_blender_ex(const skz_runtime_effect_t* effect, const void* uniforms, size_t uniform_bytes, const skz_runtime_child_t* children, size_t child_count);
void skz_runtime_effect_ref(skz_runtime_effect_t* effect);
void skz_runtime_effect_unref(skz_runtime_effect_t* effect);

// Picture & Vertices
skz_picture_recorder_t* skz_picture_recorder_new(void);
void skz_picture_recorder_destroy(skz_picture_recorder_t* rec);
skz_canvas_t* skz_picture_recorder_begin_recording(skz_picture_recorder_t* rec, skz_rect_t cull_rect);
skz_picture_t* skz_picture_recorder_finish_recording(skz_picture_recorder_t* rec);
skz_rect_t skz_picture_cull_rect(const skz_picture_t* pic);
uint32_t skz_picture_unique_id(const skz_picture_t* pic);
skz_data_t* skz_picture_serialize(const skz_picture_t* pic);
skz_picture_t* skz_picture_deserialize(const void* data, size_t len);
void skz_picture_ref(skz_picture_t* pic);
void skz_picture_unref(skz_picture_t* pic);

skz_vertices_t* skz_vertices_make_copy(int mode, int32_t vertex_count, const skz_point_t* positions, const skz_point_t* texs, const uint32_t* colors, int32_t index_count, const uint16_t* indices);
skz_rect_t skz_vertices_bounds(const skz_vertices_t* v);
void skz_vertices_ref(skz_vertices_t* v);
void skz_vertices_unref(skz_vertices_t* v);

// Text
skz_font_mgr_t* skz_font_mgr_new_default(void);
int32_t skz_font_mgr_count_families(const skz_font_mgr_t* mgr);
skz_data_t* skz_font_mgr_get_family_name(const skz_font_mgr_t* mgr, int32_t index);
skz_font_style_set_t* skz_font_mgr_create_style_set(const skz_font_mgr_t* mgr, int32_t index);
skz_font_style_set_t* skz_font_mgr_match_family(const skz_font_mgr_t* mgr, const char* family_name);
skz_typeface_t* skz_font_mgr_match_family_style(const skz_font_mgr_t* mgr, const char* family_name, skz_font_style_t style);
skz_typeface_t* skz_font_mgr_match_family_style_character(const skz_font_mgr_t* mgr, const char* family_name, skz_font_style_t style, const char* const* bcp47, int32_t bcp47_count, int32_t character);
skz_typeface_t* skz_font_mgr_make_from_data(const skz_font_mgr_t* mgr, skz_data_t* data, int32_t ttc_index);
skz_typeface_t* skz_font_mgr_make_from_file(const skz_font_mgr_t* mgr, const char* path, int32_t ttc_index);
void skz_font_mgr_ref(skz_font_mgr_t* mgr);
void skz_font_mgr_unref(skz_font_mgr_t* mgr);

int32_t skz_font_style_set_count(skz_font_style_set_t* set);
void skz_font_style_set_get_style(skz_font_style_set_t* set, int32_t index, skz_font_style_t* out_style, skz_data_t** out_name);
skz_typeface_t* skz_font_style_set_create_typeface(skz_font_style_set_t* set, int32_t index);
skz_typeface_t* skz_font_style_set_match_style(skz_font_style_set_t* set, skz_font_style_t pattern);
void skz_font_style_set_ref(skz_font_style_set_t* set);
void skz_font_style_set_unref(skz_font_style_set_t* set);

skz_font_style_t skz_typeface_get_font_style(const skz_typeface_t* tf);
bool skz_typeface_is_bold(const skz_typeface_t* tf);
bool skz_typeface_is_italic(const skz_typeface_t* tf);
bool skz_typeface_is_fixed_pitch(const skz_typeface_t* tf);
int32_t skz_typeface_count_glyphs(const skz_typeface_t* tf);
int32_t skz_typeface_get_units_per_em(const skz_typeface_t* tf);
skz_data_t* skz_typeface_get_family_name(const skz_typeface_t* tf);
uint32_t skz_typeface_unique_id(const skz_typeface_t* tf);
skz_typeface_t* skz_typeface_make_clone_variations(const skz_typeface_t* tf, const skz_variation_coordinate_t* coords, size_t count);
int32_t skz_typeface_get_variation_design_parameters(const skz_typeface_t* tf, skz_variation_axis_t* out_axes, size_t count);
skz_data_t* skz_typeface_get_postscript_name(const skz_typeface_t* tf);
bool skz_typeface_get_kerning_pair_adjustments(const skz_typeface_t* tf, const uint16_t* glyphs, size_t glyph_count, int32_t* out_adjustments, size_t adj_count);
skz_data_t* skz_typeface_serialize(const skz_typeface_t* tf, int behavior);
skz_typeface_t* skz_typeface_deserialize(const void* data, size_t len, skz_font_mgr_t* last_resort_mgr);
int32_t skz_typeface_count_tables(const skz_typeface_t* tf);
int32_t skz_typeface_read_table_tags(const skz_typeface_t* tf, uint32_t* tags, size_t count);
skz_data_t* skz_typeface_copy_table_data(const skz_typeface_t* tf, uint32_t tag);
void skz_typeface_ref(skz_typeface_t* tf);
void skz_typeface_unref(skz_typeface_t* tf);

skz_font_t* skz_font_new(skz_typeface_t* tf, float size, float scale_x, float skew_x);
skz_font_t* skz_font_clone(const skz_font_t* font);
void skz_font_destroy(skz_font_t* font);
float skz_font_get_size(const skz_font_t* font);
void skz_font_set_size(skz_font_t* font, float size);
void skz_font_set_edging(skz_font_t* font, int edging);
void skz_font_set_hinting(skz_font_t* font, int hinting);
void skz_font_set_subpixel(skz_font_t* font, bool subpixel);
void skz_font_set_embolden(skz_font_t* font, bool embolden);
float skz_font_get_metrics(const skz_font_t* font, skz_font_metrics_t* out_metrics);
float skz_font_get_spacing(const skz_font_t* font);
uint16_t skz_font_unichar_to_glyph(const skz_font_t* font, int32_t unichar);
void skz_font_unichars_to_glyphs(const skz_font_t* font, const int32_t* unichars, size_t count, uint16_t* out_glyphs);
size_t skz_font_text_to_glyphs(const skz_font_t* font, const void* text, size_t byte_len, int encoding, uint16_t* glyphs, size_t max_glyph_count);
float skz_font_measure_text(const skz_font_t* font, const void* text, size_t byte_len, int encoding, skz_rect_t* bounds, const skz_paint_t* paint);
void skz_font_get_widths(const skz_font_t* font, const uint16_t* glyphs, size_t count, float* widths);
void skz_font_get_bounds(const skz_font_t* font, const uint16_t* glyphs, size_t count, skz_rect_t* bounds, const skz_paint_t* paint);
void skz_font_get_pos(const skz_font_t* font, const uint16_t* glyphs, size_t count, skz_point_t* out_pos, skz_point_t origin);
void skz_font_get_xpos(const skz_font_t* font, const uint16_t* glyphs, size_t count, float* out_xpos, float origin);
skz_path_t* skz_font_get_path(const skz_font_t* font, uint16_t glyph);

skz_text_blob_t* skz_text_blob_make_from_text(const void* text, size_t byte_len, const skz_font_t* font, int encoding);
skz_text_blob_t* skz_text_blob_make_from_pos_text(const void* text, size_t byte_len, const skz_point_t* pos, size_t pos_count, const skz_font_t* font, int encoding);
skz_rect_t skz_text_blob_bounds(const skz_text_blob_t* blob);
uint32_t skz_text_blob_unique_id(const skz_text_blob_t* blob);
void skz_text_blob_ref(skz_text_blob_t* blob);
void skz_text_blob_unref(skz_text_blob_t* blob);

skz_text_blob_builder_t* skz_text_blob_builder_new(void);
void skz_text_blob_builder_destroy(skz_text_blob_builder_t* builder);
skz_text_blob_t* skz_text_blob_builder_make(skz_text_blob_builder_t* builder);
skz_text_blob_run_buffer_t skz_text_blob_builder_alloc_run(skz_text_blob_builder_t* builder, const skz_font_t* font, int32_t count, float x, float y, const skz_rect_t* bounds);
skz_text_blob_run_buffer_t skz_text_blob_builder_alloc_run_pos_h(skz_text_blob_builder_t* builder, const skz_font_t* font, int32_t count, float y, const skz_rect_t* bounds);
skz_text_blob_run_buffer_t skz_text_blob_builder_alloc_run_pos(skz_text_blob_builder_t* builder, const skz_font_t* font, int32_t count, const skz_rect_t* bounds);
skz_text_blob_run_buffer_t skz_text_blob_builder_alloc_run_rsxform(skz_text_blob_builder_t* builder, const skz_font_t* font, int32_t count);

// Shaper (HarfBuzz + ICU)
skz_text_blob_t* skz_shaper_shape_to_text_blob(const uint8_t* utf8, size_t len, const skz_font_t* font, skz_font_mgr_t* font_mgr, bool left_to_right, float max_width, skz_point_t* out_end_point);
skz_text_blob_t* skz_shaper_shape_to_text_blob_with_features(const uint8_t* utf8, size_t len, const skz_font_t* font, skz_font_mgr_t* font_mgr, bool left_to_right, float max_width, const skz_shaper_feature_t* features, size_t feature_count, skz_point_t* out_end_point);

// Paragraph
skz_typeface_font_provider_t* skz_typeface_font_provider_new(void);
void skz_typeface_font_provider_register(skz_typeface_font_provider_t* provider, skz_typeface_t* tf, const char* alias);
void skz_typeface_font_provider_ref(skz_typeface_font_provider_t* provider);
void skz_typeface_font_provider_unref(skz_typeface_font_provider_t* provider);

skz_font_collection_t* skz_font_collection_new(void);
void skz_font_collection_set_default_font_mgr(skz_font_collection_t* fc, skz_font_mgr_t* mgr);
void skz_font_collection_set_asset_font_mgr(skz_font_collection_t* fc, skz_typeface_font_provider_t* provider);
void skz_font_collection_enable_font_fallback(skz_font_collection_t* fc, bool enabled);
void skz_font_collection_set_paragraph_cache_enabled(skz_font_collection_t* fc, bool enabled);
void skz_font_collection_ref(skz_font_collection_t* fc);
void skz_font_collection_unref(skz_font_collection_t* fc);

skz_text_style_t* skz_text_style_new(void);
void skz_text_style_destroy(skz_text_style_t* ts);
void skz_text_style_set_color(skz_text_style_t* ts, uint32_t color);
void skz_text_style_set_font_size(skz_text_style_t* ts, float size);
void skz_text_style_set_font_style(skz_text_style_t* ts, skz_font_style_t style);
void skz_text_style_set_font_families(skz_text_style_t* ts, const char* const* families, size_t count);
void skz_text_style_set_height(skz_text_style_t* ts, float height, bool override_height);
void skz_text_style_set_half_leading(skz_text_style_t* ts, bool half_leading);
void skz_text_style_set_baseline_shift(skz_text_style_t* ts, float shift);
void skz_text_style_set_letter_spacing(skz_text_style_t* ts, float spacing);
void skz_text_style_set_word_spacing(skz_text_style_t* ts, float spacing);
void skz_text_style_set_locale(skz_text_style_t* ts, const char* locale);
void skz_text_style_set_typeface(skz_text_style_t* ts, skz_typeface_t* tf);
void skz_text_style_set_decoration(skz_text_style_t* ts, uint32_t decoration_mask, uint32_t color, int style, float thickness_mul);
void skz_text_style_set_foreground_paint(skz_text_style_t* ts, const skz_paint_t* paint);
void skz_text_style_set_background_paint(skz_text_style_t* ts, const skz_paint_t* paint);
void skz_text_style_add_shadow(skz_text_style_t* ts, skz_text_shadow_t shadow);
void skz_text_style_reset_shadows(skz_text_style_t* ts);
void skz_text_style_add_font_feature(skz_text_style_t* ts, const char* name, int32_t value);
void skz_text_style_reset_font_features(skz_text_style_t* ts);

skz_paragraph_style_t* skz_paragraph_style_new(void);
void skz_paragraph_style_destroy(skz_paragraph_style_t* ps);
void skz_paragraph_style_set_text_align(skz_paragraph_style_t* ps, int text_align);
void skz_paragraph_style_set_text_direction(skz_paragraph_style_t* ps, int dir);
void skz_paragraph_style_set_max_lines(skz_paragraph_style_t* ps, size_t max_lines);
void skz_paragraph_style_set_ellipsis(skz_paragraph_style_t* ps, const char* ellipsis_utf8);
void skz_paragraph_style_set_height(skz_paragraph_style_t* ps, float height);
void skz_paragraph_style_set_text_height_behavior(skz_paragraph_style_t* ps, int behavior);
void skz_paragraph_style_set_replace_tab_characters(skz_paragraph_style_t* ps, bool value);
void skz_paragraph_style_set_text_style(skz_paragraph_style_t* ps, const skz_text_style_t* ts);
void skz_paragraph_style_set_strut_style(skz_paragraph_style_t* ps, const skz_strut_style_t* strut);

skz_paragraph_builder_t* skz_paragraph_builder_new(const skz_paragraph_style_t* ps, skz_font_collection_t* fc);
void skz_paragraph_builder_destroy(skz_paragraph_builder_t* pb);
void skz_paragraph_builder_push_style(skz_paragraph_builder_t* pb, const skz_text_style_t* ts);
void skz_paragraph_builder_pop(skz_paragraph_builder_t* pb);
void skz_paragraph_builder_add_text(skz_paragraph_builder_t* pb, const uint8_t* utf8, size_t len);
void skz_paragraph_builder_add_placeholder(skz_paragraph_builder_t* pb, const skz_placeholder_style_t* placeholder);
void skz_paragraph_builder_reset(skz_paragraph_builder_t* pb);
skz_paragraph_t* skz_paragraph_builder_build(skz_paragraph_builder_t* pb);

void skz_paragraph_destroy(skz_paragraph_t* p);
void skz_paragraph_layout(skz_paragraph_t* p, float width);
void skz_paragraph_paint(skz_paragraph_t* p, skz_canvas_t* canvas, float x, float y);
float skz_paragraph_get_max_width(skz_paragraph_t* p);
float skz_paragraph_get_height(skz_paragraph_t* p);
float skz_paragraph_get_min_intrinsic_width(skz_paragraph_t* p);
float skz_paragraph_get_max_intrinsic_width(skz_paragraph_t* p);
float skz_paragraph_get_alphabetic_baseline(skz_paragraph_t* p);
float skz_paragraph_get_ideographic_baseline(skz_paragraph_t* p);
float skz_paragraph_get_longest_line(skz_paragraph_t* p);
bool skz_paragraph_did_exceed_max_lines(skz_paragraph_t* p);
size_t skz_paragraph_line_number(skz_paragraph_t* p);
int32_t skz_paragraph_unresolved_glyphs(skz_paragraph_t* p);
void skz_paragraph_mark_dirty(skz_paragraph_t* p);
void skz_paragraph_update_text_align(skz_paragraph_t* p, int text_align);
void skz_paragraph_update_font_size(skz_paragraph_t* p, size_t from, size_t to, float font_size);
void skz_paragraph_update_foreground_paint(skz_paragraph_t* p, size_t from, size_t to, const skz_paint_t* paint);
void skz_paragraph_update_background_paint(skz_paragraph_t* p, size_t from, size_t to, const skz_paint_t* paint);
skz_position_with_affinity_t skz_paragraph_get_glyph_position_at_coordinate(skz_paragraph_t* p, float dx, float dy);
skz_text_range_t skz_paragraph_get_word_boundary(skz_paragraph_t* p, uint32_t offset);
size_t skz_paragraph_get_rects_for_range(skz_paragraph_t* p, uint32_t start, uint32_t end, int height_style, int width_style, skz_text_box_t* out_boxes, size_t capacity);
size_t skz_paragraph_get_rects_for_placeholders(skz_paragraph_t* p, skz_text_box_t* out_boxes, size_t capacity);
size_t skz_paragraph_get_line_metrics(skz_paragraph_t* p, skz_line_metrics_t* out_metrics, size_t capacity);
bool skz_paragraph_get_line_metrics_at(const skz_paragraph_t* p, int32_t line_number, skz_line_metrics_t* out_metrics);
int32_t skz_paragraph_get_line_number_at(const skz_paragraph_t* p, size_t utf8_index);
skz_path_t* skz_paragraph_get_line_path(skz_paragraph_t* p, int32_t line_number, int32_t* out_unconvertible_count);
skz_text_range_t skz_paragraph_get_actual_text_range(const skz_paragraph_t* p, int32_t line_number, bool include_spaces);
bool skz_paragraph_get_glyph_cluster_at(skz_paragraph_t* p, size_t utf8_index, skz_glyph_cluster_info_t* out_info);
bool skz_paragraph_get_closest_glyph_cluster_at(skz_paragraph_t* p, float dx, float dy, skz_glyph_cluster_info_t* out_info);
void skz_paragraph_visit(skz_paragraph_t* p, void* ctx, skz_paragraph_visitor_fn cb);

// PDF
skz_pdf_structure_element_t* skz_pdf_structure_element_new(const char* type_string, int32_t node_id);
void skz_pdf_structure_element_destroy(skz_pdf_structure_element_t* node);
void skz_pdf_structure_element_set_alt(skz_pdf_structure_element_t* node, const char* alt);
void skz_pdf_structure_element_set_lang(skz_pdf_structure_element_t* node, const char* lang);
void skz_pdf_structure_element_append_child(skz_pdf_structure_element_t* parent, skz_pdf_structure_element_t* child);
void skz_pdf_structure_element_attr_int(skz_pdf_structure_element_t* node, const char* owner, const char* name, int32_t value);
void skz_pdf_structure_element_attr_float(skz_pdf_structure_element_t* node, const char* owner, const char* name, float value);
void skz_pdf_structure_element_attr_name(skz_pdf_structure_element_t* node, const char* owner, const char* name, const char* value);
void skz_pdf_structure_element_attr_text(skz_pdf_structure_element_t* node, const char* owner, const char* name, const char* value);
void skz_pdf_structure_element_attr_float_array(skz_pdf_structure_element_t* node, const char* owner, const char* name, const float* values, size_t count);
void skz_pdf_structure_element_attr_node_id_array(skz_pdf_structure_element_t* node, const char* owner, const char* name, const int32_t* ids, size_t count);

skz_document_t* skz_pdf_make_document(skz_dynamic_wstream_t* wstream, const skz_pdf_metadata_t* metadata);
void skz_pdf_set_node_id(skz_canvas_t* canvas, int32_t node_id);
skz_canvas_t* skz_document_begin_page(skz_document_t* doc, float width, float height, const skz_rect_t* content);
void skz_document_end_page(skz_document_t* doc);
void skz_document_close(skz_document_t* doc);
void skz_document_abort(skz_document_t* doc);
void skz_document_unref(skz_document_t* doc);

// ResourceProvider (shared by SVG & Skottie)
skz_resource_provider_t* skz_resource_provider_make_file(const char* base_dir, bool predecode);
skz_resource_provider_t* skz_resource_provider_make_data_uri(skz_resource_provider_t* inner, bool predecode, skz_font_mgr_t* font_mgr);
skz_resource_provider_t* skz_resource_provider_make_caching(skz_resource_provider_t* inner);
skz_resource_provider_t* skz_resource_provider_make_memory(void);
void skz_resource_provider_memory_add(skz_resource_provider_t* rp, const char* name, skz_data_t* data);
void skz_resource_provider_ref(skz_resource_provider_t* rp);
void skz_resource_provider_unref(skz_resource_provider_t* rp);

// SVG
skz_svg_dom_t* skz_svg_dom_make_from_bytes(const uint8_t* xml, size_t len, skz_font_mgr_t* font_mgr);
skz_svg_dom_t* skz_svg_dom_make_from_bytes_with_resources(const uint8_t* xml, size_t len, skz_font_mgr_t* font_mgr, skz_resource_provider_t* rp);
void skz_svg_dom_set_container_size(skz_svg_dom_t* dom, float width, float height);
skz_size_t skz_svg_dom_get_container_size(const skz_svg_dom_t* dom);
skz_size_t skz_svg_dom_intrinsic_size(const skz_svg_dom_t* dom, skz_size_t viewport, float dpi);
bool skz_svg_dom_has_node_by_id(skz_svg_dom_t* dom, const char* id);
void skz_svg_dom_render(const skz_svg_dom_t* dom, skz_canvas_t* canvas);
void skz_svg_dom_render_node(const skz_svg_dom_t* dom, skz_canvas_t* canvas, const char* id);
void skz_svg_dom_ref(skz_svg_dom_t* dom);
void skz_svg_dom_unref(skz_svg_dom_t* dom);

skz_svg_canvas_t* skz_svg_canvas_make(skz_rect_t bounds, skz_dynamic_wstream_t* wstream, uint32_t flags);
skz_canvas_t* skz_svg_canvas_as_canvas(skz_svg_canvas_t* svg_canvas);
void skz_svg_canvas_destroy(skz_svg_canvas_t* svg_canvas);

// Skottie
skz_skottie_animation_t* skz_skottie_make_from_bytes(const uint8_t* json, size_t len, skz_font_mgr_t* font_mgr);
skz_skottie_animation_t* skz_skottie_make_from_bytes_with_slots(const uint8_t* json, size_t len, skz_font_mgr_t* font_mgr, skz_skottie_slot_manager_t** out_slot_manager);
skz_skottie_animation_t* skz_skottie_make_from_bytes_ex(const uint8_t* json, size_t len, skz_font_mgr_t* font_mgr, skz_resource_provider_t* rp, uint32_t builder_flags, void* marker_ctx, skz_skottie_marker_fn marker_cb, skz_skottie_slot_manager_t** out_slot_manager);
double skz_skottie_duration(const skz_skottie_animation_t* anim);
double skz_skottie_fps(const skz_skottie_animation_t* anim);
double skz_skottie_in_point(const skz_skottie_animation_t* anim);
double skz_skottie_out_point(const skz_skottie_animation_t* anim);
skz_size_t skz_skottie_size(const skz_skottie_animation_t* anim);
void skz_skottie_seek(skz_skottie_animation_t* anim, float normalized_t);
skz_rect_t skz_skottie_seek_with_invalidation(skz_skottie_animation_t* anim, float normalized_t);
void skz_skottie_seek_frame(skz_skottie_animation_t* anim, double frame);
skz_rect_t skz_skottie_seek_frame_with_invalidation(skz_skottie_animation_t* anim, double frame);
void skz_skottie_seek_frame_time(skz_skottie_animation_t* anim, double seconds);
void skz_skottie_render(const skz_skottie_animation_t* anim, skz_canvas_t* canvas, const skz_rect_t* dst, uint32_t flags);
void skz_skottie_ref(skz_skottie_animation_t* anim);
void skz_skottie_unref(skz_skottie_animation_t* anim);

bool skz_skottie_slot_manager_set_color(skz_skottie_slot_manager_t* sm, const char* slot_id, uint32_t color);
bool skz_skottie_slot_manager_get_color(const skz_skottie_slot_manager_t* sm, const char* slot_id, uint32_t* out_color);
bool skz_skottie_slot_manager_set_scalar(skz_skottie_slot_manager_t* sm, const char* slot_id, float value);
bool skz_skottie_slot_manager_get_scalar(const skz_skottie_slot_manager_t* sm, const char* slot_id, float* out_value);
bool skz_skottie_slot_manager_set_vec2(skz_skottie_slot_manager_t* sm, const char* slot_id, skz_point_t value);
bool skz_skottie_slot_manager_get_vec2(const skz_skottie_slot_manager_t* sm, const char* slot_id, skz_point_t* out_value);
bool skz_skottie_slot_manager_set_text_string(skz_skottie_slot_manager_t* sm, const char* slot_id, const uint8_t* utf8, size_t len);
bool skz_skottie_slot_manager_set_image(skz_skottie_slot_manager_t* sm, const char* slot_id, skz_image_t* img);
void skz_skottie_slot_manager_ref(skz_skottie_slot_manager_t* sm);
void skz_skottie_slot_manager_unref(skz_skottie_slot_manager_t* sm);

// GPU
bool skz_gpu_has_metal(void);
bool skz_gpu_has_vulkan(void);
bool skz_gpu_has_gl(void);
skz_direct_context_t* skz_gpu_direct_context_make_metal_default(void);
skz_direct_context_t* skz_gpu_direct_context_make_metal(void* mtl_device, void* mtl_queue);
skz_direct_context_t* skz_gpu_direct_context_make_gl_native(void);
skz_direct_context_t* skz_gpu_direct_context_make_gl_assembled(void* ctx, skz_gl_get_proc_fn get_proc, bool gles);
skz_direct_context_t* skz_gpu_direct_context_make_vulkan(void* vk_instance, void* vk_physical_device, void* vk_device, void* vk_queue, uint32_t graphics_queue_index, uint32_t max_api_version, void* get_proc_ctx, skz_vk_get_proc_fn get_proc);
void skz_gpu_direct_context_flush(skz_direct_context_t* ctx);
void skz_gpu_direct_context_flush_surface(skz_direct_context_t* ctx, skz_surface_t* surface);
bool skz_gpu_direct_context_submit(skz_direct_context_t* ctx, bool sync_cpu);
void skz_gpu_direct_context_flush_and_submit(skz_direct_context_t* ctx, bool sync_cpu);
void skz_gpu_direct_context_reset(skz_direct_context_t* ctx, uint32_t backend_state);
void skz_gpu_direct_context_abandon(skz_direct_context_t* ctx);
void skz_gpu_direct_context_release_resources_and_abandon(skz_direct_context_t* ctx);
size_t skz_gpu_direct_context_get_resource_cache_limit(const skz_direct_context_t* ctx);
void skz_gpu_direct_context_set_resource_cache_limit(skz_direct_context_t* ctx, size_t max_bytes);
void skz_gpu_direct_context_get_resource_cache_usage(const skz_direct_context_t* ctx, int32_t* out_count, size_t* out_bytes);
void skz_gpu_direct_context_free_gpu_resources(skz_direct_context_t* ctx);
void skz_gpu_direct_context_purge_unlocked_resources(skz_direct_context_t* ctx, bool scratch_only);
void skz_gpu_direct_context_perform_deferred_cleanup(skz_direct_context_t* ctx, int64_t ms_not_used, bool scratch_only);
int32_t skz_gpu_direct_context_max_texture_size(const skz_direct_context_t* ctx);
int32_t skz_gpu_direct_context_max_render_target_size(const skz_direct_context_t* ctx);
int32_t skz_gpu_direct_context_max_surface_sample_count(const skz_direct_context_t* ctx, int color_type);
void skz_gpu_direct_context_ref(skz_direct_context_t* ctx);
void skz_gpu_direct_context_unref(skz_direct_context_t* ctx);

skz_backend_texture_t* skz_gpu_direct_context_create_backend_texture(skz_direct_context_t* ctx, int32_t width, int32_t height, int color_type, bool mipmapped, bool renderable);
void skz_gpu_direct_context_delete_backend_texture(skz_direct_context_t* ctx, skz_backend_texture_t* tex);
skz_backend_texture_t* skz_gpu_backend_texture_make_metal(int32_t width, int32_t height, bool mipmapped, void* mtl_texture);
skz_backend_texture_t* skz_gpu_backend_texture_make_gl(int32_t width, int32_t height, bool mipmapped, uint32_t target, uint32_t id, uint32_t format);
void skz_gpu_backend_texture_destroy(skz_backend_texture_t* tex);
bool skz_gpu_backend_texture_is_valid(const skz_backend_texture_t* tex);
int32_t skz_gpu_backend_texture_width(const skz_backend_texture_t* tex);
int32_t skz_gpu_backend_texture_height(const skz_backend_texture_t* tex);
bool skz_gpu_backend_texture_has_mipmaps(const skz_backend_texture_t* tex);

skz_surface_t* skz_gpu_surface_make_render_target(skz_direct_context_t* ctx, const skz_image_info_t* info, int32_t sample_count, int origin, bool budgeted);
skz_surface_t* skz_gpu_surface_wrap_backend_texture(skz_direct_context_t* ctx, const skz_backend_texture_t* tex, int origin, int32_t sample_count, int color_type, skz_color_space_t* cs, const skz_surface_props_t* props);
skz_backend_texture_t* skz_gpu_surface_get_backend_texture(skz_surface_t* surface, int access);
void skz_gpu_surface_resolve_msaa(skz_surface_t* surface);
skz_surface_t* skz_gpu_surface_wrap_gl_framebuffer(skz_direct_context_t* ctx, int32_t width, int32_t height, int32_t sample_count, int32_t stencil_bits, uint32_t fbo_id, uint32_t gl_format, int origin, int color_type, skz_color_space_t* cs, const skz_surface_props_t* props);
skz_surface_t* skz_gpu_surface_wrap_ca_metal_layer(skz_direct_context_t* ctx, void* ca_metal_layer, int origin, int32_t sample_count, int color_type, skz_color_space_t* cs, const skz_surface_props_t* props, void** out_drawable);
skz_surface_t* skz_gpu_surface_wrap_mtk_view(skz_direct_context_t* ctx, void* mtk_view, int origin, int32_t sample_count, int color_type, skz_color_space_t* cs, const skz_surface_props_t* props);
void skz_gpu_metal_present_drawable(void* mtl_queue, void* mtl_drawable);

skz_image_t* skz_gpu_image_borrow_texture(skz_direct_context_t* ctx, const skz_backend_texture_t* tex, int origin, int color_type, int alpha_type, skz_color_space_t* cs);
skz_image_t* skz_gpu_image_adopt_texture(skz_direct_context_t* ctx, const skz_backend_texture_t* tex, int origin, int color_type, int alpha_type, skz_color_space_t* cs);
skz_image_t* skz_gpu_image_texture_from_image(skz_direct_context_t* ctx, const skz_image_t* img, bool mipmapped, bool budgeted);
skz_image_t* skz_gpu_image_from_yuva_pixmaps(skz_direct_context_t* ctx, const skz_yuva_info_t* yuva_info, const skz_yuva_plane_t* planes, size_t plane_count, bool build_mips, bool limit_to_max_tex, skz_color_space_t* dst_cs);

// GPU (Graphite: Metal / Vulkan / Multi-threaded Recorder / Precompile)
bool skz_graphite_is_available(void);
bool skz_graphite_has_metal(void);
bool skz_graphite_has_vulkan(void);

skz_graphite_context_t* skz_graphite_context_make_metal_default(const skz_graphite_context_options_t* opts);
skz_graphite_context_t* skz_graphite_context_make_metal(void* mtl_device, void* mtl_queue, const skz_graphite_context_options_t* opts);
skz_graphite_context_t* skz_graphite_context_make_vulkan(void* vk_instance, void* vk_physical_device, void* vk_device, void* vk_queue, uint32_t graphics_queue_index, uint32_t max_api_version, void* get_proc_ctx, skz_vk_get_proc_fn get_proc, const skz_graphite_context_options_t* opts);
void skz_graphite_context_destroy(skz_graphite_context_t* ctx);
int skz_graphite_context_backend(const skz_graphite_context_t* ctx);
skz_graphite_recorder_t* skz_graphite_context_make_recorder(skz_graphite_context_t* ctx, const skz_graphite_recorder_options_t* opts);
skz_graphite_precompile_context_t* skz_graphite_context_make_precompile_context(skz_graphite_context_t* ctx);
int skz_graphite_context_insert_recording(skz_graphite_context_t* ctx, const skz_graphite_insert_recording_info_t* info);
bool skz_graphite_context_submit(skz_graphite_context_t* ctx, bool sync_cpu);
bool skz_graphite_context_submit_ex(skz_graphite_context_t* ctx, bool sync_cpu, bool mark_frame_boundary, uint64_t frame_id, void* finished_ctx, skz_graphite_finished_fn finished_proc);
bool skz_graphite_context_has_unfinished_gpu_work(const skz_graphite_context_t* ctx);
bool skz_graphite_context_has_pending_gpu_work(const skz_graphite_context_t* ctx);
void skz_graphite_context_check_async_work_completion(skz_graphite_context_t* ctx);
bool skz_graphite_context_is_device_lost(const skz_graphite_context_t* ctx);
int32_t skz_graphite_context_max_texture_size(const skz_graphite_context_t* ctx);
bool skz_graphite_context_supports_protected_content(const skz_graphite_context_t* ctx);
void skz_graphite_context_free_gpu_resources(skz_graphite_context_t* ctx);
void skz_graphite_context_perform_deferred_cleanup(skz_graphite_context_t* ctx, int64_t ms_not_used);
size_t skz_graphite_context_current_budgeted_bytes(const skz_graphite_context_t* ctx);
size_t skz_graphite_context_current_purgeable_bytes(const skz_graphite_context_t* ctx);
size_t skz_graphite_context_max_budgeted_bytes(const skz_graphite_context_t* ctx);
void skz_graphite_context_set_max_budgeted_bytes(skz_graphite_context_t* ctx, size_t max_bytes);
void skz_graphite_context_delete_backend_texture(skz_graphite_context_t* ctx, const skz_graphite_backend_texture_t* tex);
void skz_graphite_context_async_rescale_and_read_pixels_surface(skz_graphite_context_t* ctx, const skz_surface_t* src, const skz_image_info_t* dst_info, skz_irect_t src_rect, int rescale_gamma, int rescale_mode, void* cb_ctx, skz_async_read_pixels_fn cb);
void skz_graphite_context_async_rescale_and_read_pixels_image(skz_graphite_context_t* ctx, const skz_image_t* src, const skz_image_info_t* dst_info, skz_irect_t src_rect, int rescale_gamma, int rescale_mode, void* cb_ctx, skz_async_read_pixels_fn cb);
void skz_graphite_context_async_rescale_and_read_pixels_yuv420_surface(skz_graphite_context_t* ctx, const skz_surface_t* src, int yuv_color_space, skz_color_space_t* dst_cs, skz_irect_t src_rect, skz_isize_t dst_size, int rescale_gamma, int rescale_mode, void* cb_ctx, skz_async_read_pixels_fn cb);

void skz_graphite_recorder_destroy(skz_graphite_recorder_t* rec);
skz_graphite_recording_t* skz_graphite_recorder_snap(skz_graphite_recorder_t* rec);
int32_t skz_graphite_recorder_max_texture_size(const skz_graphite_recorder_t* rec);
skz_canvas_t* skz_graphite_recorder_make_deferred_canvas(skz_graphite_recorder_t* rec, const skz_image_info_t* info, const skz_graphite_texture_info_t* tex_info);
skz_graphite_backend_texture_t* skz_graphite_recorder_create_backend_texture(skz_graphite_recorder_t* rec, int32_t width, int32_t height, const skz_graphite_texture_info_t* tex_info);
bool skz_graphite_recorder_update_backend_texture(skz_graphite_recorder_t* rec, const skz_graphite_backend_texture_t* tex, const skz_image_info_t* info, const void* pixels, size_t row_bytes);
void skz_graphite_recorder_delete_backend_texture(skz_graphite_recorder_t* rec, const skz_graphite_backend_texture_t* tex);
void skz_graphite_recorder_free_gpu_resources(skz_graphite_recorder_t* rec);
void skz_graphite_recorder_perform_deferred_cleanup(skz_graphite_recorder_t* rec, int64_t ms_not_used);
size_t skz_graphite_recorder_current_budgeted_bytes(const skz_graphite_recorder_t* rec);
size_t skz_graphite_recorder_current_purgeable_bytes(const skz_graphite_recorder_t* rec);
size_t skz_graphite_recorder_max_budgeted_bytes(const skz_graphite_recorder_t* rec);
void skz_graphite_recorder_set_max_budgeted_bytes(skz_graphite_recorder_t* rec, size_t max_bytes);

void skz_graphite_recording_destroy(skz_graphite_recording_t* recording);

skz_graphite_texture_info_t* skz_graphite_texture_info_make_metal(uint8_t sample_count, bool mipmapped, uint32_t mtl_pixel_format, uint32_t mtl_usage, uint32_t mtl_storage_mode, bool framebuffer_only);
skz_graphite_texture_info_t* skz_graphite_texture_info_from_mtl_texture(void* mtl_texture);
void skz_graphite_texture_info_destroy(skz_graphite_texture_info_t* info);
bool skz_graphite_texture_info_is_valid(const skz_graphite_texture_info_t* info);
uint8_t skz_graphite_texture_info_sample_count(const skz_graphite_texture_info_t* info);
bool skz_graphite_texture_info_is_mipmapped(const skz_graphite_texture_info_t* info);
skz_data_t* skz_graphite_texture_info_to_string(const skz_graphite_texture_info_t* info);

skz_graphite_backend_texture_t* skz_graphite_backend_texture_make_metal(int32_t width, int32_t height, void* mtl_texture);
void* skz_graphite_backend_texture_get_mtl_texture(const skz_graphite_backend_texture_t* tex);
void skz_graphite_backend_texture_destroy(skz_graphite_backend_texture_t* tex);
bool skz_graphite_backend_texture_is_valid(const skz_graphite_backend_texture_t* tex);
int32_t skz_graphite_backend_texture_width(const skz_graphite_backend_texture_t* tex);
int32_t skz_graphite_backend_texture_height(const skz_graphite_backend_texture_t* tex);
skz_graphite_texture_info_t* skz_graphite_backend_texture_get_info(const skz_graphite_backend_texture_t* tex);

skz_surface_t* skz_graphite_surface_make_render_target(skz_graphite_recorder_t* rec, const skz_image_info_t* info, bool mipmapped, const skz_surface_props_t* props, const char* label);
skz_surface_t* skz_graphite_surface_wrap_backend_texture(skz_graphite_recorder_t* rec, const skz_graphite_backend_texture_t* tex, skz_color_space_t* cs, const skz_surface_props_t* props, const char* label);
skz_surface_t* skz_graphite_surface_wrap_ca_metal_layer(skz_graphite_recorder_t* rec, void* ca_metal_layer, skz_color_space_t* cs, const skz_surface_props_t* props, const char* label, void** out_drawable);
skz_image_t* skz_graphite_surface_as_image(const skz_surface_t* surface);
skz_image_t* skz_graphite_surface_as_image_copy(const skz_surface_t* surface, const skz_irect_t* subset, bool mipmapped);

skz_image_t* skz_graphite_image_wrap_texture(skz_graphite_recorder_t* rec, const skz_graphite_backend_texture_t* tex, int alpha_type, skz_color_space_t* cs, int origin, bool generate_mipmaps, const char* label);
skz_image_t* skz_graphite_image_texture_from_image(skz_graphite_recorder_t* rec, const skz_image_t* img, bool mipmapped);
skz_image_t* skz_graphite_image_subset_texture_from(skz_graphite_recorder_t* rec, const skz_image_t* img, const skz_irect_t* subset, bool mipmapped);
skz_image_t* skz_graphite_image_texture_from_yuva_pixmaps(skz_graphite_recorder_t* rec, const skz_yuva_info_t* yuva_info, const skz_yuva_plane_t* planes, size_t plane_count, bool mipmapped, bool limit_to_max_tex, skz_color_space_t* dst_cs, const char* label);
skz_image_t* skz_graphite_image_make_with_filter(skz_graphite_recorder_t* rec, skz_image_t* src, const skz_image_filter_t* filter, skz_irect_t subset, skz_irect_t clip_bounds, skz_irect_t* out_subset, skz_ipoint_t* out_offset);

void skz_graphite_precompile_context_destroy(skz_graphite_precompile_context_t* pctx);
bool skz_graphite_precompile_context_precompile_key(skz_graphite_precompile_context_t* pctx, skz_data_t* serialized_key);
skz_data_t* skz_graphite_precompile_context_get_pipeline_label(skz_graphite_precompile_context_t* pctx, skz_data_t* serialized_key, uint32_t* out_hash);
void skz_graphite_precompile_context_purge_not_used(skz_graphite_precompile_context_t* pctx, int64_t ms_not_used);
void skz_graphite_precompile_default_paints(skz_graphite_precompile_context_t* pctx, uint16_t draw_type_flags, const skz_graphite_render_pass_props_t* props, size_t props_count, const int* blend_modes, size_t blend_mode_count, bool dither);
void skz_graphite_context_sync_pipeline_data(skz_graphite_context_t* ctx, size_t max_size);

skz_graphite_backend_semaphore_t* skz_graphite_backend_semaphore_make_metal(void* mtl_event, uint64_t value);
skz_graphite_backend_semaphore_t* skz_graphite_backend_semaphore_make_vulkan(void* vk_semaphore);
void skz_graphite_backend_semaphore_destroy(skz_graphite_backend_semaphore_t* sem);
bool skz_graphite_backend_semaphore_is_valid(const skz_graphite_backend_semaphore_t* sem);

skz_graphite_texture_info_t* skz_graphite_texture_info_make_vulkan(uint32_t sample_count, bool mipmapped, uint32_t vk_flags, uint32_t vk_format, uint32_t vk_tiling, uint32_t vk_usage, uint32_t vk_sharing_mode, uint32_t vk_aspect_mask);
skz_graphite_backend_texture_t* skz_graphite_backend_texture_make_vulkan(int32_t width, int32_t height, const skz_graphite_texture_info_t* tex_info, uint32_t vk_image_layout, uint32_t queue_family_index, uint64_t vk_image);

skz_image_t* skz_graphite_image_promise_texture_from(skz_graphite_recorder_t* rec, int32_t width, int32_t height, const skz_graphite_texture_info_t* tex_info, int color_type, int alpha_type, skz_color_space_t* cs, int origin, bool is_volatile, skz_graphite_promise_fulfill_fn fulfill_fn, skz_graphite_promise_release_fn image_release_fn, skz_graphite_promise_release_fn texture_release_fn, void* image_ctx, const char* label);

skz_graphite_paint_options_t* skz_graphite_paint_options_new(void);
void skz_graphite_paint_options_destroy(skz_graphite_paint_options_t* opts);
void skz_graphite_paint_options_set_shaders(skz_graphite_paint_options_t* opts, skz_graphite_precompile_shader_t* const* shaders, size_t count);
void skz_graphite_paint_options_set_color_filters(skz_graphite_paint_options_t* opts, skz_graphite_precompile_color_filter_t* const* filters, size_t count);
void skz_graphite_paint_options_set_image_filters(skz_graphite_paint_options_t* opts, skz_graphite_precompile_image_filter_t* const* filters, size_t count);
void skz_graphite_paint_options_set_blend_modes(skz_graphite_paint_options_t* opts, const int* blend_modes, size_t count);
void skz_graphite_paint_options_set_blenders(skz_graphite_paint_options_t* opts, skz_graphite_precompile_blender_t* const* blenders, size_t count);
void skz_graphite_paint_options_set_dither(skz_graphite_paint_options_t* opts, bool dither);
void skz_graphite_paint_options_set_paint_color_is_opaque(skz_graphite_paint_options_t* opts, bool is_opaque);
void skz_graphite_precompile(skz_graphite_precompile_context_t* pctx, const skz_graphite_paint_options_t* paint_opts, uint16_t draw_type_flags, const skz_graphite_render_pass_props_t* props, size_t props_count);

skz_graphite_precompile_shader_t* skz_graphite_precompile_shader_color(skz_color_space_t* cs);
skz_graphite_precompile_shader_t* skz_graphite_precompile_shader_linear_gradient(uint16_t flags);
skz_graphite_precompile_shader_t* skz_graphite_precompile_shader_radial_gradient(uint16_t flags);
skz_graphite_precompile_shader_t* skz_graphite_precompile_shader_sweep_gradient(uint16_t flags);
skz_graphite_precompile_shader_t* skz_graphite_precompile_shader_two_point_conical_gradient(uint16_t flags);
skz_graphite_precompile_shader_t* skz_graphite_precompile_shader_image(uint16_t flags);
skz_graphite_precompile_shader_t* skz_graphite_precompile_shader_yuv_image(uint16_t flags);
skz_graphite_precompile_shader_t* skz_graphite_precompile_shader_fractal_noise(void);
skz_graphite_precompile_shader_t* skz_graphite_precompile_shader_turbulence(void);
skz_graphite_precompile_shader_t* skz_graphite_precompile_shader_local_matrix(const skz_graphite_precompile_shader_t* shader, bool is_perspective);
void skz_graphite_precompile_shader_unref(skz_graphite_precompile_shader_t* shader);

skz_graphite_precompile_color_filter_t* skz_graphite_precompile_color_filter_blend(const int* blend_modes, size_t count);
skz_graphite_precompile_color_filter_t* skz_graphite_precompile_color_filter_matrix(bool clamp);
skz_graphite_precompile_color_filter_t* skz_graphite_precompile_color_filter_hsla_matrix(void);
skz_graphite_precompile_color_filter_t* skz_graphite_precompile_color_filter_linear_to_srgb(void);
skz_graphite_precompile_color_filter_t* skz_graphite_precompile_color_filter_srgb_to_linear(void);
skz_graphite_precompile_color_filter_t* skz_graphite_precompile_color_filter_table(void);
skz_graphite_precompile_color_filter_t* skz_graphite_precompile_color_filter_lighting(void);
skz_graphite_precompile_color_filter_t* skz_graphite_precompile_color_filter_luma(void);
void skz_graphite_precompile_color_filter_unref(skz_graphite_precompile_color_filter_t* cf);

skz_graphite_precompile_image_filter_t* skz_graphite_precompile_image_filter_blur(skz_graphite_precompile_image_filter_t* input);
skz_graphite_precompile_image_filter_t* skz_graphite_precompile_image_filter_color_filter(skz_graphite_precompile_color_filter_t* cf, skz_graphite_precompile_image_filter_t* input);
skz_graphite_precompile_image_filter_t* skz_graphite_precompile_image_filter_blend(int blend_mode, skz_graphite_precompile_image_filter_t* bg, skz_graphite_precompile_image_filter_t* fg);
skz_graphite_precompile_image_filter_t* skz_graphite_precompile_image_filter_lighting(skz_graphite_precompile_image_filter_t* input);
skz_graphite_precompile_image_filter_t* skz_graphite_precompile_image_filter_morphology(skz_graphite_precompile_image_filter_t* input);
skz_graphite_precompile_image_filter_t* skz_graphite_precompile_image_filter_matrix_convolution(skz_graphite_precompile_image_filter_t* input);
void skz_graphite_precompile_image_filter_unref(skz_graphite_precompile_image_filter_t* f);

skz_graphite_precompile_blender_t* skz_graphite_precompile_blender_mode(int blend_mode);
skz_graphite_precompile_blender_t* skz_graphite_precompile_blender_arithmetic(void);
void skz_graphite_precompile_blender_unref(skz_graphite_precompile_blender_t* b);

// Phase 5: Ganesh Options, Vulkan BackendTexture, SkMesh, Picture Procs, Surface.makeSurface, Image ColorSpace, HDR Gainmap
skz_direct_context_t* skz_gpu_direct_context_make_metal_default_ex(const skz_gpu_context_options_t* opts);
skz_direct_context_t* skz_gpu_direct_context_make_metal_ex(void* mtl_device, void* mtl_queue, const skz_gpu_context_options_t* opts);
skz_direct_context_t* skz_gpu_direct_context_make_gl_assembled_ex(void* ctx, skz_gl_get_proc_fn get_proc, bool gles, const skz_gpu_context_options_t* opts);
skz_direct_context_t* skz_gpu_direct_context_make_vulkan_ex(void* vk_instance, void* vk_physical_device, void* vk_device, void* vk_queue, uint32_t graphics_queue_index, uint32_t max_api_version, void* get_proc_ctx, skz_vk_get_proc_fn get_proc, const skz_gpu_context_options_t* opts);
skz_backend_texture_t* skz_gpu_backend_texture_make_vulkan(int32_t width, int32_t height, uint64_t vk_image, uint32_t vk_image_tiling, uint32_t vk_image_layout, uint32_t vk_format, uint32_t vk_usage_flags, uint32_t sample_count, uint32_t level_count, uint32_t queue_family_index);

skz_surface_t* skz_surface_make_surface(skz_surface_t* surface, const skz_image_info_t* info);
skz_image_t* skz_image_make_color_space(const skz_image_t* img, skz_graphite_recorder_t* graphite_rec, skz_color_space_t* target_cs, bool mipmapped);
skz_image_t* skz_image_make_color_type_and_color_space(const skz_image_t* img, skz_graphite_recorder_t* graphite_rec, int target_color_type, skz_color_space_t* target_cs, bool mipmapped);
skz_image_t* skz_image_reinterpret_color_space(const skz_image_t* img, skz_color_space_t* new_cs);

skz_data_t* skz_picture_serialize_with_images(const skz_picture_t* pic, bool encode_images_png);
skz_picture_t* skz_picture_deserialize_ex(const void* data, size_t len, bool allow_sksl, bool decode_images);

skz_mesh_spec_t* skz_mesh_spec_make(const skz_mesh_attribute_t* attrs, size_t attr_count, size_t vertex_stride, const skz_mesh_varying_t* varyings, size_t varying_count, const uint8_t* vs, size_t vs_len, const uint8_t* fs, size_t fs_len, skz_color_space_t* cs, int alpha_type, skz_data_t** out_error);
size_t skz_mesh_spec_stride(const skz_mesh_spec_t* spec);
size_t skz_mesh_spec_uniform_size(const skz_mesh_spec_t* spec);
void skz_mesh_spec_ref(skz_mesh_spec_t* spec);
void skz_mesh_spec_unref(skz_mesh_spec_t* spec);
skz_mesh_vertex_buffer_t* skz_mesh_make_vertex_buffer(const void* data, size_t size);
size_t skz_mesh_vertex_buffer_size(const skz_mesh_vertex_buffer_t* vb);
void skz_mesh_vertex_buffer_ref(skz_mesh_vertex_buffer_t* vb);
void skz_mesh_vertex_buffer_unref(skz_mesh_vertex_buffer_t* vb);
skz_mesh_index_buffer_t* skz_mesh_make_index_buffer(const void* data, size_t size);
size_t skz_mesh_index_buffer_size(const skz_mesh_index_buffer_t* ib);
void skz_mesh_index_buffer_ref(skz_mesh_index_buffer_t* ib);
void skz_mesh_index_buffer_unref(skz_mesh_index_buffer_t* ib);
skz_mesh_t* skz_mesh_make(skz_mesh_spec_t* spec, int mode, skz_mesh_vertex_buffer_t* vb, size_t vertex_count, size_t vertex_offset, const skz_data_t* uniforms, const skz_runtime_child_t* children, size_t child_count, skz_rect_t bounds, skz_data_t** out_error);
skz_mesh_t* skz_mesh_make_indexed(skz_mesh_spec_t* spec, int mode, skz_mesh_vertex_buffer_t* vb, size_t vertex_count, size_t vertex_offset, skz_mesh_index_buffer_t* ib, size_t index_count, size_t index_offset, const skz_data_t* uniforms, const skz_runtime_child_t* children, size_t child_count, skz_rect_t bounds, skz_data_t** out_error);
bool skz_mesh_is_valid(const skz_mesh_t* mesh);
skz_rect_t skz_mesh_bounds(const skz_mesh_t* mesh);
void skz_mesh_destroy(skz_mesh_t* mesh);
void skz_canvas_draw_mesh(skz_canvas_t* canvas, const skz_mesh_t* mesh, skz_blender_t* blender, const skz_paint_t* paint);

skz_data_t* skz_gainmap_info_serialize(const skz_gainmap_info_t* info);
bool skz_gainmap_info_parse(const void* data, size_t len, skz_gainmap_info_t* out_info);
bool skz_gainmap_info_is_ultrahdr_v1_compatible(const skz_gainmap_info_t* info);
skz_shader_t* skz_shader_make_gainmap(const skz_image_t* base_img, skz_rect_t base_rect, const skz_sampling_options_t* base_sampling, const skz_image_t* gainmap_img, skz_rect_t gainmap_rect, const skz_sampling_options_t* gainmap_sampling, const skz_gainmap_info_t* info, skz_rect_t dst_rect, float dst_hdr_ratio, skz_color_space_t* dst_cs);

#ifdef __cplusplus
}
#endif

#endif // SKIA_ZIG_C_H
