//! Exact C ABI declarations matching `csrc/include/skia_c.h`.
//! Zero dependency on `translate-c`; struct layouts are verified at compile time
//! via C++ `static_assert` in `csrc/sk_internal.h` and Zig `comptime` tests.

const math = @import("math.zig");
const color = @import("color.zig");

pub const SkzIPoint = math.IPoint;
pub const SkzPoint = math.Point;
pub const SkzPoint3 = math.Point3;
pub const SkzISize = math.ISize;
pub const SkzSize = math.Size;
pub const SkzIRect = math.IRect;
pub const SkzRect = math.Rect;
pub const SkzRRect = math.RRect;
pub const SkzMatrix = math.Matrix;
pub const SkzM44 = math.M44;
pub const SkzRSXform = math.RSXform;
pub const SkzColor4f = color.Color4f;

pub const SkzAbiVersion = extern struct {
    major: u32,
    minor: u32,
};

pub const SkzImageInfo = extern struct {
    width: i32,
    height: i32,
    color_type: c_int,
    alpha_type: c_int,
    color_space: ?*SkzColorSpace = null,
};

pub const SkzSamplingOptions = extern struct {
    max_aniso: i32 = 0,
    use_cubic: bool = false,
    cubic_b: f32 = 0,
    cubic_c: f32 = 0,
    filter: c_int = 0,
    mipmap: c_int = 0,
};

pub const SkzSurfaceProps = extern struct {
    flags: u32 = 0,
    pixel_geometry: c_int = 0,
};

pub const SkzFontStyle = extern struct {
    weight: i32 = 400,
    width: i32 = 5,
    slant: c_int = 0,
};

pub const SkzFontMetrics = extern struct {
    flags: u32 = 0,
    top: f32 = 0,
    ascent: f32 = 0,
    descent: f32 = 0,
    bottom: f32 = 0,
    leading: f32 = 0,
    avg_char_width: f32 = 0,
    max_char_width: f32 = 0,
    x_min: f32 = 0,
    x_max: f32 = 0,
    x_height: f32 = 0,
    cap_height: f32 = 0,
    underline_thickness: f32 = 0,
    underline_position: f32 = 0,
    strikeout_thickness: f32 = 0,
    strikeout_position: f32 = 0,
};

pub const SkzPdfDateTime = extern struct {
    time_zone_minutes: i16 = 0,
    year: u16 = 0,
    month: u8 = 0,
    day_of_week: u8 = 0,
    day: u8 = 0,
    hour: u8 = 0,
    minute: u8 = 0,
    second: u8 = 0,
};

pub const SkzPdfMetadata = extern struct {
    title: ?[*:0]const u8 = null,
    author: ?[*:0]const u8 = null,
    subject: ?[*:0]const u8 = null,
    keywords: ?[*:0]const u8 = null,
    creator: ?[*:0]const u8 = null,
    producer: ?[*:0]const u8 = null,
    lang: ?[*:0]const u8 = null,
    creation: SkzPdfDateTime = .{},
    modified: SkzPdfDateTime = .{},
    raster_dpi: f32 = 72.0,
    pdfa: bool = false,
    encoding_quality: i32 = 101,
    compression_level: c_int = -1,
    structure_tree_root: ?*SkzPdfStructureElement = null,
    outline: c_int = 0,
};

pub const SkzTextBox = extern struct {
    rect: SkzRect,
    direction: c_int,
};

pub const SkzPositionWithAffinity = extern struct {
    position: i32,
    affinity: c_int,
};

pub const SkzTextRange = extern struct {
    start: usize,
    end: usize,
};

pub const SkzHighContrastConfig = extern struct {
    grayscale: bool = false,
    invert_style: c_int = 0,
    contrast: f32 = 0.0,
};

pub const SkzTransferFn = extern struct {
    g: f32,
    a: f32,
    b: f32,
    c: f32,
    d: f32,
    e: f32,
    f: f32,
};

pub const SkzPathIterRec = extern struct {
    pts: [4]SkzPoint = @splat(SkzPoint.zero),
    conic_weight: f32 = 0,
    verb: c_int = 0,
    point_count: u8 = 0,
};

pub const SkzGradientInterpolation = extern struct {
    in_premul: bool = false,
    color_space: u8 = 0,
    hue_method: u8 = 0,
};

pub const SkzRuntimeUniformInfo = extern struct {
    name: [*]const u8 = undefined,
    name_len: usize = 0,
    offset: usize = 0,
    type: c_int = 0,
    count: i32 = 0,
    flags: u32 = 0,
};

pub const SkzRuntimeChildInfo = extern struct {
    name: [*]const u8 = undefined,
    name_len: usize = 0,
    type: c_int = 0,
    index: i32 = 0,
};

pub const SkzCodecFrameInfo = extern struct {
    required_frame: i32 = -1,
    duration_ms: i32 = 0,
    fully_received: bool = false,
    alpha_type: c_int = 0,
    has_alpha_within_bounds: bool = false,
    disposal_method: c_int = 0,
    blend: c_int = 0,
    frame_rect: SkzIRect = SkzIRect.empty,
};

pub const SkzEncoderFrame = extern struct {
    info: SkzImageInfo,
    pixels: *const anyopaque,
    row_bytes: usize,
    duration_ms: i32,
};

pub const SkzVariationCoordinate = extern struct {
    axis: u32,
    value: f32,
};

pub const SkzTextBlobRunBuffer = extern struct {
    glyphs: [*]u16,
    pos: ?[*]f32,
    utf8text: ?[*]u8,
    clusters: ?[*]u32,
};

pub const SkzTextShadow = extern struct {
    color: u32 = 0xFF000000,
    offset: SkzPoint = SkzPoint.zero,
    blur_sigma: f64 = 0.0,
};

pub const SkzPlaceholderStyle = extern struct {
    width: f32 = 0,
    height: f32 = 0,
    alignment: c_int = 0,
    baseline: c_int = 0,
    baseline_offset: f32 = 0,
};

pub const SkzStrutStyle = extern struct {
    families: ?[*]const [*:0]const u8 = null,
    family_count: usize = 0,
    font_style: SkzFontStyle = .{},
    font_size: f32 = 14.0,
    height: f32 = 1.0,
    leading: f32 = -1.0,
    enabled: bool = false,
    force_height: bool = false,
    height_override: bool = false,
    half_leading: bool = false,
};

pub const SkzLineMetrics = extern struct {
    start_index: usize = 0,
    end_index: usize = 0,
    end_excluding_whitespace: usize = 0,
    end_including_newline: usize = 0,
    hard_break: bool = false,
    ascent: f64 = 0,
    descent: f64 = 0,
    unscaled_ascent: f64 = 0,
    height: f64 = 0,
    width: f64 = 0,
    left: f64 = 0,
    baseline: f64 = 0,
    line_number: usize = 0,
};

pub const SkzLattice = extern struct {
    x_divs: [*]const i32,
    y_divs: [*]const i32,
    rect_types: ?[*]const u8 = null,
    x_count: i32,
    y_count: i32,
    bounds: ?*const SkzIRect = null,
    colors: ?[*]const u32 = null,
};

pub const SkzRuntimeChild = extern struct {
    kind: c_int = 0,
    ptr: ?*anyopaque = null,
};

pub const SkzVariationAxis = extern struct {
    tag: u32 = 0,
    min: f32 = 0,
    def: f32 = 0,
    max: f32 = 0,
    hidden: bool = false,
};

pub const SkzShaperFeature = extern struct {
    tag: u32,
    value: u32,
    start: usize,
    end: usize,
};

pub const SkzGlyphClusterInfo = extern struct {
    bounds: SkzRect = SkzRect.empty,
    text_range: SkzTextRange = .{ .start = 0, .end = 0 },
    direction: c_int = 1,
};

pub const SkzParagraphVisitorInfo = extern struct {
    origin: SkzPoint,
    advance_x: f32,
    count: i32,
    glyphs: [*]const u16,
    positions: [*]const SkzPoint,
    utf8_starts: [*]const u32,
    flags: u32,
};

pub const SkzParagraphVisitorFn = *const fn (ctx: ?*anyopaque, line_number: i32, info: ?*const SkzParagraphVisitorInfo) callconv(.c) void;
pub const SkzSkottieMarkerFn = *const fn (ctx: ?*anyopaque, name: [*:0]const u8, t0: f32, t1: f32) callconv(.c) void;
pub const SkzGlGetProcFn = *const fn (ctx: ?*anyopaque, name: [*:0]const u8) callconv(.c) ?*anyopaque;
pub const SkzVkGetProcFn = *const fn (ctx: ?*anyopaque, name: [*:0]const u8, instance: ?*anyopaque, device: ?*anyopaque) callconv(.c) ?*anyopaque;
pub const SkzAsyncReadPixelsFn = *const fn (ctx: ?*anyopaque, plane_count: i32, plane_data: ?[*]const ?*const anyopaque, plane_row_bytes: ?[*]const usize) callconv(.c) void;
pub const SkzGraphiteFinishedFn = *const fn (ctx: ?*anyopaque, success: bool) callconv(.c) void;
pub const SkzGraphitePipelineCachingFn = *const fn (ctx: ?*anyopaque, op: c_int, label: [*]const u8, label_len: usize, unique_key_hash: u32, from_precompile: bool, pipeline_data: ?*SkzData) callconv(.c) void;
pub const SkzGraphitePipelineLoadFn = *const fn (ctx: ?*anyopaque) callconv(.c) ?*SkzData;
pub const SkzGraphitePipelineStoreFn = *const fn (ctx: ?*anyopaque, data: [*]const u8, len: usize) callconv(.c) void;
pub const SkzGraphitePromiseFulfillFn = *const fn (ctx: ?*anyopaque, out_texture_release_ctx: *?*anyopaque) callconv(.c) ?*SkzGraphiteBackendTexture;
pub const SkzGraphitePromiseReleaseFn = *const fn (ctx: ?*anyopaque) callconv(.c) void;
pub const SkzGpuCacheLoadFn = *const fn (ctx: ?*anyopaque, key: [*]const u8, key_len: usize) callconv(.c) ?*SkzData;
pub const SkzGpuCacheStoreFn = *const fn (ctx: ?*anyopaque, key: [*]const u8, key_len: usize, data: [*]const u8, data_len: usize) callconv(.c) void;

pub const SkzGpuContextOptions = extern struct {
    executor_threads: i32 = 0,
    glyph_cache_texture_maximum_bytes: usize = 0,
    minimum_staging_buffer_size: usize = 0,
    max_texture_size_override: i32 = 0,
    avoid_stencil_buffers: bool = false,
    allow_path_mask_caching: bool = true,
    shader_cache_strategy: c_int = 2,
    cache_ctx: ?*anyopaque = null,
    cache_load: ?SkzGpuCacheLoadFn = null,
    cache_store: ?SkzGpuCacheStoreFn = null,
};

pub const SkzMeshAttribute = extern struct {
    type: u32,
    offset: usize,
    name: [*:0]const u8,
};

pub const SkzMeshVarying = extern struct {
    type: u32,
    name: [*:0]const u8,
};

pub const SkzGainmapInfo = extern struct {
    gainmap_ratio_min: SkzColor4f = .{ .r = 1, .g = 1, .b = 1, .a = 1 },
    gainmap_ratio_max: SkzColor4f = .{ .r = 2, .g = 2, .b = 2, .a = 1 },
    gainmap_gamma: SkzColor4f = .{ .r = 1, .g = 1, .b = 1, .a = 1 },
    epsilon_sdr: SkzColor4f = .{ .r = 0, .g = 0, .b = 0, .a = 1 },
    epsilon_hdr: SkzColor4f = .{ .r = 0, .g = 0, .b = 0, .a = 1 },
    display_ratio_sdr: f32 = 1.0,
    display_ratio_hdr: f32 = 2.0,
    base_image_type: c_int = 0,
    type: c_int = 0,
    gainmap_math_color_space: ?*SkzColorSpace = null,
};

pub const SkzGraphiteContextOptions = extern struct {
    internal_multisample_count: u8 = 0,
    gpu_budget_bytes: usize = 0,
    require_ordered_recordings: bool = false,
    disable_driver_correctness_workarounds: bool = false,
    set_backend_labels: bool = false,
    avoid_depth_mode: bool = false,
    executor_threads: i32 = 0,
    pipeline_callback_ctx: ?*anyopaque = null,
    pipeline_callback: ?SkzGraphitePipelineCachingFn = null,
    persistent_storage_ctx: ?*anyopaque = null,
    persistent_storage_load: ?SkzGraphitePipelineLoadFn = null,
    persistent_storage_store: ?SkzGraphitePipelineStoreFn = null,
};

pub const SkzGraphiteRecorderOptions = extern struct {
    gpu_budget_bytes: usize = 0,
    require_ordered_recordings: i8 = -1,
};

pub const SkzGraphiteInsertRecordingInfo = extern struct {
    recording: *SkzGraphiteRecording,
    target_surface: ?*SkzSurface = null,
    target_translation: SkzIPoint = .{ .x = 0, .y = 0 },
    target_clip: SkzIRect = SkzIRect.empty,
    wait_semaphores: ?[*]const *const SkzGraphiteBackendSemaphore = null,
    wait_semaphore_count: usize = 0,
    signal_semaphores: ?[*]const *const SkzGraphiteBackendSemaphore = null,
    signal_semaphore_count: usize = 0,
    finished_ctx: ?*anyopaque = null,
    finished_proc: ?SkzGraphiteFinishedFn = null,
};

pub const SkzGraphiteRenderPassProps = extern struct {
    depth_stencil_flags: c_int = 0,
    color_type: c_int = 4,
    color_space: ?*SkzColorSpace = null,
    requires_msaa: bool = false,
};

pub const SkzYuvaInfo = extern struct {
    width: i32,
    height: i32,
    plane_config: c_int,
    subsampling: c_int,
    yuv_color_space: c_int,
    origin: c_int = 1,
};

pub const SkzYuvaPlane = extern struct {
    info: SkzImageInfo,
    pixels: *const anyopaque,
    row_bytes: usize,
};

// Opaque handle types
pub const SkzColorSpace = opaque {};
pub const SkzData = opaque {};
pub const SkzMemoryStream = opaque {};
pub const SkzDynamicWStream = opaque {};
pub const SkzPaint = opaque {};
pub const SkzPath = opaque {};
pub const SkzPathBuilder = opaque {};
pub const SkzPathMeasure = opaque {};
pub const SkzPathIter = opaque {};
pub const SkzContourMeasureIter = opaque {};
pub const SkzContourMeasure = opaque {};
pub const SkzOpBuilder = opaque {};
pub const SkzSurface = opaque {};
pub const SkzCanvas = opaque {};
pub const SkzOwnedCanvas = opaque {};
pub const SkzRegion = opaque {};
pub const SkzImage = opaque {};
pub const SkzBitmap = opaque {};
pub const SkzCodec = opaque {};
pub const SkzShader = opaque {};
pub const SkzColorFilter = opaque {};
pub const SkzMaskFilter = opaque {};
pub const SkzImageFilter = opaque {};
pub const SkzPathEffect = opaque {};
pub const SkzBlender = opaque {};
pub const SkzRuntimeEffect = opaque {};
pub const SkzPicture = opaque {};
pub const SkzPictureRecorder = opaque {};
pub const SkzVertices = opaque {};
pub const SkzFontMgr = opaque {};
pub const SkzFontStyleSet = opaque {};
pub const SkzTypeface = opaque {};
pub const SkzFont = opaque {};
pub const SkzTextBlob = opaque {};
pub const SkzTextBlobBuilder = opaque {};
pub const SkzFontCollection = opaque {};
pub const SkzTypefaceFontProvider = opaque {};
pub const SkzParagraphStyle = opaque {};
pub const SkzTextStyle = opaque {};
pub const SkzParagraphBuilder = opaque {};
pub const SkzParagraph = opaque {};
pub const SkzDocument = opaque {};
pub const SkzPdfStructureElement = opaque {};
pub const SkzResourceProvider = opaque {};
pub const SkzSvgDom = opaque {};
pub const SkzSvgCanvas = opaque {};
pub const SkzSkottieAnimation = opaque {};
pub const SkzSkottieSlotManager = opaque {};
pub const SkzDirectContext = opaque {};
pub const SkzBackendTexture = opaque {};
pub const SkzGraphiteContext = opaque {};
pub const SkzGraphiteRecorder = opaque {};
pub const SkzGraphiteRecording = opaque {};
pub const SkzGraphiteTextureInfo = opaque {};
pub const SkzGraphiteBackendTexture = opaque {};
pub const SkzGraphiteBackendSemaphore = opaque {};
pub const SkzGraphitePrecompileContext = opaque {};
pub const SkzGraphitePaintOptions = opaque {};
pub const SkzGraphitePrecompileShader = opaque {};
pub const SkzGraphitePrecompileColorFilter = opaque {};
pub const SkzGraphitePrecompileImageFilter = opaque {};
pub const SkzGraphitePrecompileBlender = opaque {};
pub const SkzMeshSpec = opaque {};
pub const SkzMeshVertexBuffer = opaque {};
pub const SkzMeshIndexBuffer = opaque {};
pub const SkzMesh = opaque {};

// ============================================================================
// Version & Feature Flags
// ============================================================================
pub extern fn skz_get_abi_version() SkzAbiVersion;
pub extern fn skz_get_feature_flags() u32;

// ============================================================================
// Graphics Global Cache Control
// ============================================================================
pub extern fn skz_graphics_init() void;
pub extern fn skz_graphics_get_font_cache_limit() usize;
pub extern fn skz_graphics_set_font_cache_limit(bytes: usize) usize;
pub extern fn skz_graphics_get_font_cache_used() usize;
pub extern fn skz_graphics_purge_font_cache() void;
pub extern fn skz_graphics_get_resource_cache_total_byte_limit() usize;
pub extern fn skz_graphics_set_resource_cache_total_byte_limit(new_limit: usize) usize;
pub extern fn skz_graphics_get_resource_cache_total_bytes_used() usize;
pub extern fn skz_graphics_purge_resource_cache() void;
pub extern fn skz_graphics_purge_all_caches() void;

// ============================================================================
// ColorSpace
// ============================================================================
pub extern fn skz_color_space_make_srgb() *SkzColorSpace;
pub extern fn skz_color_space_make_srgb_linear() *SkzColorSpace;
pub extern fn skz_color_space_make_display_p3() *SkzColorSpace;
pub extern fn skz_color_space_make_rec2020() *SkzColorSpace;
pub extern fn skz_color_space_make_rgb(transfer_fn: *const SkzTransferFn, gamut_3x3: *const [9]f32) ?*SkzColorSpace;
pub extern fn skz_color_space_make_icc(data: *const anyopaque, len: usize) ?*SkzColorSpace;
pub extern fn skz_color_space_make_linear_gamma(cs: *const SkzColorSpace) *SkzColorSpace;
pub extern fn skz_color_space_make_srgb_gamma(cs: *const SkzColorSpace) *SkzColorSpace;
pub extern fn skz_color_space_is_srgb(cs: *const SkzColorSpace) bool;
pub extern fn skz_color_space_gamma_close_to_srgb(cs: *const SkzColorSpace) bool;
pub extern fn skz_color_space_gamma_is_linear(cs: *const SkzColorSpace) bool;
pub extern fn skz_color_space_equals(a: ?*const SkzColorSpace, b: ?*const SkzColorSpace) bool;
pub extern fn skz_color_space_ref(cs: *SkzColorSpace) void;
pub extern fn skz_color_space_unref(cs: *SkzColorSpace) void;

// ============================================================================
// Data & Streams
// ============================================================================
pub extern fn skz_data_new_empty() *SkzData;
pub extern fn skz_data_new_with_copy(data: ?*const anyopaque, len: usize) ?*SkzData;
pub extern fn skz_data_new_from_file(path: [*:0]const u8) ?*SkzData;
pub extern fn skz_data_size(data: *const SkzData) usize;
pub extern fn skz_data_bytes(data: *const SkzData) ?[*]const u8;
pub extern fn skz_data_ref(data: *SkzData) void;
pub extern fn skz_data_unref(data: *SkzData) void;

pub extern fn skz_memory_stream_new_with_copy(data: ?*const anyopaque, len: usize) ?*SkzMemoryStream;
pub extern fn skz_memory_stream_new_from_data(data: *SkzData) ?*SkzMemoryStream;
pub extern fn skz_memory_stream_destroy(stream: *SkzMemoryStream) void;
pub extern fn skz_memory_stream_get_length(stream: *const SkzMemoryStream) usize;
pub extern fn skz_memory_stream_get_position(stream: *const SkzMemoryStream) usize;
pub extern fn skz_memory_stream_read(stream: *SkzMemoryStream, buf: ?*anyopaque, size: usize) usize;
pub extern fn skz_memory_stream_rewind(stream: *SkzMemoryStream) bool;

pub extern fn skz_dynamic_wstream_new() *SkzDynamicWStream;
pub extern fn skz_dynamic_wstream_destroy(stream: *SkzDynamicWStream) void;
pub extern fn skz_dynamic_wstream_write(stream: *SkzDynamicWStream, data: ?*const anyopaque, len: usize) bool;
pub extern fn skz_dynamic_wstream_bytes_written(stream: *const SkzDynamicWStream) usize;
pub extern fn skz_dynamic_wstream_detach_as_data(stream: *SkzDynamicWStream) *SkzData;
pub extern fn skz_dynamic_wstream_copy_to(stream: *const SkzDynamicWStream, dst: *anyopaque) void;
pub extern fn skz_dynamic_wstream_reset(stream: *SkzDynamicWStream) void;

// ============================================================================
// Paint
// ============================================================================
pub extern fn skz_paint_new() *SkzPaint;
pub extern fn skz_paint_clone(paint: *const SkzPaint) *SkzPaint;
pub extern fn skz_paint_destroy(paint: *SkzPaint) void;
pub extern fn skz_paint_reset(paint: *SkzPaint) void;
pub extern fn skz_paint_is_anti_alias(paint: *const SkzPaint) bool;
pub extern fn skz_paint_set_anti_alias(paint: *SkzPaint, aa: bool) void;
pub extern fn skz_paint_is_dither(paint: *const SkzPaint) bool;
pub extern fn skz_paint_set_dither(paint: *SkzPaint, dither: bool) void;
pub extern fn skz_paint_get_style(paint: *const SkzPaint) c_int;
pub extern fn skz_paint_set_style(paint: *SkzPaint, style: c_int) void;
pub extern fn skz_paint_get_color(paint: *const SkzPaint) u32;
pub extern fn skz_paint_set_color(paint: *SkzPaint, color: u32) void;
pub extern fn skz_paint_get_color4f(paint: *const SkzPaint) SkzColor4f;
pub extern fn skz_paint_set_color4f(paint: *SkzPaint, color: SkzColor4f, cs: ?*SkzColorSpace) void;
pub extern fn skz_paint_get_alphaf(paint: *const SkzPaint) f32;
pub extern fn skz_paint_set_alphaf(paint: *SkzPaint, alpha: f32) void;
pub extern fn skz_paint_get_stroke_width(paint: *const SkzPaint) f32;
pub extern fn skz_paint_set_stroke_width(paint: *SkzPaint, width: f32) void;
pub extern fn skz_paint_get_stroke_miter(paint: *const SkzPaint) f32;
pub extern fn skz_paint_set_stroke_miter(paint: *SkzPaint, miter: f32) void;
pub extern fn skz_paint_get_stroke_cap(paint: *const SkzPaint) c_int;
pub extern fn skz_paint_set_stroke_cap(paint: *SkzPaint, cap: c_int) void;
pub extern fn skz_paint_get_stroke_join(paint: *const SkzPaint) c_int;
pub extern fn skz_paint_set_stroke_join(paint: *SkzPaint, join: c_int) void;
pub extern fn skz_paint_get_blend_mode(paint: *const SkzPaint) c_int;
pub extern fn skz_paint_set_blend_mode(paint: *SkzPaint, mode: c_int) void;
pub extern fn skz_paint_set_shader(paint: *SkzPaint, shader: ?*SkzShader) void;
pub extern fn skz_paint_set_color_filter(paint: *SkzPaint, filter: ?*SkzColorFilter) void;
pub extern fn skz_paint_set_mask_filter(paint: *SkzPaint, filter: ?*SkzMaskFilter) void;
pub extern fn skz_paint_set_image_filter(paint: *SkzPaint, filter: ?*SkzImageFilter) void;
pub extern fn skz_paint_set_path_effect(paint: *SkzPaint, effect: ?*SkzPathEffect) void;
pub extern fn skz_paint_set_blender(paint: *SkzPaint, blender: ?*SkzBlender) void;
pub extern fn skz_paint_get_fill_path(paint: *const SkzPaint, src: *const SkzPath) ?*SkzPath;

// ============================================================================
// Path, PathBuilder, PathMeasure, PathOps
// ============================================================================
pub extern fn skz_path_builder_new() *SkzPathBuilder;
pub extern fn skz_path_builder_destroy(b: *SkzPathBuilder) void;
pub extern fn skz_path_builder_reset(b: *SkzPathBuilder) void;
pub extern fn skz_path_builder_set_fill_type(b: *SkzPathBuilder, fill_type: c_int) void;
pub extern fn skz_path_builder_move_to(b: *SkzPathBuilder, x: f32, y: f32) void;
pub extern fn skz_path_builder_rmove_to(b: *SkzPathBuilder, dx: f32, dy: f32) void;
pub extern fn skz_path_builder_line_to(b: *SkzPathBuilder, x: f32, y: f32) void;
pub extern fn skz_path_builder_rline_to(b: *SkzPathBuilder, dx: f32, dy: f32) void;
pub extern fn skz_path_builder_quad_to(b: *SkzPathBuilder, x1: f32, y1: f32, x2: f32, y2: f32) void;
pub extern fn skz_path_builder_rquad_to(b: *SkzPathBuilder, dx1: f32, dy1: f32, dx2: f32, dy2: f32) void;
pub extern fn skz_path_builder_conic_to(b: *SkzPathBuilder, x1: f32, y1: f32, x2: f32, y2: f32, w: f32) void;
pub extern fn skz_path_builder_cubic_to(b: *SkzPathBuilder, x1: f32, y1: f32, x2: f32, y2: f32, x3: f32, y3: f32) void;
pub extern fn skz_path_builder_rcubic_to(b: *SkzPathBuilder, dx1: f32, dy1: f32, dx2: f32, dy2: f32, dx3: f32, dy3: f32) void;
pub extern fn skz_path_builder_arc_to_oval(b: *SkzPathBuilder, oval: SkzRect, start_deg: f32, sweep_deg: f32, force_move_to: bool) void;
pub extern fn skz_path_builder_arc_to_rotated(b: *SkzPathBuilder, rx: f32, ry: f32, x_axis_rotate: f32, large_arc: c_int, sweep: c_int, x: f32, y: f32) void;
pub extern fn skz_path_builder_close(b: *SkzPathBuilder) void;
pub extern fn skz_path_builder_add_rect(b: *SkzPathBuilder, rect: SkzRect, dir: c_int) void;
pub extern fn skz_path_builder_add_oval(b: *SkzPathBuilder, oval: SkzRect, dir: c_int) void;
pub extern fn skz_path_builder_add_circle(b: *SkzPathBuilder, x: f32, y: f32, radius: f32, dir: c_int) void;
pub extern fn skz_path_builder_add_rrect(b: *SkzPathBuilder, rrect: *const SkzRRect, dir: c_int) void;
pub extern fn skz_path_builder_add_arc(b: *SkzPathBuilder, oval: SkzRect, start_deg: f32, sweep_deg: f32) void;
pub extern fn skz_path_builder_add_polygon(b: *SkzPathBuilder, pts: [*]const SkzPoint, count: usize, is_closed: bool) void;
pub extern fn skz_path_builder_add_path(b: *SkzPathBuilder, path: *const SkzPath) void;
pub extern fn skz_path_builder_offset(b: *SkzPathBuilder, dx: f32, dy: f32) void;
pub extern fn skz_path_builder_transform(b: *SkzPathBuilder, matrix: *const SkzMatrix) void;
pub extern fn skz_path_builder_snapshot(b: *const SkzPathBuilder) *SkzPath;
pub extern fn skz_path_builder_detach(b: *SkzPathBuilder) *SkzPath;

pub extern fn skz_path_new_empty() *SkzPath;
pub extern fn skz_path_clone(path: *const SkzPath) *SkzPath;
pub extern fn skz_path_destroy(path: *SkzPath) void;
pub extern fn skz_path_from_svg_string(str: [*:0]const u8) ?*SkzPath;
pub extern fn skz_path_to_svg_string(path: *const SkzPath) *SkzData;
pub extern fn skz_path_is_empty(path: *const SkzPath) bool;
pub extern fn skz_path_count_points(path: *const SkzPath) i32;
pub extern fn skz_path_count_verbs(path: *const SkzPath) i32;
pub extern fn skz_path_get_fill_type(path: *const SkzPath) c_int;
pub extern fn skz_path_get_bounds(path: *const SkzPath) SkzRect;
pub extern fn skz_path_compute_tight_bounds(path: *const SkzPath) SkzRect;
pub extern fn skz_path_contains(path: *const SkzPath, x: f32, y: f32) bool;
pub extern fn skz_path_make_transform(path: *const SkzPath, matrix: *const SkzMatrix) *SkzPath;
pub extern fn skz_path_make_offset(path: *const SkzPath, dx: f32, dy: f32) *SkzPath;
pub extern fn skz_path_is_convex(path: *const SkzPath) bool;
pub extern fn skz_path_is_finite(path: *const SkzPath) bool;
pub extern fn skz_path_is_rect(path: *const SkzPath, out_rect: ?*SkzRect) bool;
pub extern fn skz_path_is_oval(path: *const SkzPath, out_bounds: ?*SkzRect) bool;
pub extern fn skz_path_is_rrect(path: *const SkzPath, out_rrect: ?*SkzRRect) bool;
pub extern fn skz_path_is_interpolatable(path: *const SkzPath, compare: *const SkzPath) bool;
pub extern fn skz_path_interpolate(path: *const SkzPath, ending: *const SkzPath, weight: f32) ?*SkzPath;
pub extern fn skz_path_serialize(path: *const SkzPath) ?*SkzData;
pub extern fn skz_path_deserialize(data: *const anyopaque, len: usize) ?*SkzPath;
pub extern fn skz_path_iter_new(path: *const SkzPath) *SkzPathIter;
pub extern fn skz_path_iter_destroy(it: *SkzPathIter) void;
pub extern fn skz_path_iter_next(it: *SkzPathIter, out_rec: *SkzPathIterRec) bool;
pub extern fn skz_contour_measure_iter_new(path: *const SkzPath, force_closed: bool, res_scale: f32) *SkzContourMeasureIter;
pub extern fn skz_contour_measure_iter_destroy(it: *SkzContourMeasureIter) void;
pub extern fn skz_contour_measure_iter_next(it: *SkzContourMeasureIter) ?*SkzContourMeasure;
pub extern fn skz_contour_measure_ref(cm: *SkzContourMeasure) void;
pub extern fn skz_contour_measure_unref(cm: *SkzContourMeasure) void;
pub extern fn skz_contour_measure_length(cm: *const SkzContourMeasure) f32;
pub extern fn skz_contour_measure_is_closed(cm: *const SkzContourMeasure) bool;
pub extern fn skz_contour_measure_get_pos_tan(cm: *const SkzContourMeasure, distance: f32, pos: ?*SkzPoint, tan: ?*SkzPoint) bool;
pub extern fn skz_contour_measure_get_matrix(cm: *const SkzContourMeasure, distance: f32, matrix: ?*SkzMatrix, flags: u32) bool;
pub extern fn skz_contour_measure_get_segment(cm: *const SkzContourMeasure, start_d: f32, stop_d: f32, start_with_move_to: bool) ?*SkzPath;
pub extern fn skz_path_op(one: *const SkzPath, two: *const SkzPath, op: c_int) ?*SkzPath;
pub extern fn skz_path_simplify(path: *const SkzPath) ?*SkzPath;
pub extern fn skz_path_as_winding(path: *const SkzPath) ?*SkzPath;
pub extern fn skz_path_fill_with_paint(src: *const SkzPath, paint: *const SkzPaint, cull_rect: ?*const SkzRect, ctm: ?*const SkzMatrix, out_is_fill: ?*bool) *SkzPath;

pub extern fn skz_op_builder_new() *SkzOpBuilder;
pub extern fn skz_op_builder_destroy(b: *SkzOpBuilder) void;
pub extern fn skz_op_builder_add(b: *SkzOpBuilder, path: *const SkzPath, op: c_int) void;
pub extern fn skz_op_builder_resolve(b: *SkzOpBuilder) ?*SkzPath;

pub extern fn skz_path_measure_new(path: *const SkzPath, force_closed: bool, res_scale: f32) *SkzPathMeasure;
pub extern fn skz_path_measure_destroy(m: *SkzPathMeasure) void;
pub extern fn skz_path_measure_get_length(m: *SkzPathMeasure) f32;
pub extern fn skz_path_measure_get_pos_tan(m: *SkzPathMeasure, distance: f32, pos: ?*SkzPoint, tan: ?*SkzPoint) bool;
pub extern fn skz_path_measure_get_segment(m: *SkzPathMeasure, start_d: f32, stop_d: f32, start_with_move_to: bool) ?*SkzPath;
pub extern fn skz_path_measure_is_closed(m: *SkzPathMeasure) bool;
pub extern fn skz_path_measure_next_contour(m: *SkzPathMeasure) bool;

// ============================================================================
// Region
// ============================================================================
pub extern fn skz_region_new() *SkzRegion;
pub extern fn skz_region_destroy(r: *SkzRegion) void;
pub extern fn skz_region_is_empty(r: *const SkzRegion) bool;
pub extern fn skz_region_is_rect(r: *const SkzRegion) bool;
pub extern fn skz_region_is_complex(r: *const SkzRegion) bool;
pub extern fn skz_region_get_bounds(r: *const SkzRegion) SkzIRect;
pub extern fn skz_region_set_empty(r: *SkzRegion) bool;
pub extern fn skz_region_set_rect(r: *SkzRegion, rect: SkzIRect) bool;
pub extern fn skz_region_set_path(r: *SkzRegion, path: *const SkzPath, clip: *const SkzRegion) bool;
pub extern fn skz_region_contains_point(r: *const SkzRegion, x: i32, y: i32) bool;
pub extern fn skz_region_op_rect(r: *SkzRegion, rect: SkzIRect, op: c_int) bool;
pub extern fn skz_region_op_region(r: *SkzRegion, other: *const SkzRegion, op: c_int) bool;
pub extern fn skz_region_get_boundary_path(r: *const SkzRegion) *SkzPath;

// ============================================================================
// Surface & Canvas
// ============================================================================
pub extern fn skz_surface_make_raster(info: *const SkzImageInfo, row_bytes: usize, props: ?*const SkzSurfaceProps) ?*SkzSurface;
pub extern fn skz_surface_make_raster_direct(info: *const SkzImageInfo, pixels: *anyopaque, row_bytes: usize, props: ?*const SkzSurfaceProps) ?*SkzSurface;
pub extern fn skz_surface_make_raster_n32_premul(width: i32, height: i32) ?*SkzSurface;
pub extern fn skz_surface_ref(surface: *SkzSurface) void;
pub extern fn skz_surface_unref(surface: *SkzSurface) void;
pub extern fn skz_surface_width(surface: *const SkzSurface) i32;
pub extern fn skz_surface_height(surface: *const SkzSurface) i32;
pub extern fn skz_surface_get_canvas(surface: *SkzSurface) *SkzCanvas;
pub extern fn skz_surface_make_image_snapshot(surface: *SkzSurface) ?*SkzImage;
pub extern fn skz_surface_make_image_snapshot_bounds(surface: *SkzSurface, bounds: SkzIRect) ?*SkzImage;
pub extern fn skz_surface_read_pixels(surface: *SkzSurface, dst_info: *const SkzImageInfo, dst_pixels: *anyopaque, dst_row_bytes: usize, src_x: i32, src_y: i32) bool;
pub extern fn skz_surface_write_pixels(surface: *SkzSurface, src_info: *const SkzImageInfo, src_pixels: *const anyopaque, src_row_bytes: usize, dst_x: i32, dst_y: i32) void;
pub extern fn skz_surface_async_rescale_and_read_pixels(surface: *SkzSurface, dst_info: *const SkzImageInfo, src_rect: SkzIRect, rescale_gamma: c_int, rescale_mode: c_int, ctx: ?*anyopaque, cb: SkzAsyncReadPixelsFn) void;
pub extern fn skz_surface_async_rescale_and_read_pixels_yuv420(surface: *SkzSurface, yuv_color_space: c_int, dst_cs: ?*SkzColorSpace, src_rect: SkzIRect, dst_size: SkzISize, rescale_gamma: c_int, rescale_mode: c_int, ctx: ?*anyopaque, cb: SkzAsyncReadPixelsFn) void;

pub extern fn skz_canvas_save(canvas: *SkzCanvas) i32;
pub extern fn skz_canvas_save_layer(canvas: *SkzCanvas, bounds: ?*const SkzRect, paint: ?*const SkzPaint) i32;
pub extern fn skz_canvas_save_layer_alpha(canvas: *SkzCanvas, bounds: ?*const SkzRect, alpha: u8) i32;
pub extern fn skz_canvas_save_layer_backdrop(canvas: *SkzCanvas, bounds: ?*const SkzRect, paint: ?*const SkzPaint, backdrop: ?*const SkzImageFilter) i32;
pub extern fn skz_canvas_save_layer_rec(canvas: *SkzCanvas, bounds: ?*const SkzRect, paint: ?*const SkzPaint, backdrop: ?*const SkzImageFilter, flags: u32) i32;
pub extern fn skz_canvas_restore(canvas: *SkzCanvas) void;
pub extern fn skz_canvas_restore_to_count(canvas: *SkzCanvas, count: i32) void;
pub extern fn skz_canvas_get_save_count(canvas: *const SkzCanvas) i32;
pub extern fn skz_canvas_translate(canvas: *SkzCanvas, dx: f32, dy: f32) void;
pub extern fn skz_canvas_scale(canvas: *SkzCanvas, sx: f32, sy: f32) void;
pub extern fn skz_canvas_rotate(canvas: *SkzCanvas, degrees: f32) void;
pub extern fn skz_canvas_rotate_at(canvas: *SkzCanvas, degrees: f32, px: f32, py: f32) void;
pub extern fn skz_canvas_skew(canvas: *SkzCanvas, sx: f32, sy: f32) void;
pub extern fn skz_canvas_concat(canvas: *SkzCanvas, matrix: *const SkzMatrix) void;
pub extern fn skz_canvas_concat_m44(canvas: *SkzCanvas, m44: *const SkzM44) void;
pub extern fn skz_canvas_set_matrix(canvas: *SkzCanvas, matrix: *const SkzMatrix) void;
pub extern fn skz_canvas_reset_matrix(canvas: *SkzCanvas) void;
pub extern fn skz_canvas_get_total_matrix(canvas: *const SkzCanvas) SkzMatrix;
pub extern fn skz_canvas_clip_rect(canvas: *SkzCanvas, rect: SkzRect, op: c_int, aa: bool) void;
pub extern fn skz_canvas_clip_rrect(canvas: *SkzCanvas, rrect: *const SkzRRect, op: c_int, aa: bool) void;
pub extern fn skz_canvas_clip_path(canvas: *SkzCanvas, path: *const SkzPath, op: c_int, aa: bool) void;
pub extern fn skz_canvas_clip_region(canvas: *SkzCanvas, region: *const SkzRegion, op: c_int) void;
pub extern fn skz_canvas_get_local_clip_bounds(canvas: *const SkzCanvas) SkzRect;
pub extern fn skz_canvas_get_device_clip_bounds(canvas: *const SkzCanvas) SkzIRect;
pub extern fn skz_canvas_is_clip_empty(canvas: *const SkzCanvas) bool;
pub extern fn skz_canvas_is_clip_rect(canvas: *const SkzCanvas) bool;
pub extern fn skz_canvas_quick_reject_rect(canvas: *const SkzCanvas, rect: SkzRect) bool;
pub extern fn skz_canvas_quick_reject_path(canvas: *const SkzCanvas, path: *const SkzPath) bool;
pub extern fn skz_canvas_clear(canvas: *SkzCanvas, color: u32) void;
pub extern fn skz_canvas_clear_color4f(canvas: *SkzCanvas, color: SkzColor4f) void;
pub extern fn skz_canvas_draw_color(canvas: *SkzCanvas, color: u32, mode: c_int) void;
pub extern fn skz_canvas_draw_paint(canvas: *SkzCanvas, paint: *const SkzPaint) void;
pub extern fn skz_canvas_draw_point(canvas: *SkzCanvas, x: f32, y: f32, paint: *const SkzPaint) void;
pub extern fn skz_canvas_draw_points(canvas: *SkzCanvas, mode: c_int, count: usize, pts: [*]const SkzPoint, paint: *const SkzPaint) void;
pub extern fn skz_canvas_draw_line(canvas: *SkzCanvas, x0: f32, y0: f32, x1: f32, y1: f32, paint: *const SkzPaint) void;
pub extern fn skz_canvas_draw_rect(canvas: *SkzCanvas, rect: SkzRect, paint: *const SkzPaint) void;
pub extern fn skz_canvas_draw_irect(canvas: *SkzCanvas, rect: SkzIRect, paint: *const SkzPaint) void;
pub extern fn skz_canvas_draw_region(canvas: *SkzCanvas, region: *const SkzRegion, paint: *const SkzPaint) void;
pub extern fn skz_canvas_draw_oval(canvas: *SkzCanvas, oval: SkzRect, paint: *const SkzPaint) void;
pub extern fn skz_canvas_draw_rrect(canvas: *SkzCanvas, rrect: *const SkzRRect, paint: *const SkzPaint) void;
pub extern fn skz_canvas_draw_drrect(canvas: *SkzCanvas, outer: *const SkzRRect, inner: *const SkzRRect, paint: *const SkzPaint) void;
pub extern fn skz_canvas_draw_circle(canvas: *SkzCanvas, cx: f32, cy: f32, radius: f32, paint: *const SkzPaint) void;
pub extern fn skz_canvas_draw_arc(canvas: *SkzCanvas, oval: SkzRect, start_deg: f32, sweep_deg: f32, use_center: bool, paint: *const SkzPaint) void;
pub extern fn skz_canvas_draw_round_rect(canvas: *SkzCanvas, rect: SkzRect, rx: f32, ry: f32, paint: *const SkzPaint) void;
pub extern fn skz_canvas_draw_path(canvas: *SkzCanvas, path: *const SkzPath, paint: *const SkzPaint) void;
pub extern fn skz_canvas_draw_image(canvas: *SkzCanvas, img: *const SkzImage, left: f32, top: f32, sampling: *const SkzSamplingOptions, paint: ?*const SkzPaint) void;
pub extern fn skz_canvas_draw_image_rect(canvas: *SkzCanvas, img: *const SkzImage, src: ?*const SkzRect, dst: SkzRect, sampling: *const SkzSamplingOptions, paint: ?*const SkzPaint, constraint: c_int) void;
pub extern fn skz_canvas_draw_simple_text(canvas: *SkzCanvas, text: *const anyopaque, byte_len: usize, encoding: c_int, x: f32, y: f32, font: *const SkzFont, paint: *const SkzPaint) void;
pub extern fn skz_canvas_draw_glyphs(canvas: *SkzCanvas, count: usize, glyphs: [*]const u16, positions: [*]const SkzPoint, origin: SkzPoint, font: *const SkzFont, paint: *const SkzPaint) void;
pub extern fn skz_canvas_draw_text_blob(canvas: *SkzCanvas, blob: *const SkzTextBlob, x: f32, y: f32, paint: *const SkzPaint) void;
pub extern fn skz_canvas_draw_picture(canvas: *SkzCanvas, pic: *const SkzPicture, matrix: ?*const SkzMatrix, paint: ?*const SkzPaint) void;
pub extern fn skz_canvas_draw_vertices(canvas: *SkzCanvas, vertices: *const SkzVertices, mode: c_int, paint: *const SkzPaint) void;
pub extern fn skz_canvas_new_from_bitmap(bm: *const SkzBitmap) *SkzOwnedCanvas;
pub extern fn skz_owned_canvas_as_canvas(oc: *SkzOwnedCanvas) *SkzCanvas;
pub extern fn skz_owned_canvas_destroy(oc: *SkzOwnedCanvas) void;
pub extern fn skz_canvas_get_base_layer_size(canvas: *const SkzCanvas) SkzISize;
pub extern fn skz_canvas_clip_shader(canvas: *SkzCanvas, shader: *SkzShader, op: c_int) void;
pub extern fn skz_canvas_draw_image_nine(canvas: *SkzCanvas, img: *const SkzImage, center: SkzIRect, dst: SkzRect, filter_mode: c_int, paint: ?*const SkzPaint) void;
pub extern fn skz_canvas_draw_image_lattice(canvas: *SkzCanvas, img: *const SkzImage, lattice: *const SkzLattice, dst: SkzRect, filter_mode: c_int, paint: ?*const SkzPaint) void;
pub extern fn skz_canvas_draw_atlas(canvas: *SkzCanvas, atlas: *const SkzImage, xforms: [*]const SkzRSXform, tex: [*]const SkzRect, colors: ?[*]const u32, count: usize, mode: c_int, sampling: *const SkzSamplingOptions, cull_rect: ?*const SkzRect, paint: ?*const SkzPaint) void;
pub extern fn skz_canvas_draw_patch(canvas: *SkzCanvas, cubics: *const [12]SkzPoint, colors_4: ?*const [4]u32, tex_4: ?*const [4]SkzPoint, mode: c_int, paint: *const SkzPaint) void;
pub extern fn skz_canvas_annotate_url(canvas: *SkzCanvas, rect: SkzRect, url: [*]const u8, url_len: usize) void;
pub extern fn skz_canvas_annotate_named_destination(canvas: *SkzCanvas, pt: SkzPoint, name: [*]const u8, name_len: usize) void;
pub extern fn skz_canvas_annotate_link_to_destination(canvas: *SkzCanvas, rect: SkzRect, name: [*]const u8, name_len: usize) void;
pub extern fn skz_canvas_draw_shadow(canvas: *SkzCanvas, path: *const SkzPath, z_plane_params: SkzPoint3, light_pos: SkzPoint3, light_radius: f32, ambient_color: u32, spot_color: u32, flags: u32) void;
pub extern fn skz_shadow_compute_tonal_colors(in_ambient: u32, in_spot: u32, out_ambient: *u32, out_spot: *u32) void;

// ============================================================================
// Image, Bitmap, Codec & Encode
// ============================================================================
pub extern fn skz_image_from_raster_copy(info: *const SkzImageInfo, pixels: *const anyopaque, row_bytes: usize) ?*SkzImage;
pub extern fn skz_image_from_encoded(data: *SkzData) ?*SkzImage;
pub extern fn skz_image_width(img: *const SkzImage) i32;
pub extern fn skz_image_height(img: *const SkzImage) i32;
pub extern fn skz_image_unique_id(img: *const SkzImage) u32;
pub extern fn skz_image_is_texture_backed(img: *const SkzImage) bool;
pub extern fn skz_image_read_pixels(img: *const SkzImage, ctx: ?*SkzDirectContext, dst_info: *const SkzImageInfo, dst_pixels: *anyopaque, dst_row_bytes: usize, src_x: i32, src_y: i32) bool;
pub extern fn skz_image_make_subset(img: *const SkzImage, subset: SkzIRect) ?*SkzImage;
pub extern fn skz_image_make_raster_image(img: *const SkzImage, ctx: ?*SkzDirectContext) ?*SkzImage;
pub extern fn skz_image_make_non_texture_image(img: *const SkzImage, ctx: ?*SkzDirectContext) ?*SkzImage;
pub extern fn skz_image_make_with_filter(img: *const SkzImage, filter: *const SkzImageFilter, subset: SkzIRect, clip_bounds: SkzIRect, out_subset: ?*SkzIRect, out_offset: ?*SkzIPoint) ?*SkzImage;
pub extern fn skz_pixmap_scale_pixels(src_info: *const SkzImageInfo, src_pixels: *const anyopaque, src_row_bytes: usize, dst_info: *const SkzImageInfo, dst_pixels: *anyopaque, dst_row_bytes: usize, sampling: *const SkzSamplingOptions) bool;
pub extern fn skz_image_make_shader(img: *const SkzImage, tmx: c_int, tmy: c_int, sampling: *const SkzSamplingOptions, local_matrix: ?*const SkzMatrix) ?*SkzShader;
pub extern fn skz_image_ref(img: *SkzImage) void;
pub extern fn skz_image_unref(img: *SkzImage) void;

pub extern fn skz_bitmap_new() *SkzBitmap;
pub extern fn skz_bitmap_destroy(bm: *SkzBitmap) void;
pub extern fn skz_bitmap_alloc_pixels(bm: *SkzBitmap, info: *const SkzImageInfo) bool;
pub extern fn skz_bitmap_width(bm: *const SkzBitmap) i32;
pub extern fn skz_bitmap_height(bm: *const SkzBitmap) i32;
pub extern fn skz_bitmap_row_bytes(bm: *const SkzBitmap) usize;
pub extern fn skz_bitmap_get_pixels(bm: *const SkzBitmap) ?*anyopaque;
pub extern fn skz_bitmap_erase_color(bm: *SkzBitmap, color: u32) void;
pub extern fn skz_bitmap_read_pixels(bm: *const SkzBitmap, dst_info: *const SkzImageInfo, dst_pixels: *anyopaque, dst_row_bytes: usize, src_x: i32, src_y: i32) bool;
pub extern fn skz_bitmap_extract_subset(bm: *const SkzBitmap, subset: SkzIRect) ?*SkzBitmap;
pub extern fn skz_bitmap_as_image(bm: *const SkzBitmap) ?*SkzImage;
pub extern fn skz_bitmap_make_shader(bm: *const SkzBitmap, tmx: c_int, tmy: c_int, sampling: *const SkzSamplingOptions, local_matrix: ?*const SkzMatrix) ?*SkzShader;

pub extern fn skz_encode_png_pixmap(info: *const SkzImageInfo, pixels: *const anyopaque, row_bytes: usize, zlib_level: i32) ?*SkzData;
pub extern fn skz_encode_jpeg_pixmap(info: *const SkzImageInfo, pixels: *const anyopaque, row_bytes: usize, quality: i32) ?*SkzData;
pub extern fn skz_encode_webp_pixmap(info: *const SkzImageInfo, pixels: *const anyopaque, row_bytes: usize, quality: f32, lossless: bool) ?*SkzData;
pub extern fn skz_encode_png_image(ctx: ?*SkzDirectContext, img: *const SkzImage, zlib_level: i32) ?*SkzData;
pub extern fn skz_encode_jpeg_image(ctx: ?*SkzDirectContext, img: *const SkzImage, quality: i32) ?*SkzData;
pub extern fn skz_encode_webp_image(ctx: ?*SkzDirectContext, img: *const SkzImage, quality: f32, lossless: bool) ?*SkzData;
pub extern fn skz_encode_animated_webp(frames: [*]const SkzEncoderFrame, count: usize, quality: f32, lossless: bool) ?*SkzData;

pub extern fn skz_codec_new_from_data(data: *SkzData) ?*SkzCodec;
pub extern fn skz_codec_destroy(codec: *SkzCodec) void;
pub extern fn skz_codec_get_info(codec: *const SkzCodec) SkzImageInfo;
pub extern fn skz_codec_get_origin(codec: *const SkzCodec) c_int;
pub extern fn skz_codec_get_scaled_dimensions(codec: *const SkzCodec, desired_scale: f32) SkzISize;
pub extern fn skz_codec_get_encoded_format(codec: *const SkzCodec) c_int;
pub extern fn skz_codec_get_frame_count(codec: *SkzCodec) i32;
pub extern fn skz_codec_get_repetition_count(codec: *SkzCodec) i32;
pub extern fn skz_codec_get_frame_info(codec: *const SkzCodec, index: i32, out_info: *SkzCodecFrameInfo) bool;
pub extern fn skz_codec_get_pixels(codec: *SkzCodec, dst_info: *const SkzImageInfo, dst_pixels: *anyopaque, dst_row_bytes: usize) c_int;
pub extern fn skz_codec_get_pixels_frame(codec: *SkzCodec, dst_info: *const SkzImageInfo, dst_pixels: *anyopaque, dst_row_bytes: usize, frame_index: i32, prior_frame: i32) c_int;
pub extern fn skz_codec_start_incremental_decode(codec: *SkzCodec, dst_info: *const SkzImageInfo, dst_pixels: *anyopaque, dst_row_bytes: usize, frame_index: i32, prior_frame: i32) c_int;
pub extern fn skz_codec_incremental_decode(codec: *SkzCodec, out_rows_decoded: ?*i32) c_int;

// ============================================================================
// Effects (Shaders, Filters, PathEffects, Blenders, RuntimeEffect / SkSL)
// ============================================================================
pub extern fn skz_shader_ref(s: *SkzShader) void;
pub extern fn skz_shader_unref(s: *SkzShader) void;
pub extern fn skz_shader_make_empty() *SkzShader;
pub extern fn skz_shader_make_color(color: u32) *SkzShader;
pub extern fn skz_shader_make_color4f(color: SkzColor4f, cs: ?*SkzColorSpace) *SkzShader;
pub extern fn skz_shader_make_blend(mode: c_int, dst: *SkzShader, src: *SkzShader) ?*SkzShader;
pub extern fn skz_shader_make_linear_gradient(p0: SkzPoint, p1: SkzPoint, colors: [*]const SkzColor4f, pos: ?[*]const f32, count: usize, mode: c_int, local_matrix: ?*const SkzMatrix) ?*SkzShader;
pub extern fn skz_shader_make_radial_gradient(center: SkzPoint, radius: f32, colors: [*]const SkzColor4f, pos: ?[*]const f32, count: usize, mode: c_int, local_matrix: ?*const SkzMatrix) ?*SkzShader;
pub extern fn skz_shader_make_two_point_conical_gradient(start: SkzPoint, start_r: f32, end: SkzPoint, end_r: f32, colors: [*]const SkzColor4f, pos: ?[*]const f32, count: usize, mode: c_int, local_matrix: ?*const SkzMatrix) ?*SkzShader;
pub extern fn skz_shader_make_sweep_gradient(center: SkzPoint, start_angle: f32, end_angle: f32, colors: [*]const SkzColor4f, pos: ?[*]const f32, count: usize, mode: c_int, local_matrix: ?*const SkzMatrix) ?*SkzShader;
pub extern fn skz_shader_make_linear_gradient_ex(p0: SkzPoint, p1: SkzPoint, colors: [*]const SkzColor4f, pos: ?[*]const f32, count: usize, mode: c_int, cs: ?*SkzColorSpace, interp: ?*const SkzGradientInterpolation, local_matrix: ?*const SkzMatrix) ?*SkzShader;
pub extern fn skz_shader_make_radial_gradient_ex(center: SkzPoint, radius: f32, colors: [*]const SkzColor4f, pos: ?[*]const f32, count: usize, mode: c_int, cs: ?*SkzColorSpace, interp: ?*const SkzGradientInterpolation, local_matrix: ?*const SkzMatrix) ?*SkzShader;
pub extern fn skz_shader_make_two_point_conical_gradient_ex(start: SkzPoint, start_r: f32, end: SkzPoint, end_r: f32, colors: [*]const SkzColor4f, pos: ?[*]const f32, count: usize, mode: c_int, cs: ?*SkzColorSpace, interp: ?*const SkzGradientInterpolation, local_matrix: ?*const SkzMatrix) ?*SkzShader;
pub extern fn skz_shader_make_sweep_gradient_ex(center: SkzPoint, start_angle: f32, end_angle: f32, colors: [*]const SkzColor4f, pos: ?[*]const f32, count: usize, mode: c_int, cs: ?*SkzColorSpace, interp: ?*const SkzGradientInterpolation, local_matrix: ?*const SkzMatrix) ?*SkzShader;
pub extern fn skz_shader_make_fractal_noise(freq_x: f32, freq_y: f32, octaves: i32, seed: f32, tile_size: ?*const SkzISize) ?*SkzShader;
pub extern fn skz_shader_make_turbulence(freq_x: f32, freq_y: f32, octaves: i32, seed: f32, tile_size: ?*const SkzISize) ?*SkzShader;
pub extern fn skz_shader_with_local_matrix(s: *const SkzShader, local_matrix: *const SkzMatrix) *SkzShader;

pub extern fn skz_color_filter_ref(cf: *SkzColorFilter) void;
pub extern fn skz_color_filter_unref(cf: *SkzColorFilter) void;
pub extern fn skz_color_filter_make_blend(color: u32, mode: c_int) ?*SkzColorFilter;
pub extern fn skz_color_filter_make_blend4f(color: SkzColor4f, cs: ?*SkzColorSpace, mode: c_int) ?*SkzColorFilter;
pub extern fn skz_color_filter_make_matrix(row_major_20: *const [20]f32) *SkzColorFilter;
pub extern fn skz_color_filter_make_hsla_matrix(row_major_20: *const [20]f32) *SkzColorFilter;
pub extern fn skz_color_filter_make_compose(outer: *SkzColorFilter, inner: *SkzColorFilter) ?*SkzColorFilter;
pub extern fn skz_color_filter_make_lerp(t: f32, dst: *SkzColorFilter, src: *SkzColorFilter) ?*SkzColorFilter;
pub extern fn skz_color_filter_make_table(table: *const [256]u8) ?*SkzColorFilter;
pub extern fn skz_color_filter_make_table_argb(table_a: ?*const [256]u8, table_r: ?*const [256]u8, table_g: ?*const [256]u8, table_b: ?*const [256]u8) ?*SkzColorFilter;
pub extern fn skz_color_filter_make_lighting(mul: u32, add: u32) ?*SkzColorFilter;
pub extern fn skz_color_filter_make_luma() *SkzColorFilter;
pub extern fn skz_color_filter_make_srgb_to_linear() *SkzColorFilter;
pub extern fn skz_color_filter_make_linear_to_srgb() *SkzColorFilter;
pub extern fn skz_color_filter_make_high_contrast(cfg: *const SkzHighContrastConfig) ?*SkzColorFilter;

pub extern fn skz_mask_filter_ref(mf: *SkzMaskFilter) void;
pub extern fn skz_mask_filter_unref(mf: *SkzMaskFilter) void;
pub extern fn skz_mask_filter_make_blur(style: c_int, sigma: f32, respect_ctm: bool) ?*SkzMaskFilter;
pub extern fn skz_mask_filter_make_shader(shader: *SkzShader) ?*SkzMaskFilter;

pub extern fn skz_image_filter_ref(f: *SkzImageFilter) void;
pub extern fn skz_image_filter_unref(f: *SkzImageFilter) void;
pub extern fn skz_image_filter_make_blur(sigma_x: f32, sigma_y: f32, tile_mode: c_int, input: ?*SkzImageFilter, crop: ?*const SkzRect) ?*SkzImageFilter;
pub extern fn skz_image_filter_make_drop_shadow(dx: f32, dy: f32, sigma_x: f32, sigma_y: f32, color: u32, input: ?*SkzImageFilter, crop: ?*const SkzRect) ?*SkzImageFilter;
pub extern fn skz_image_filter_make_drop_shadow_only(dx: f32, dy: f32, sigma_x: f32, sigma_y: f32, color: u32, input: ?*SkzImageFilter, crop: ?*const SkzRect) ?*SkzImageFilter;
pub extern fn skz_image_filter_make_offset(dx: f32, dy: f32, input: ?*SkzImageFilter, crop: ?*const SkzRect) ?*SkzImageFilter;
pub extern fn skz_image_filter_make_color_filter(cf: *SkzColorFilter, input: ?*SkzImageFilter, crop: ?*const SkzRect) ?*SkzImageFilter;
pub extern fn skz_image_filter_make_compose(outer: *SkzImageFilter, inner: *SkzImageFilter) ?*SkzImageFilter;
pub extern fn skz_image_filter_make_blend(mode: c_int, bg: ?*SkzImageFilter, fg: ?*SkzImageFilter, crop: ?*const SkzRect) ?*SkzImageFilter;
pub extern fn skz_image_filter_make_blend_with_blender(blender: *SkzBlender, bg: ?*SkzImageFilter, fg: ?*SkzImageFilter, crop: ?*const SkzRect) ?*SkzImageFilter;
pub extern fn skz_image_filter_make_arithmetic(k1: f32, k2: f32, k3: f32, k4: f32, enforce_pm: bool, bg: ?*SkzImageFilter, fg: ?*SkzImageFilter, crop: ?*const SkzRect) ?*SkzImageFilter;
pub extern fn skz_image_filter_make_crop(rect: SkzRect, tile_mode: c_int, input: ?*SkzImageFilter) ?*SkzImageFilter;
pub extern fn skz_image_filter_make_displacement_map(x_channel: c_int, y_channel: c_int, scale: f32, displacement: ?*SkzImageFilter, color: ?*SkzImageFilter, crop: ?*const SkzRect) ?*SkzImageFilter;
pub extern fn skz_image_filter_make_image(img: *SkzImage, src_rect: SkzRect, dst_rect: SkzRect, sampling: *const SkzSamplingOptions) ?*SkzImageFilter;
pub extern fn skz_image_filter_make_magnifier(lens_bounds: SkzRect, zoom_amount: f32, inset: f32, sampling: *const SkzSamplingOptions, input: ?*SkzImageFilter, crop: ?*const SkzRect) ?*SkzImageFilter;
pub extern fn skz_image_filter_make_matrix_convolution(kernel_size: SkzISize, kernel: [*]const f32, gain: f32, bias: f32, kernel_offset: SkzIPoint, tile_mode: c_int, convolve_alpha: bool, input: ?*SkzImageFilter, crop: ?*const SkzRect) ?*SkzImageFilter;
pub extern fn skz_image_filter_make_matrix_transform(matrix: *const SkzMatrix, sampling: *const SkzSamplingOptions, input: ?*SkzImageFilter) ?*SkzImageFilter;
pub extern fn skz_image_filter_make_merge(filters: [*]const ?*SkzImageFilter, count: usize, crop: ?*const SkzRect) ?*SkzImageFilter;
pub extern fn skz_image_filter_make_picture(pic: *SkzPicture, target_rect: ?*const SkzRect) ?*SkzImageFilter;
pub extern fn skz_image_filter_make_shader(shader: *SkzShader, dither: bool, crop: ?*const SkzRect) ?*SkzImageFilter;
pub extern fn skz_image_filter_make_tile(src: SkzRect, dst: SkzRect, input: ?*SkzImageFilter) ?*SkzImageFilter;
pub extern fn skz_image_filter_make_dilate(rx: f32, ry: f32, input: ?*SkzImageFilter, crop: ?*const SkzRect) ?*SkzImageFilter;
pub extern fn skz_image_filter_make_erode(rx: f32, ry: f32, input: ?*SkzImageFilter, crop: ?*const SkzRect) ?*SkzImageFilter;
pub extern fn skz_image_filter_make_distant_lit_diffuse(dir: SkzPoint3, light_color: u32, surface_scale: f32, kd: f32, input: ?*SkzImageFilter, crop: ?*const SkzRect) ?*SkzImageFilter;
pub extern fn skz_image_filter_make_point_lit_diffuse(loc: SkzPoint3, light_color: u32, surface_scale: f32, kd: f32, input: ?*SkzImageFilter, crop: ?*const SkzRect) ?*SkzImageFilter;
pub extern fn skz_image_filter_make_spot_lit_diffuse(loc: SkzPoint3, target: SkzPoint3, falloff_exp: f32, cutoff_angle: f32, light_color: u32, surface_scale: f32, kd: f32, input: ?*SkzImageFilter, crop: ?*const SkzRect) ?*SkzImageFilter;
pub extern fn skz_image_filter_make_distant_lit_specular(dir: SkzPoint3, light_color: u32, surface_scale: f32, ks: f32, shininess: f32, input: ?*SkzImageFilter, crop: ?*const SkzRect) ?*SkzImageFilter;
pub extern fn skz_image_filter_make_point_lit_specular(loc: SkzPoint3, light_color: u32, surface_scale: f32, ks: f32, shininess: f32, input: ?*SkzImageFilter, crop: ?*const SkzRect) ?*SkzImageFilter;
pub extern fn skz_image_filter_make_spot_lit_specular(loc: SkzPoint3, target: SkzPoint3, falloff_exp: f32, cutoff_angle: f32, light_color: u32, surface_scale: f32, ks: f32, shininess: f32, input: ?*SkzImageFilter, crop: ?*const SkzRect) ?*SkzImageFilter;
pub extern fn skz_image_filter_make_runtime_shader(effect: *const SkzRuntimeEffect, uniforms: ?*const anyopaque, uniform_bytes: usize, child_shader_name: [*:0]const u8, sample_radius: f32, input: ?*SkzImageFilter) ?*SkzImageFilter;

pub extern fn skz_path_effect_ref(pe: *SkzPathEffect) void;
pub extern fn skz_path_effect_unref(pe: *SkzPathEffect) void;
pub extern fn skz_path_effect_make_dash(intervals: [*]const f32, count: usize, phase: f32) ?*SkzPathEffect;
pub extern fn skz_path_effect_make_corner(radius: f32) ?*SkzPathEffect;
pub extern fn skz_path_effect_make_discrete(seg_length: f32, dev: f32, seed: u32) ?*SkzPathEffect;
pub extern fn skz_path_effect_make_trim(start_t: f32, stop_t: f32, mode: c_int) ?*SkzPathEffect;
pub extern fn skz_path_effect_make_path_1d(path: *const SkzPath, advance: f32, phase: f32, style: c_int) ?*SkzPathEffect;
pub extern fn skz_path_effect_make_line_2d(width: f32, matrix: *const SkzMatrix) ?*SkzPathEffect;
pub extern fn skz_path_effect_make_path_2d(matrix: *const SkzMatrix, path: *const SkzPath) ?*SkzPathEffect;
pub extern fn skz_path_effect_make_compose(outer: *SkzPathEffect, inner: *SkzPathEffect) ?*SkzPathEffect;
pub extern fn skz_path_effect_make_sum(first: *SkzPathEffect, second: *SkzPathEffect) ?*SkzPathEffect;
pub extern fn skz_path_effect_filter_path(pe: *const SkzPathEffect, src: *const SkzPath, paint: *const SkzPaint, cull_rect: ?*const SkzRect, ctm: ?*const SkzMatrix) ?*SkzPath;

pub extern fn skz_blender_ref(b: *SkzBlender) void;
pub extern fn skz_blender_unref(b: *SkzBlender) void;
pub extern fn skz_blender_make_mode(mode: c_int) *SkzBlender;
pub extern fn skz_blender_make_arithmetic(k1: f32, k2: f32, k3: f32, k4: f32, enforce_pm: bool) ?*SkzBlender;

pub extern fn skz_runtime_effect_make_for_shader(sksl: [*]const u8, len: usize, out_error: ?*?*SkzData) ?*SkzRuntimeEffect;
pub extern fn skz_runtime_effect_make_for_color_filter(sksl: [*]const u8, len: usize, out_error: ?*?*SkzData) ?*SkzRuntimeEffect;
pub extern fn skz_runtime_effect_make_for_blender(sksl: [*]const u8, len: usize, out_error: ?*?*SkzData) ?*SkzRuntimeEffect;
pub extern fn skz_runtime_effect_uniform_size(effect: *const SkzRuntimeEffect) usize;
pub extern fn skz_runtime_effect_uniform_count(effect: *const SkzRuntimeEffect) usize;
pub extern fn skz_runtime_effect_get_uniform(effect: *const SkzRuntimeEffect, index: usize, out_info: *SkzRuntimeUniformInfo) bool;
pub extern fn skz_runtime_effect_child_count(effect: *const SkzRuntimeEffect) usize;
pub extern fn skz_runtime_effect_get_child(effect: *const SkzRuntimeEffect, index: usize, out_info: *SkzRuntimeChildInfo) bool;
pub extern fn skz_runtime_effect_make_shader(effect: *const SkzRuntimeEffect, uniforms: ?*const anyopaque, uniform_bytes: usize, child_shaders: ?[*]const ?*SkzShader, child_count: usize, local_matrix: ?*const SkzMatrix) ?*SkzShader;
pub extern fn skz_runtime_effect_make_shader_ex(effect: *const SkzRuntimeEffect, uniforms: ?*const anyopaque, uniform_bytes: usize, children: ?[*]const SkzRuntimeChild, child_count: usize, local_matrix: ?*const SkzMatrix) ?*SkzShader;
pub extern fn skz_runtime_effect_make_color_filter(effect: *const SkzRuntimeEffect, uniforms: ?*const anyopaque, uniform_bytes: usize) ?*SkzColorFilter;
pub extern fn skz_runtime_effect_make_color_filter_ex(effect: *const SkzRuntimeEffect, uniforms: ?*const anyopaque, uniform_bytes: usize, children: ?[*]const SkzRuntimeChild, child_count: usize) ?*SkzColorFilter;
pub extern fn skz_runtime_effect_make_blender(effect: *const SkzRuntimeEffect, uniforms: ?*const anyopaque, uniform_bytes: usize) ?*SkzBlender;
pub extern fn skz_runtime_effect_make_blender_ex(effect: *const SkzRuntimeEffect, uniforms: ?*const anyopaque, uniform_bytes: usize, children: ?[*]const SkzRuntimeChild, child_count: usize) ?*SkzBlender;
pub extern fn skz_runtime_effect_ref(effect: *SkzRuntimeEffect) void;
pub extern fn skz_runtime_effect_unref(effect: *SkzRuntimeEffect) void;

// ============================================================================
// Picture, PictureRecorder, Vertices
// ============================================================================
pub extern fn skz_picture_recorder_new() *SkzPictureRecorder;
pub extern fn skz_picture_recorder_destroy(rec: *SkzPictureRecorder) void;
pub extern fn skz_picture_recorder_begin_recording(rec: *SkzPictureRecorder, cull_rect: SkzRect) *SkzCanvas;
pub extern fn skz_picture_recorder_finish_recording(rec: *SkzPictureRecorder) ?*SkzPicture;
pub extern fn skz_picture_cull_rect(pic: *const SkzPicture) SkzRect;
pub extern fn skz_picture_unique_id(pic: *const SkzPicture) u32;
pub extern fn skz_picture_serialize(pic: *const SkzPicture) ?*SkzData;
pub extern fn skz_picture_deserialize(data: *const anyopaque, len: usize) ?*SkzPicture;
pub extern fn skz_picture_ref(pic: *SkzPicture) void;
pub extern fn skz_picture_unref(pic: *SkzPicture) void;

pub extern fn skz_vertices_make_copy(mode: c_int, vertex_count: i32, positions: [*]const SkzPoint, texs: ?[*]const SkzPoint, colors: ?[*]const u32, index_count: i32, indices: ?[*]const u16) ?*SkzVertices;
pub extern fn skz_vertices_bounds(v: *const SkzVertices) SkzRect;
pub extern fn skz_vertices_ref(v: *SkzVertices) void;
pub extern fn skz_vertices_unref(v: *SkzVertices) void;

// ============================================================================
// Text: FontMgr, FontStyleSet, Typeface, Font, TextBlob, TextBlobBuilder
// ============================================================================
pub extern fn skz_font_mgr_new_default() ?*SkzFontMgr;
pub extern fn skz_font_mgr_count_families(mgr: *const SkzFontMgr) i32;
pub extern fn skz_font_mgr_get_family_name(mgr: *const SkzFontMgr, index: i32) *SkzData;
pub extern fn skz_font_mgr_create_style_set(mgr: *const SkzFontMgr, index: i32) ?*SkzFontStyleSet;
pub extern fn skz_font_mgr_match_family(mgr: *const SkzFontMgr, family_name: ?[*:0]const u8) ?*SkzFontStyleSet;
pub extern fn skz_font_mgr_match_family_style(mgr: *const SkzFontMgr, family_name: ?[*:0]const u8, style: SkzFontStyle) ?*SkzTypeface;
pub extern fn skz_font_mgr_match_family_style_character(mgr: *const SkzFontMgr, family_name: ?[*:0]const u8, style: SkzFontStyle, bcp47: ?[*]const [*:0]const u8, bcp47_count: i32, character: i32) ?*SkzTypeface;
pub extern fn skz_font_mgr_make_from_data(mgr: *const SkzFontMgr, data: *SkzData, ttc_index: i32) ?*SkzTypeface;
pub extern fn skz_font_mgr_make_from_file(mgr: *const SkzFontMgr, path: [*:0]const u8, ttc_index: i32) ?*SkzTypeface;
pub extern fn skz_font_mgr_ref(mgr: *SkzFontMgr) void;
pub extern fn skz_font_mgr_unref(mgr: *SkzFontMgr) void;

pub extern fn skz_font_style_set_count(set: *SkzFontStyleSet) i32;
pub extern fn skz_font_style_set_get_style(set: *SkzFontStyleSet, index: i32, out_style: ?*SkzFontStyle, out_name: ?*?*SkzData) void;
pub extern fn skz_font_style_set_create_typeface(set: *SkzFontStyleSet, index: i32) ?*SkzTypeface;
pub extern fn skz_font_style_set_match_style(set: *SkzFontStyleSet, pattern: SkzFontStyle) ?*SkzTypeface;
pub extern fn skz_font_style_set_ref(set: *SkzFontStyleSet) void;
pub extern fn skz_font_style_set_unref(set: *SkzFontStyleSet) void;

pub extern fn skz_typeface_get_font_style(tf: *const SkzTypeface) SkzFontStyle;
pub extern fn skz_typeface_is_bold(tf: *const SkzTypeface) bool;
pub extern fn skz_typeface_is_italic(tf: *const SkzTypeface) bool;
pub extern fn skz_typeface_is_fixed_pitch(tf: *const SkzTypeface) bool;
pub extern fn skz_typeface_count_glyphs(tf: *const SkzTypeface) i32;
pub extern fn skz_typeface_get_units_per_em(tf: *const SkzTypeface) i32;
pub extern fn skz_typeface_get_family_name(tf: *const SkzTypeface) *SkzData;
pub extern fn skz_typeface_unique_id(tf: *const SkzTypeface) u32;
pub extern fn skz_typeface_make_clone_variations(tf: *const SkzTypeface, coords: [*]const SkzVariationCoordinate, count: usize) ?*SkzTypeface;
pub extern fn skz_typeface_get_variation_design_parameters(tf: *const SkzTypeface, out_axes: ?[*]SkzVariationAxis, count: usize) i32;
pub extern fn skz_typeface_get_postscript_name(tf: *const SkzTypeface) ?*SkzData;
pub extern fn skz_typeface_get_kerning_pair_adjustments(tf: *const SkzTypeface, glyphs: [*]const u16, glyph_count: usize, out_adjustments: ?[*]i32, adj_count: usize) bool;
pub extern fn skz_typeface_serialize(tf: *const SkzTypeface, behavior: c_int) ?*SkzData;
pub extern fn skz_typeface_deserialize(data: *const anyopaque, len: usize, last_resort_mgr: ?*SkzFontMgr) ?*SkzTypeface;
pub extern fn skz_typeface_count_tables(tf: *const SkzTypeface) i32;
pub extern fn skz_typeface_read_table_tags(tf: *const SkzTypeface, tags: ?[*]u32, count: usize) i32;
pub extern fn skz_typeface_copy_table_data(tf: *const SkzTypeface, tag: u32) ?*SkzData;
pub extern fn skz_typeface_ref(tf: *SkzTypeface) void;
pub extern fn skz_typeface_unref(tf: *SkzTypeface) void;

pub extern fn skz_font_new(tf: ?*SkzTypeface, size: f32, scale_x: f32, skew_x: f32) *SkzFont;
pub extern fn skz_font_clone(font: *const SkzFont) *SkzFont;
pub extern fn skz_font_destroy(font: *SkzFont) void;
pub extern fn skz_font_get_size(font: *const SkzFont) f32;
pub extern fn skz_font_set_size(font: *SkzFont, size: f32) void;
pub extern fn skz_font_set_edging(font: *SkzFont, edging: c_int) void;
pub extern fn skz_font_set_hinting(font: *SkzFont, hinting: c_int) void;
pub extern fn skz_font_set_subpixel(font: *SkzFont, subpixel: bool) void;
pub extern fn skz_font_set_embolden(font: *SkzFont, embolden: bool) void;
pub extern fn skz_font_get_metrics(font: *const SkzFont, out_metrics: *SkzFontMetrics) f32;
pub extern fn skz_font_get_spacing(font: *const SkzFont) f32;
pub extern fn skz_font_unichar_to_glyph(font: *const SkzFont, unichar: i32) u16;
pub extern fn skz_font_unichars_to_glyphs(font: *const SkzFont, unichars: [*]const i32, count: usize, out_glyphs: [*]u16) void;
pub extern fn skz_font_text_to_glyphs(font: *const SkzFont, text: *const anyopaque, byte_len: usize, encoding: c_int, glyphs: ?[*]u16, max_glyph_count: usize) usize;
pub extern fn skz_font_measure_text(font: *const SkzFont, text: *const anyopaque, byte_len: usize, encoding: c_int, bounds: ?*SkzRect, paint: ?*const SkzPaint) f32;
pub extern fn skz_font_get_widths(font: *const SkzFont, glyphs: [*]const u16, count: usize, widths: [*]f32) void;
pub extern fn skz_font_get_bounds(font: *const SkzFont, glyphs: [*]const u16, count: usize, bounds: [*]SkzRect, paint: ?*const SkzPaint) void;
pub extern fn skz_font_get_pos(font: *const SkzFont, glyphs: [*]const u16, count: usize, out_pos: [*]SkzPoint, origin: SkzPoint) void;
pub extern fn skz_font_get_xpos(font: *const SkzFont, glyphs: [*]const u16, count: usize, out_xpos: [*]f32, origin: f32) void;
pub extern fn skz_font_get_path(font: *const SkzFont, glyph: u16) ?*SkzPath;

pub extern fn skz_text_blob_make_from_text(text: *const anyopaque, byte_len: usize, font: *const SkzFont, encoding: c_int) ?*SkzTextBlob;
pub extern fn skz_text_blob_make_from_pos_text(text: *const anyopaque, byte_len: usize, pos: [*]const SkzPoint, pos_count: usize, font: *const SkzFont, encoding: c_int) ?*SkzTextBlob;
pub extern fn skz_text_blob_bounds(blob: *const SkzTextBlob) SkzRect;
pub extern fn skz_text_blob_unique_id(blob: *const SkzTextBlob) u32;
pub extern fn skz_text_blob_ref(blob: *SkzTextBlob) void;
pub extern fn skz_text_blob_unref(blob: *SkzTextBlob) void;

pub extern fn skz_text_blob_builder_new() *SkzTextBlobBuilder;
pub extern fn skz_text_blob_builder_destroy(builder: *SkzTextBlobBuilder) void;
pub extern fn skz_text_blob_builder_make(builder: *SkzTextBlobBuilder) ?*SkzTextBlob;
pub extern fn skz_text_blob_builder_alloc_run(builder: *SkzTextBlobBuilder, font: *const SkzFont, count: i32, x: f32, y: f32, bounds: ?*const SkzRect) SkzTextBlobRunBuffer;
pub extern fn skz_text_blob_builder_alloc_run_pos_h(builder: *SkzTextBlobBuilder, font: *const SkzFont, count: i32, y: f32, bounds: ?*const SkzRect) SkzTextBlobRunBuffer;
pub extern fn skz_text_blob_builder_alloc_run_pos(builder: *SkzTextBlobBuilder, font: *const SkzFont, count: i32, bounds: ?*const SkzRect) SkzTextBlobRunBuffer;
pub extern fn skz_text_blob_builder_alloc_run_rsxform(builder: *SkzTextBlobBuilder, font: *const SkzFont, count: i32) SkzTextBlobRunBuffer;

// ============================================================================
// Rich Text Layout: SkParagraph / SkShaper / SkUnicode
// ============================================================================
pub extern fn skz_shaper_shape_to_text_blob(utf8: [*]const u8, len: usize, font: *const SkzFont, font_mgr: ?*SkzFontMgr, left_to_right: bool, max_width: f32, out_end_point: ?*SkzPoint) ?*SkzTextBlob;
pub extern fn skz_shaper_shape_to_text_blob_with_features(utf8: [*]const u8, len: usize, font: *const SkzFont, font_mgr: ?*SkzFontMgr, left_to_right: bool, max_width: f32, features: ?[*]const SkzShaperFeature, feature_count: usize, out_end_point: ?*SkzPoint) ?*SkzTextBlob;

pub extern fn skz_typeface_font_provider_new() *SkzTypefaceFontProvider;
pub extern fn skz_typeface_font_provider_register(provider: *SkzTypefaceFontProvider, tf: *SkzTypeface, alias: ?[*:0]const u8) void;
pub extern fn skz_typeface_font_provider_ref(provider: *SkzTypefaceFontProvider) void;
pub extern fn skz_typeface_font_provider_unref(provider: *SkzTypefaceFontProvider) void;

pub extern fn skz_font_collection_new() *SkzFontCollection;
pub extern fn skz_font_collection_set_default_font_mgr(fc: *SkzFontCollection, mgr: ?*SkzFontMgr) void;
pub extern fn skz_font_collection_set_asset_font_mgr(fc: *SkzFontCollection, provider: ?*SkzTypefaceFontProvider) void;
pub extern fn skz_font_collection_enable_font_fallback(fc: *SkzFontCollection, enabled: bool) void;
pub extern fn skz_font_collection_set_paragraph_cache_enabled(fc: *SkzFontCollection, enabled: bool) void;
pub extern fn skz_font_collection_ref(fc: *SkzFontCollection) void;
pub extern fn skz_font_collection_unref(fc: *SkzFontCollection) void;

pub extern fn skz_text_style_new() *SkzTextStyle;
pub extern fn skz_text_style_destroy(ts: *SkzTextStyle) void;
pub extern fn skz_text_style_set_color(ts: *SkzTextStyle, color: u32) void;
pub extern fn skz_text_style_set_font_size(ts: *SkzTextStyle, size: f32) void;
pub extern fn skz_text_style_set_font_style(ts: *SkzTextStyle, style: SkzFontStyle) void;
pub extern fn skz_text_style_set_font_families(ts: *SkzTextStyle, families: [*]const [*:0]const u8, count: usize) void;
pub extern fn skz_text_style_set_height(ts: *SkzTextStyle, height: f32, override_height: bool) void;
pub extern fn skz_text_style_set_half_leading(ts: *SkzTextStyle, half_leading: bool) void;
pub extern fn skz_text_style_set_baseline_shift(ts: *SkzTextStyle, shift: f32) void;
pub extern fn skz_text_style_set_letter_spacing(ts: *SkzTextStyle, spacing: f32) void;
pub extern fn skz_text_style_set_word_spacing(ts: *SkzTextStyle, spacing: f32) void;
pub extern fn skz_text_style_set_locale(ts: *SkzTextStyle, locale: [*:0]const u8) void;
pub extern fn skz_text_style_set_typeface(ts: *SkzTextStyle, tf: ?*SkzTypeface) void;
pub extern fn skz_text_style_set_decoration(ts: *SkzTextStyle, decoration_mask: u32, color: u32, style: c_int, thickness_mul: f32) void;
pub extern fn skz_text_style_set_foreground_paint(ts: *SkzTextStyle, paint: *const SkzPaint) void;
pub extern fn skz_text_style_set_background_paint(ts: *SkzTextStyle, paint: *const SkzPaint) void;
pub extern fn skz_text_style_add_shadow(ts: *SkzTextStyle, shadow: SkzTextShadow) void;
pub extern fn skz_text_style_reset_shadows(ts: *SkzTextStyle) void;
pub extern fn skz_text_style_add_font_feature(ts: *SkzTextStyle, name: [*:0]const u8, value: i32) void;
pub extern fn skz_text_style_reset_font_features(ts: *SkzTextStyle) void;

pub extern fn skz_paragraph_style_new() *SkzParagraphStyle;
pub extern fn skz_paragraph_style_destroy(ps: *SkzParagraphStyle) void;
pub extern fn skz_paragraph_style_set_text_align(ps: *SkzParagraphStyle, text_align: c_int) void;
pub extern fn skz_paragraph_style_set_text_direction(ps: *SkzParagraphStyle, dir: c_int) void;
pub extern fn skz_paragraph_style_set_max_lines(ps: *SkzParagraphStyle, max_lines: usize) void;
pub extern fn skz_paragraph_style_set_ellipsis(ps: *SkzParagraphStyle, ellipsis_utf8: [*:0]const u8) void;
pub extern fn skz_paragraph_style_set_height(ps: *SkzParagraphStyle, height: f32) void;
pub extern fn skz_paragraph_style_set_text_height_behavior(ps: *SkzParagraphStyle, behavior: c_int) void;
pub extern fn skz_paragraph_style_set_replace_tab_characters(ps: *SkzParagraphStyle, value: bool) void;
pub extern fn skz_paragraph_style_set_text_style(ps: *SkzParagraphStyle, ts: *const SkzTextStyle) void;
pub extern fn skz_paragraph_style_set_strut_style(ps: *SkzParagraphStyle, strut: *const SkzStrutStyle) void;

pub extern fn skz_paragraph_builder_new(ps: *const SkzParagraphStyle, fc: *SkzFontCollection) ?*SkzParagraphBuilder;
pub extern fn skz_paragraph_builder_destroy(pb: *SkzParagraphBuilder) void;
pub extern fn skz_paragraph_builder_push_style(pb: *SkzParagraphBuilder, ts: *const SkzTextStyle) void;
pub extern fn skz_paragraph_builder_pop(pb: *SkzParagraphBuilder) void;
pub extern fn skz_paragraph_builder_add_text(pb: *SkzParagraphBuilder, utf8: [*]const u8, len: usize) void;
pub extern fn skz_paragraph_builder_add_placeholder(pb: *SkzParagraphBuilder, placeholder: *const SkzPlaceholderStyle) void;
pub extern fn skz_paragraph_builder_reset(pb: *SkzParagraphBuilder) void;
pub extern fn skz_paragraph_builder_build(pb: *SkzParagraphBuilder) ?*SkzParagraph;

pub extern fn skz_paragraph_destroy(p: *SkzParagraph) void;
pub extern fn skz_paragraph_layout(p: *SkzParagraph, width: f32) void;
pub extern fn skz_paragraph_paint(p: *SkzParagraph, canvas: *SkzCanvas, x: f32, y: f32) void;
pub extern fn skz_paragraph_get_max_width(p: *SkzParagraph) f32;
pub extern fn skz_paragraph_get_height(p: *SkzParagraph) f32;
pub extern fn skz_paragraph_get_min_intrinsic_width(p: *SkzParagraph) f32;
pub extern fn skz_paragraph_get_max_intrinsic_width(p: *SkzParagraph) f32;
pub extern fn skz_paragraph_get_alphabetic_baseline(p: *SkzParagraph) f32;
pub extern fn skz_paragraph_get_ideographic_baseline(p: *SkzParagraph) f32;
pub extern fn skz_paragraph_get_longest_line(p: *SkzParagraph) f32;
pub extern fn skz_paragraph_did_exceed_max_lines(p: *SkzParagraph) bool;
pub extern fn skz_paragraph_line_number(p: *SkzParagraph) usize;
pub extern fn skz_paragraph_unresolved_glyphs(p: *SkzParagraph) i32;
pub extern fn skz_paragraph_mark_dirty(p: *SkzParagraph) void;
pub extern fn skz_paragraph_update_text_align(p: *SkzParagraph, text_align: c_int) void;
pub extern fn skz_paragraph_update_font_size(p: *SkzParagraph, from: usize, to: usize, font_size: f32) void;
pub extern fn skz_paragraph_update_foreground_paint(p: *SkzParagraph, from: usize, to: usize, paint: *const SkzPaint) void;
pub extern fn skz_paragraph_update_background_paint(p: *SkzParagraph, from: usize, to: usize, paint: *const SkzPaint) void;
pub extern fn skz_paragraph_get_glyph_position_at_coordinate(p: *SkzParagraph, dx: f32, dy: f32) SkzPositionWithAffinity;
pub extern fn skz_paragraph_get_word_boundary(p: *SkzParagraph, offset: u32) SkzTextRange;
pub extern fn skz_paragraph_get_rects_for_range(p: *SkzParagraph, start: u32, end: u32, height_style: c_int, width_style: c_int, out_boxes: ?[*]SkzTextBox, capacity: usize) usize;
pub extern fn skz_paragraph_get_rects_for_placeholders(p: *SkzParagraph, out_boxes: ?[*]SkzTextBox, capacity: usize) usize;
pub extern fn skz_paragraph_get_line_metrics(p: *SkzParagraph, out_metrics: ?[*]SkzLineMetrics, capacity: usize) usize;
pub extern fn skz_paragraph_get_line_metrics_at(p: *const SkzParagraph, line_number: i32, out_metrics: *SkzLineMetrics) bool;
pub extern fn skz_paragraph_get_line_number_at(p: *const SkzParagraph, utf8_index: usize) i32;
pub extern fn skz_paragraph_get_line_path(p: *SkzParagraph, line_number: i32, out_unconvertible_count: ?*i32) ?*SkzPath;
pub extern fn skz_paragraph_get_actual_text_range(p: *const SkzParagraph, line_number: i32, include_spaces: bool) SkzTextRange;
pub extern fn skz_paragraph_get_glyph_cluster_at(p: *SkzParagraph, utf8_index: usize, out_info: *SkzGlyphClusterInfo) bool;
pub extern fn skz_paragraph_get_closest_glyph_cluster_at(p: *SkzParagraph, dx: f32, dy: f32, out_info: *SkzGlyphClusterInfo) bool;
pub extern fn skz_paragraph_visit(p: *SkzParagraph, ctx: ?*anyopaque, cb: SkzParagraphVisitorFn) void;

// ============================================================================
// PDF Document & Structure Tree
// ============================================================================
pub extern fn skz_pdf_structure_element_new(type_string: [*:0]const u8, node_id: i32) ?*SkzPdfStructureElement;
pub extern fn skz_pdf_structure_element_destroy(node: *SkzPdfStructureElement) void;
pub extern fn skz_pdf_structure_element_set_alt(node: *SkzPdfStructureElement, alt: [*:0]const u8) void;
pub extern fn skz_pdf_structure_element_set_lang(node: *SkzPdfStructureElement, lang: [*:0]const u8) void;
pub extern fn skz_pdf_structure_element_append_child(parent: *SkzPdfStructureElement, child: *SkzPdfStructureElement) void;
pub extern fn skz_pdf_structure_element_attr_int(node: *SkzPdfStructureElement, owner: [*:0]const u8, name: [*:0]const u8, value: i32) void;
pub extern fn skz_pdf_structure_element_attr_float(node: *SkzPdfStructureElement, owner: [*:0]const u8, name: [*:0]const u8, value: f32) void;
pub extern fn skz_pdf_structure_element_attr_name(node: *SkzPdfStructureElement, owner: [*:0]const u8, name: [*:0]const u8, value: [*:0]const u8) void;
pub extern fn skz_pdf_structure_element_attr_text(node: *SkzPdfStructureElement, owner: [*:0]const u8, name: [*:0]const u8, value: [*:0]const u8) void;
pub extern fn skz_pdf_structure_element_attr_float_array(node: *SkzPdfStructureElement, owner: [*:0]const u8, name: [*:0]const u8, values: [*]const f32, count: usize) void;
pub extern fn skz_pdf_structure_element_attr_node_id_array(node: *SkzPdfStructureElement, owner: [*:0]const u8, name: [*:0]const u8, ids: [*]const i32, count: usize) void;

pub extern fn skz_pdf_make_document(wstream: *SkzDynamicWStream, metadata: ?*const SkzPdfMetadata) ?*SkzDocument;
pub extern fn skz_pdf_set_node_id(canvas: *SkzCanvas, node_id: i32) void;
pub extern fn skz_document_begin_page(doc: *SkzDocument, width: f32, height: f32, content: ?*const SkzRect) ?*SkzCanvas;
pub extern fn skz_document_end_page(doc: *SkzDocument) void;
pub extern fn skz_document_close(doc: *SkzDocument) void;
pub extern fn skz_document_abort(doc: *SkzDocument) void;
pub extern fn skz_document_unref(doc: *SkzDocument) void;

// ============================================================================
// ResourceProvider (SVG & Skottie)
// ============================================================================
pub extern fn skz_resource_provider_make_file(base_dir: [*:0]const u8, predecode: bool) ?*SkzResourceProvider;
pub extern fn skz_resource_provider_make_data_uri(inner: ?*SkzResourceProvider, predecode: bool, font_mgr: ?*SkzFontMgr) ?*SkzResourceProvider;
pub extern fn skz_resource_provider_make_caching(inner: *SkzResourceProvider) ?*SkzResourceProvider;
pub extern fn skz_resource_provider_make_memory() ?*SkzResourceProvider;
pub extern fn skz_resource_provider_memory_add(rp: *SkzResourceProvider, name: [*:0]const u8, data: *SkzData) void;
pub extern fn skz_resource_provider_ref(rp: *SkzResourceProvider) void;
pub extern fn skz_resource_provider_unref(rp: *SkzResourceProvider) void;

// ============================================================================
// SVG DOM & SVG Canvas
// ============================================================================
pub extern fn skz_svg_dom_make_from_bytes(xml: [*]const u8, len: usize, font_mgr: ?*SkzFontMgr) ?*SkzSvgDom;
pub extern fn skz_svg_dom_make_from_bytes_with_resources(xml: [*]const u8, len: usize, font_mgr: ?*SkzFontMgr, rp: ?*SkzResourceProvider) ?*SkzSvgDom;
pub extern fn skz_svg_dom_set_container_size(dom: *SkzSvgDom, width: f32, height: f32) void;
pub extern fn skz_svg_dom_get_container_size(dom: *const SkzSvgDom) SkzSize;
pub extern fn skz_svg_dom_intrinsic_size(dom: *const SkzSvgDom, viewport: SkzSize, dpi: f32) SkzSize;
pub extern fn skz_svg_dom_has_node_by_id(dom: *SkzSvgDom, id: [*:0]const u8) bool;
pub extern fn skz_svg_dom_render(dom: *const SkzSvgDom, canvas: *SkzCanvas) void;
pub extern fn skz_svg_dom_render_node(dom: *const SkzSvgDom, canvas: *SkzCanvas, id: [*:0]const u8) void;
pub extern fn skz_svg_dom_ref(dom: *SkzSvgDom) void;
pub extern fn skz_svg_dom_unref(dom: *SkzSvgDom) void;

pub extern fn skz_svg_canvas_make(bounds: SkzRect, wstream: *SkzDynamicWStream, flags: u32) ?*SkzSvgCanvas;
pub extern fn skz_svg_canvas_as_canvas(svg_canvas: *SkzSvgCanvas) *SkzCanvas;
pub extern fn skz_svg_canvas_destroy(svg_canvas: *SkzSvgCanvas) void;

// ============================================================================
// Skottie (Lottie Animation)
// ============================================================================
pub extern fn skz_skottie_make_from_bytes(json: [*]const u8, len: usize, font_mgr: ?*SkzFontMgr) ?*SkzSkottieAnimation;
pub extern fn skz_skottie_make_from_bytes_with_slots(json: [*]const u8, len: usize, font_mgr: ?*SkzFontMgr, out_slot_manager: ?*?*SkzSkottieSlotManager) ?*SkzSkottieAnimation;
pub extern fn skz_skottie_make_from_bytes_ex(json: [*]const u8, len: usize, font_mgr: ?*SkzFontMgr, rp: ?*SkzResourceProvider, builder_flags: u32, marker_ctx: ?*anyopaque, marker_cb: ?SkzSkottieMarkerFn, out_slot_manager: ?*?*SkzSkottieSlotManager) ?*SkzSkottieAnimation;
pub extern fn skz_skottie_duration(anim: *const SkzSkottieAnimation) f64;
pub extern fn skz_skottie_fps(anim: *const SkzSkottieAnimation) f64;
pub extern fn skz_skottie_in_point(anim: *const SkzSkottieAnimation) f64;
pub extern fn skz_skottie_out_point(anim: *const SkzSkottieAnimation) f64;
pub extern fn skz_skottie_size(anim: *const SkzSkottieAnimation) SkzSize;
pub extern fn skz_skottie_seek(anim: *SkzSkottieAnimation, normalized_t: f32) void;
pub extern fn skz_skottie_seek_with_invalidation(anim: *SkzSkottieAnimation, normalized_t: f32) SkzRect;
pub extern fn skz_skottie_seek_frame(anim: *SkzSkottieAnimation, frame: f64) void;
pub extern fn skz_skottie_seek_frame_with_invalidation(anim: *SkzSkottieAnimation, frame: f64) SkzRect;
pub extern fn skz_skottie_seek_frame_time(anim: *SkzSkottieAnimation, seconds: f64) void;
pub extern fn skz_skottie_render(anim: *const SkzSkottieAnimation, canvas: *SkzCanvas, dst: ?*const SkzRect, flags: u32) void;
pub extern fn skz_skottie_ref(anim: *SkzSkottieAnimation) void;
pub extern fn skz_skottie_unref(anim: *SkzSkottieAnimation) void;

pub extern fn skz_skottie_slot_manager_set_color(sm: *SkzSkottieSlotManager, slot_id: [*:0]const u8, color: u32) bool;
pub extern fn skz_skottie_slot_manager_get_color(sm: *const SkzSkottieSlotManager, slot_id: [*:0]const u8, out_color: *u32) bool;
pub extern fn skz_skottie_slot_manager_set_scalar(sm: *SkzSkottieSlotManager, slot_id: [*:0]const u8, value: f32) bool;
pub extern fn skz_skottie_slot_manager_get_scalar(sm: *const SkzSkottieSlotManager, slot_id: [*:0]const u8, out_value: *f32) bool;
pub extern fn skz_skottie_slot_manager_set_vec2(sm: *SkzSkottieSlotManager, slot_id: [*:0]const u8, value: SkzPoint) bool;
pub extern fn skz_skottie_slot_manager_get_vec2(sm: *const SkzSkottieSlotManager, slot_id: [*:0]const u8, out_value: *SkzPoint) bool;
pub extern fn skz_skottie_slot_manager_set_text_string(sm: *SkzSkottieSlotManager, slot_id: [*:0]const u8, utf8: [*]const u8, len: usize) bool;
pub extern fn skz_skottie_slot_manager_set_image(sm: *SkzSkottieSlotManager, slot_id: [*:0]const u8, img: *SkzImage) bool;
pub extern fn skz_skottie_slot_manager_ref(sm: *SkzSkottieSlotManager) void;
pub extern fn skz_skottie_slot_manager_unref(sm: *SkzSkottieSlotManager) void;

// ============================================================================
// GPU (Ganesh: Metal / Vulkan / OpenGL / YUV)
// ============================================================================
pub extern fn skz_gpu_has_metal() bool;
pub extern fn skz_gpu_has_vulkan() bool;
pub extern fn skz_gpu_has_gl() bool;
pub extern fn skz_gpu_direct_context_make_metal_default() ?*SkzDirectContext;
pub extern fn skz_gpu_direct_context_make_metal(mtl_device: *anyopaque, mtl_queue: *anyopaque) ?*SkzDirectContext;
pub extern fn skz_gpu_direct_context_make_gl_native() ?*SkzDirectContext;
pub extern fn skz_gpu_direct_context_make_gl_assembled(ctx: ?*anyopaque, get_proc: SkzGlGetProcFn, gles: bool) ?*SkzDirectContext;
pub extern fn skz_gpu_direct_context_make_vulkan(vk_instance: *anyopaque, vk_physical_device: *anyopaque, vk_device: *anyopaque, vk_queue: *anyopaque, graphics_queue_index: u32, max_api_version: u32, get_proc_ctx: ?*anyopaque, get_proc: SkzVkGetProcFn) ?*SkzDirectContext;
pub extern fn skz_gpu_direct_context_flush(ctx: *SkzDirectContext) void;
pub extern fn skz_gpu_direct_context_flush_surface(ctx: *SkzDirectContext, surface: *SkzSurface) void;
pub extern fn skz_gpu_direct_context_submit(ctx: *SkzDirectContext, sync_cpu: bool) bool;
pub extern fn skz_gpu_direct_context_flush_and_submit(ctx: *SkzDirectContext, sync_cpu: bool) void;
pub extern fn skz_gpu_direct_context_reset(ctx: *SkzDirectContext, backend_state: u32) void;
pub extern fn skz_gpu_direct_context_abandon(ctx: *SkzDirectContext) void;
pub extern fn skz_gpu_direct_context_release_resources_and_abandon(ctx: *SkzDirectContext) void;
pub extern fn skz_gpu_direct_context_get_resource_cache_limit(ctx: *const SkzDirectContext) usize;
pub extern fn skz_gpu_direct_context_set_resource_cache_limit(ctx: *SkzDirectContext, max_bytes: usize) void;
pub extern fn skz_gpu_direct_context_get_resource_cache_usage(ctx: *const SkzDirectContext, out_count: *i32, out_bytes: *usize) void;
pub extern fn skz_gpu_direct_context_free_gpu_resources(ctx: *SkzDirectContext) void;
pub extern fn skz_gpu_direct_context_purge_unlocked_resources(ctx: *SkzDirectContext, scratch_only: bool) void;
pub extern fn skz_gpu_direct_context_perform_deferred_cleanup(ctx: *SkzDirectContext, ms_not_used: i64, scratch_only: bool) void;
pub extern fn skz_gpu_direct_context_max_texture_size(ctx: *const SkzDirectContext) i32;
pub extern fn skz_gpu_direct_context_max_render_target_size(ctx: *const SkzDirectContext) i32;
pub extern fn skz_gpu_direct_context_max_surface_sample_count(ctx: *const SkzDirectContext, color_type: c_int) i32;
pub extern fn skz_gpu_direct_context_ref(ctx: *SkzDirectContext) void;
pub extern fn skz_gpu_direct_context_unref(ctx: *SkzDirectContext) void;

pub extern fn skz_gpu_direct_context_create_backend_texture(ctx: *SkzDirectContext, width: i32, height: i32, color_type: c_int, mipmapped: bool, renderable: bool) ?*SkzBackendTexture;
pub extern fn skz_gpu_direct_context_delete_backend_texture(ctx: *SkzDirectContext, tex: *SkzBackendTexture) void;
pub extern fn skz_gpu_backend_texture_make_metal(width: i32, height: i32, mipmapped: bool, mtl_texture: *anyopaque) ?*SkzBackendTexture;
pub extern fn skz_gpu_backend_texture_make_gl(width: i32, height: i32, mipmapped: bool, target: u32, id: u32, format: u32) ?*SkzBackendTexture;
pub extern fn skz_gpu_backend_texture_destroy(tex: *SkzBackendTexture) void;
pub extern fn skz_gpu_backend_texture_is_valid(tex: *const SkzBackendTexture) bool;
pub extern fn skz_gpu_backend_texture_width(tex: *const SkzBackendTexture) i32;
pub extern fn skz_gpu_backend_texture_height(tex: *const SkzBackendTexture) i32;
pub extern fn skz_gpu_backend_texture_has_mipmaps(tex: *const SkzBackendTexture) bool;

pub extern fn skz_gpu_surface_make_render_target(ctx: *SkzDirectContext, info: *const SkzImageInfo, sample_count: i32, origin: c_int, budgeted: bool) ?*SkzSurface;
pub extern fn skz_gpu_surface_wrap_backend_texture(ctx: *SkzDirectContext, tex: *const SkzBackendTexture, origin: c_int, sample_count: i32, color_type: c_int, cs: ?*SkzColorSpace, props: ?*const SkzSurfaceProps) ?*SkzSurface;
pub extern fn skz_gpu_surface_get_backend_texture(surface: *SkzSurface, access: c_int) ?*SkzBackendTexture;
pub extern fn skz_gpu_surface_resolve_msaa(surface: *SkzSurface) void;
pub extern fn skz_gpu_surface_wrap_gl_framebuffer(ctx: *SkzDirectContext, width: i32, height: i32, sample_count: i32, stencil_bits: i32, fbo_id: u32, gl_format: u32, origin: c_int, color_type: c_int, cs: ?*SkzColorSpace, props: ?*const SkzSurfaceProps) ?*SkzSurface;
pub extern fn skz_gpu_surface_wrap_ca_metal_layer(ctx: *SkzDirectContext, ca_metal_layer: *anyopaque, origin: c_int, sample_count: i32, color_type: c_int, cs: ?*SkzColorSpace, props: ?*const SkzSurfaceProps, out_drawable: *?*anyopaque) ?*SkzSurface;
pub extern fn skz_gpu_surface_wrap_mtk_view(ctx: *SkzDirectContext, mtk_view: *anyopaque, origin: c_int, sample_count: i32, color_type: c_int, cs: ?*SkzColorSpace, props: ?*const SkzSurfaceProps) ?*SkzSurface;
pub extern fn skz_gpu_metal_present_drawable(mtl_queue: *anyopaque, mtl_drawable: *anyopaque) void;

pub extern fn skz_gpu_image_borrow_texture(ctx: *SkzDirectContext, tex: *const SkzBackendTexture, origin: c_int, color_type: c_int, alpha_type: c_int, cs: ?*SkzColorSpace) ?*SkzImage;
pub extern fn skz_gpu_image_adopt_texture(ctx: *SkzDirectContext, tex: *const SkzBackendTexture, origin: c_int, color_type: c_int, alpha_type: c_int, cs: ?*SkzColorSpace) ?*SkzImage;
pub extern fn skz_gpu_image_texture_from_image(ctx: *SkzDirectContext, img: *const SkzImage, mipmapped: bool, budgeted: bool) ?*SkzImage;
pub extern fn skz_gpu_image_from_yuva_pixmaps(ctx: *SkzDirectContext, yuva_info: *const SkzYuvaInfo, planes: [*]const SkzYuvaPlane, plane_count: usize, build_mips: bool, limit_to_max_tex: bool, dst_cs: ?*SkzColorSpace) ?*SkzImage;

// ============================================================================
// GPU (Graphite: Metal / Vulkan / Multi-threaded Recorder / Precompile)
// ============================================================================
pub extern fn skz_graphite_is_available() bool;
pub extern fn skz_graphite_has_metal() bool;
pub extern fn skz_graphite_has_vulkan() bool;

pub extern fn skz_graphite_context_make_metal_default(opts: ?*const SkzGraphiteContextOptions) ?*SkzGraphiteContext;
pub extern fn skz_graphite_context_make_metal(mtl_device: *anyopaque, mtl_queue: *anyopaque, opts: ?*const SkzGraphiteContextOptions) ?*SkzGraphiteContext;
pub extern fn skz_graphite_context_make_vulkan(vk_instance: *anyopaque, vk_physical_device: *anyopaque, vk_device: *anyopaque, vk_queue: *anyopaque, graphics_queue_index: u32, max_api_version: u32, get_proc_ctx: ?*anyopaque, get_proc: SkzVkGetProcFn, opts: ?*const SkzGraphiteContextOptions) ?*SkzGraphiteContext;
pub extern fn skz_graphite_context_destroy(ctx: *SkzGraphiteContext) void;
pub extern fn skz_graphite_context_backend(ctx: *const SkzGraphiteContext) c_int;
pub extern fn skz_graphite_context_make_recorder(ctx: *SkzGraphiteContext, opts: ?*const SkzGraphiteRecorderOptions) ?*SkzGraphiteRecorder;
pub extern fn skz_graphite_context_make_precompile_context(ctx: *SkzGraphiteContext) ?*SkzGraphitePrecompileContext;
pub extern fn skz_graphite_context_insert_recording(ctx: *SkzGraphiteContext, info: *const SkzGraphiteInsertRecordingInfo) c_int;
pub extern fn skz_graphite_context_submit(ctx: *SkzGraphiteContext, sync_cpu: bool) bool;
pub extern fn skz_graphite_context_submit_ex(ctx: *SkzGraphiteContext, sync_cpu: bool, mark_frame_boundary: bool, frame_id: u64, finished_ctx: ?*anyopaque, finished_proc: ?SkzGraphiteFinishedFn) bool;
pub extern fn skz_graphite_context_has_unfinished_gpu_work(ctx: *const SkzGraphiteContext) bool;
pub extern fn skz_graphite_context_has_pending_gpu_work(ctx: *const SkzGraphiteContext) bool;
pub extern fn skz_graphite_context_check_async_work_completion(ctx: *SkzGraphiteContext) void;
pub extern fn skz_graphite_context_is_device_lost(ctx: *const SkzGraphiteContext) bool;
pub extern fn skz_graphite_context_max_texture_size(ctx: *const SkzGraphiteContext) i32;
pub extern fn skz_graphite_context_supports_protected_content(ctx: *const SkzGraphiteContext) bool;
pub extern fn skz_graphite_context_free_gpu_resources(ctx: *SkzGraphiteContext) void;
pub extern fn skz_graphite_context_perform_deferred_cleanup(ctx: *SkzGraphiteContext, ms_not_used: i64) void;
pub extern fn skz_graphite_context_current_budgeted_bytes(ctx: *const SkzGraphiteContext) usize;
pub extern fn skz_graphite_context_current_purgeable_bytes(ctx: *const SkzGraphiteContext) usize;
pub extern fn skz_graphite_context_max_budgeted_bytes(ctx: *const SkzGraphiteContext) usize;
pub extern fn skz_graphite_context_set_max_budgeted_bytes(ctx: *SkzGraphiteContext, max_bytes: usize) void;
pub extern fn skz_graphite_context_delete_backend_texture(ctx: *SkzGraphiteContext, tex: *const SkzGraphiteBackendTexture) void;
pub extern fn skz_graphite_context_async_rescale_and_read_pixels_surface(ctx: *SkzGraphiteContext, src: *const SkzSurface, dst_info: *const SkzImageInfo, src_rect: SkzIRect, rescale_gamma: c_int, rescale_mode: c_int, cb_ctx: ?*anyopaque, cb: SkzAsyncReadPixelsFn) void;
pub extern fn skz_graphite_context_async_rescale_and_read_pixels_image(ctx: *SkzGraphiteContext, src: *const SkzImage, dst_info: *const SkzImageInfo, src_rect: SkzIRect, rescale_gamma: c_int, rescale_mode: c_int, cb_ctx: ?*anyopaque, cb: SkzAsyncReadPixelsFn) void;
pub extern fn skz_graphite_context_async_rescale_and_read_pixels_yuv420_surface(ctx: *SkzGraphiteContext, src: *const SkzSurface, yuv_color_space: c_int, dst_cs: ?*SkzColorSpace, src_rect: SkzIRect, dst_size: SkzISize, rescale_gamma: c_int, rescale_mode: c_int, cb_ctx: ?*anyopaque, cb: SkzAsyncReadPixelsFn) void;

pub extern fn skz_graphite_recorder_destroy(rec: *SkzGraphiteRecorder) void;
pub extern fn skz_graphite_recorder_snap(rec: *SkzGraphiteRecorder) ?*SkzGraphiteRecording;
pub extern fn skz_graphite_recorder_max_texture_size(rec: *const SkzGraphiteRecorder) i32;
pub extern fn skz_graphite_recorder_make_deferred_canvas(rec: *SkzGraphiteRecorder, info: *const SkzImageInfo, tex_info: *const SkzGraphiteTextureInfo) ?*SkzCanvas;
pub extern fn skz_graphite_recorder_create_backend_texture(rec: *SkzGraphiteRecorder, width: i32, height: i32, tex_info: *const SkzGraphiteTextureInfo) ?*SkzGraphiteBackendTexture;
pub extern fn skz_graphite_recorder_update_backend_texture(rec: *SkzGraphiteRecorder, tex: *const SkzGraphiteBackendTexture, info: *const SkzImageInfo, pixels: *const anyopaque, row_bytes: usize) bool;
pub extern fn skz_graphite_recorder_delete_backend_texture(rec: *SkzGraphiteRecorder, tex: *const SkzGraphiteBackendTexture) void;
pub extern fn skz_graphite_recorder_free_gpu_resources(rec: *SkzGraphiteRecorder) void;
pub extern fn skz_graphite_recorder_perform_deferred_cleanup(rec: *SkzGraphiteRecorder, ms_not_used: i64) void;
pub extern fn skz_graphite_recorder_current_budgeted_bytes(rec: *const SkzGraphiteRecorder) usize;
pub extern fn skz_graphite_recorder_current_purgeable_bytes(rec: *const SkzGraphiteRecorder) usize;
pub extern fn skz_graphite_recorder_max_budgeted_bytes(rec: *const SkzGraphiteRecorder) usize;
pub extern fn skz_graphite_recorder_set_max_budgeted_bytes(rec: *SkzGraphiteRecorder, max_bytes: usize) void;

pub extern fn skz_graphite_recording_destroy(recording: *SkzGraphiteRecording) void;

pub extern fn skz_graphite_texture_info_make_metal(sample_count: u8, mipmapped: bool, mtl_pixel_format: u32, mtl_usage: u32, mtl_storage_mode: u32, framebuffer_only: bool) ?*SkzGraphiteTextureInfo;
pub extern fn skz_graphite_texture_info_from_mtl_texture(mtl_texture: *anyopaque) ?*SkzGraphiteTextureInfo;
pub extern fn skz_graphite_texture_info_destroy(info: *SkzGraphiteTextureInfo) void;
pub extern fn skz_graphite_texture_info_is_valid(info: *const SkzGraphiteTextureInfo) bool;
pub extern fn skz_graphite_texture_info_sample_count(info: *const SkzGraphiteTextureInfo) u8;
pub extern fn skz_graphite_texture_info_is_mipmapped(info: *const SkzGraphiteTextureInfo) bool;
pub extern fn skz_graphite_texture_info_to_string(info: *const SkzGraphiteTextureInfo) ?*SkzData;

pub extern fn skz_graphite_backend_texture_make_metal(width: i32, height: i32, mtl_texture: *anyopaque) ?*SkzGraphiteBackendTexture;
pub extern fn skz_graphite_backend_texture_get_mtl_texture(tex: *const SkzGraphiteBackendTexture) ?*anyopaque;
pub extern fn skz_graphite_backend_texture_destroy(tex: *SkzGraphiteBackendTexture) void;
pub extern fn skz_graphite_backend_texture_is_valid(tex: *const SkzGraphiteBackendTexture) bool;
pub extern fn skz_graphite_backend_texture_width(tex: *const SkzGraphiteBackendTexture) i32;
pub extern fn skz_graphite_backend_texture_height(tex: *const SkzGraphiteBackendTexture) i32;
pub extern fn skz_graphite_backend_texture_get_info(tex: *const SkzGraphiteBackendTexture) ?*SkzGraphiteTextureInfo;

pub extern fn skz_graphite_surface_make_render_target(rec: *SkzGraphiteRecorder, info: *const SkzImageInfo, mipmapped: bool, props: ?*const SkzSurfaceProps, label: ?[*:0]const u8) ?*SkzSurface;
pub extern fn skz_graphite_surface_wrap_backend_texture(rec: *SkzGraphiteRecorder, tex: *const SkzGraphiteBackendTexture, cs: ?*SkzColorSpace, props: ?*const SkzSurfaceProps, label: ?[*:0]const u8) ?*SkzSurface;
pub extern fn skz_graphite_surface_wrap_ca_metal_layer(rec: *SkzGraphiteRecorder, ca_metal_layer: *anyopaque, cs: ?*SkzColorSpace, props: ?*const SkzSurfaceProps, label: ?[*:0]const u8, out_drawable: *?*anyopaque) ?*SkzSurface;
pub extern fn skz_graphite_surface_as_image(surface: *const SkzSurface) ?*SkzImage;
pub extern fn skz_graphite_surface_as_image_copy(surface: *const SkzSurface, subset: ?*const SkzIRect, mipmapped: bool) ?*SkzImage;

pub extern fn skz_graphite_image_wrap_texture(rec: *SkzGraphiteRecorder, tex: *const SkzGraphiteBackendTexture, alpha_type: c_int, cs: ?*SkzColorSpace, origin: c_int, generate_mipmaps: bool, label: ?[*:0]const u8) ?*SkzImage;
pub extern fn skz_graphite_image_texture_from_image(rec: *SkzGraphiteRecorder, img: *const SkzImage, mipmapped: bool) ?*SkzImage;
pub extern fn skz_graphite_image_subset_texture_from(rec: *SkzGraphiteRecorder, img: *const SkzImage, subset: *const SkzIRect, mipmapped: bool) ?*SkzImage;
pub extern fn skz_graphite_image_texture_from_yuva_pixmaps(rec: *SkzGraphiteRecorder, yuva_info: *const SkzYuvaInfo, planes: [*]const SkzYuvaPlane, plane_count: usize, mipmapped: bool, limit_to_max_tex: bool, dst_cs: ?*SkzColorSpace, label: ?[*:0]const u8) ?*SkzImage;
pub extern fn skz_graphite_image_make_with_filter(rec: *SkzGraphiteRecorder, src: *SkzImage, filter: *const SkzImageFilter, subset: SkzIRect, clip_bounds: SkzIRect, out_subset: *SkzIRect, out_offset: *SkzIPoint) ?*SkzImage;

pub extern fn skz_graphite_precompile_context_destroy(pctx: *SkzGraphitePrecompileContext) void;
pub extern fn skz_graphite_precompile_context_precompile_key(pctx: *SkzGraphitePrecompileContext, serialized_key: *SkzData) bool;
pub extern fn skz_graphite_precompile_context_get_pipeline_label(pctx: *SkzGraphitePrecompileContext, serialized_key: *SkzData, out_hash: ?*u32) ?*SkzData;
pub extern fn skz_graphite_precompile_context_purge_not_used(pctx: *SkzGraphitePrecompileContext, ms_not_used: i64) void;
pub extern fn skz_graphite_precompile_default_paints(pctx: *SkzGraphitePrecompileContext, draw_type_flags: u16, props: [*]const SkzGraphiteRenderPassProps, props_count: usize, blend_modes: ?[*]const c_int, blend_mode_count: usize, dither: bool) void;
pub extern fn skz_graphite_context_sync_pipeline_data(ctx: *SkzGraphiteContext, max_size: usize) void;

pub extern fn skz_graphite_backend_semaphore_make_metal(mtl_event: *anyopaque, value: u64) ?*SkzGraphiteBackendSemaphore;
pub extern fn skz_graphite_backend_semaphore_make_vulkan(vk_semaphore: *anyopaque) ?*SkzGraphiteBackendSemaphore;
pub extern fn skz_graphite_backend_semaphore_destroy(sem: *SkzGraphiteBackendSemaphore) void;
pub extern fn skz_graphite_backend_semaphore_is_valid(sem: *const SkzGraphiteBackendSemaphore) bool;

pub extern fn skz_graphite_texture_info_make_vulkan(sample_count: u32, mipmapped: bool, vk_flags: u32, vk_format: u32, vk_tiling: u32, vk_usage: u32, vk_sharing_mode: u32, vk_aspect_mask: u32) ?*SkzGraphiteTextureInfo;
pub extern fn skz_graphite_backend_texture_make_vulkan(width: i32, height: i32, tex_info: *const SkzGraphiteTextureInfo, vk_image_layout: u32, queue_family_index: u32, vk_image: u64) ?*SkzGraphiteBackendTexture;

pub extern fn skz_graphite_image_promise_texture_from(rec: *SkzGraphiteRecorder, width: i32, height: i32, tex_info: *const SkzGraphiteTextureInfo, color_type: c_int, alpha_type: c_int, cs: ?*SkzColorSpace, origin: c_int, is_volatile: bool, fulfill_fn: SkzGraphitePromiseFulfillFn, image_release_fn: ?SkzGraphitePromiseReleaseFn, texture_release_fn: ?SkzGraphitePromiseReleaseFn, image_ctx: ?*anyopaque, label: ?[*:0]const u8) ?*SkzImage;

pub extern fn skz_graphite_paint_options_new() ?*SkzGraphitePaintOptions;
pub extern fn skz_graphite_paint_options_destroy(opts: *SkzGraphitePaintOptions) void;
pub extern fn skz_graphite_paint_options_set_shaders(opts: *SkzGraphitePaintOptions, shaders: [*]const *SkzGraphitePrecompileShader, count: usize) void;
pub extern fn skz_graphite_paint_options_set_color_filters(opts: *SkzGraphitePaintOptions, filters: [*]const *SkzGraphitePrecompileColorFilter, count: usize) void;
pub extern fn skz_graphite_paint_options_set_image_filters(opts: *SkzGraphitePaintOptions, filters: [*]const *SkzGraphitePrecompileImageFilter, count: usize) void;
pub extern fn skz_graphite_paint_options_set_blend_modes(opts: *SkzGraphitePaintOptions, blend_modes: [*]const c_int, count: usize) void;
pub extern fn skz_graphite_paint_options_set_blenders(opts: *SkzGraphitePaintOptions, blenders: [*]const *SkzGraphitePrecompileBlender, count: usize) void;
pub extern fn skz_graphite_paint_options_set_dither(opts: *SkzGraphitePaintOptions, dither: bool) void;
pub extern fn skz_graphite_paint_options_set_paint_color_is_opaque(opts: *SkzGraphitePaintOptions, is_opaque: bool) void;
pub extern fn skz_graphite_precompile(pctx: *SkzGraphitePrecompileContext, paint_opts: *const SkzGraphitePaintOptions, draw_type_flags: u16, props: [*]const SkzGraphiteRenderPassProps, props_count: usize) void;

pub extern fn skz_graphite_precompile_shader_color(cs: ?*SkzColorSpace) ?*SkzGraphitePrecompileShader;
pub extern fn skz_graphite_precompile_shader_linear_gradient(flags: u16) ?*SkzGraphitePrecompileShader;
pub extern fn skz_graphite_precompile_shader_radial_gradient(flags: u16) ?*SkzGraphitePrecompileShader;
pub extern fn skz_graphite_precompile_shader_sweep_gradient(flags: u16) ?*SkzGraphitePrecompileShader;
pub extern fn skz_graphite_precompile_shader_two_point_conical_gradient(flags: u16) ?*SkzGraphitePrecompileShader;
pub extern fn skz_graphite_precompile_shader_image(flags: u16) ?*SkzGraphitePrecompileShader;
pub extern fn skz_graphite_precompile_shader_yuv_image(flags: u16) ?*SkzGraphitePrecompileShader;
pub extern fn skz_graphite_precompile_shader_fractal_noise() ?*SkzGraphitePrecompileShader;
pub extern fn skz_graphite_precompile_shader_turbulence() ?*SkzGraphitePrecompileShader;
pub extern fn skz_graphite_precompile_shader_local_matrix(shader: *const SkzGraphitePrecompileShader, is_perspective: bool) ?*SkzGraphitePrecompileShader;
pub extern fn skz_graphite_precompile_shader_unref(shader: *SkzGraphitePrecompileShader) void;

pub extern fn skz_graphite_precompile_color_filter_blend(blend_modes: ?[*]const c_int, count: usize) ?*SkzGraphitePrecompileColorFilter;
pub extern fn skz_graphite_precompile_color_filter_matrix(clamp: bool) ?*SkzGraphitePrecompileColorFilter;
pub extern fn skz_graphite_precompile_color_filter_hsla_matrix() ?*SkzGraphitePrecompileColorFilter;
pub extern fn skz_graphite_precompile_color_filter_linear_to_srgb() ?*SkzGraphitePrecompileColorFilter;
pub extern fn skz_graphite_precompile_color_filter_srgb_to_linear() ?*SkzGraphitePrecompileColorFilter;
pub extern fn skz_graphite_precompile_color_filter_table() ?*SkzGraphitePrecompileColorFilter;
pub extern fn skz_graphite_precompile_color_filter_lighting() ?*SkzGraphitePrecompileColorFilter;
pub extern fn skz_graphite_precompile_color_filter_luma() ?*SkzGraphitePrecompileColorFilter;
pub extern fn skz_graphite_precompile_color_filter_unref(cf: *SkzGraphitePrecompileColorFilter) void;

pub extern fn skz_graphite_precompile_image_filter_blur(input: ?*SkzGraphitePrecompileImageFilter) ?*SkzGraphitePrecompileImageFilter;
pub extern fn skz_graphite_precompile_image_filter_color_filter(cf: *SkzGraphitePrecompileColorFilter, input: ?*SkzGraphitePrecompileImageFilter) ?*SkzGraphitePrecompileImageFilter;
pub extern fn skz_graphite_precompile_image_filter_blend(blend_mode: c_int, bg: ?*SkzGraphitePrecompileImageFilter, fg: ?*SkzGraphitePrecompileImageFilter) ?*SkzGraphitePrecompileImageFilter;
pub extern fn skz_graphite_precompile_image_filter_lighting(input: ?*SkzGraphitePrecompileImageFilter) ?*SkzGraphitePrecompileImageFilter;
pub extern fn skz_graphite_precompile_image_filter_morphology(input: ?*SkzGraphitePrecompileImageFilter) ?*SkzGraphitePrecompileImageFilter;
pub extern fn skz_graphite_precompile_image_filter_matrix_convolution(input: ?*SkzGraphitePrecompileImageFilter) ?*SkzGraphitePrecompileImageFilter;
pub extern fn skz_graphite_precompile_image_filter_unref(f: *SkzGraphitePrecompileImageFilter) void;

pub extern fn skz_graphite_precompile_blender_mode(blend_mode: c_int) ?*SkzGraphitePrecompileBlender;
pub extern fn skz_graphite_precompile_blender_arithmetic() ?*SkzGraphitePrecompileBlender;
pub extern fn skz_graphite_precompile_blender_unref(b: *SkzGraphitePrecompileBlender) void;

// Phase 5: Ganesh Options, Vulkan BackendTexture, SkMesh, Picture Procs, Surface.makeSurface, Image ColorSpace, HDR Gainmap
pub extern fn skz_gpu_direct_context_make_metal_default_ex(opts: ?*const SkzGpuContextOptions) ?*SkzDirectContext;
pub extern fn skz_gpu_direct_context_make_metal_ex(mtl_device: *anyopaque, mtl_queue: *anyopaque, opts: ?*const SkzGpuContextOptions) ?*SkzDirectContext;
pub extern fn skz_gpu_direct_context_make_gl_assembled_ex(ctx: ?*anyopaque, get_proc: SkzGlGetProcFn, gles: bool, opts: ?*const SkzGpuContextOptions) ?*SkzDirectContext;
pub extern fn skz_gpu_direct_context_make_vulkan_ex(vk_instance: *anyopaque, vk_physical_device: *anyopaque, vk_device: *anyopaque, vk_queue: *anyopaque, graphics_queue_index: u32, max_api_version: u32, get_proc_ctx: ?*anyopaque, get_proc: SkzVkGetProcFn, opts: ?*const SkzGpuContextOptions) ?*SkzDirectContext;
pub extern fn skz_gpu_backend_texture_make_vulkan(width: i32, height: i32, vk_image: u64, vk_image_tiling: u32, vk_image_layout: u32, vk_format: u32, vk_usage_flags: u32, sample_count: u32, level_count: u32, queue_family_index: u32) ?*SkzBackendTexture;

pub extern fn skz_surface_make_surface(surface: *SkzSurface, info: *const SkzImageInfo) ?*SkzSurface;
pub extern fn skz_image_make_color_space(img: *const SkzImage, graphite_rec: ?*SkzGraphiteRecorder, target_cs: ?*SkzColorSpace, mipmapped: bool) ?*SkzImage;
pub extern fn skz_image_make_color_type_and_color_space(img: *const SkzImage, graphite_rec: ?*SkzGraphiteRecorder, target_color_type: c_int, target_cs: ?*SkzColorSpace, mipmapped: bool) ?*SkzImage;
pub extern fn skz_image_reinterpret_color_space(img: *const SkzImage, new_cs: ?*SkzColorSpace) ?*SkzImage;

pub extern fn skz_picture_serialize_with_images(pic: *const SkzPicture, encode_images_png: bool) ?*SkzData;
pub extern fn skz_picture_deserialize_ex(data: [*]const u8, len: usize, allow_sksl: bool, decode_images: bool) ?*SkzPicture;

pub extern fn skz_mesh_spec_make(attrs: [*]const SkzMeshAttribute, attr_count: usize, vertex_stride: usize, varyings: ?[*]const SkzMeshVarying, varying_count: usize, vs: [*]const u8, vs_len: usize, fs: [*]const u8, fs_len: usize, cs: ?*SkzColorSpace, alpha_type: c_int, out_error: ?*?*SkzData) ?*SkzMeshSpec;
pub extern fn skz_mesh_spec_stride(spec: *const SkzMeshSpec) usize;
pub extern fn skz_mesh_spec_uniform_size(spec: *const SkzMeshSpec) usize;
pub extern fn skz_mesh_spec_ref(spec: *SkzMeshSpec) void;
pub extern fn skz_mesh_spec_unref(spec: *SkzMeshSpec) void;
pub extern fn skz_mesh_make_vertex_buffer(data: ?*const anyopaque, size: usize) ?*SkzMeshVertexBuffer;
pub extern fn skz_mesh_vertex_buffer_size(vb: *const SkzMeshVertexBuffer) usize;
pub extern fn skz_mesh_vertex_buffer_ref(vb: *SkzMeshVertexBuffer) void;
pub extern fn skz_mesh_vertex_buffer_unref(vb: *SkzMeshVertexBuffer) void;
pub extern fn skz_mesh_make_index_buffer(data: ?*const anyopaque, size: usize) ?*SkzMeshIndexBuffer;
pub extern fn skz_mesh_index_buffer_size(ib: *const SkzMeshIndexBuffer) usize;
pub extern fn skz_mesh_index_buffer_ref(ib: *SkzMeshIndexBuffer) void;
pub extern fn skz_mesh_index_buffer_unref(ib: *SkzMeshIndexBuffer) void;
pub extern fn skz_mesh_make(spec: *SkzMeshSpec, mode: c_int, vb: *SkzMeshVertexBuffer, vertex_count: usize, vertex_offset: usize, uniforms: ?*const SkzData, children: ?[*]const SkzRuntimeChild, child_count: usize, bounds: SkzRect, out_error: ?*?*SkzData) ?*SkzMesh;
pub extern fn skz_mesh_make_indexed(spec: *SkzMeshSpec, mode: c_int, vb: *SkzMeshVertexBuffer, vertex_count: usize, vertex_offset: usize, ib: *SkzMeshIndexBuffer, index_count: usize, index_offset: usize, uniforms: ?*const SkzData, children: ?[*]const SkzRuntimeChild, child_count: usize, bounds: SkzRect, out_error: ?*?*SkzData) ?*SkzMesh;
pub extern fn skz_mesh_is_valid(mesh: *const SkzMesh) bool;
pub extern fn skz_mesh_bounds(mesh: *const SkzMesh) SkzRect;
pub extern fn skz_mesh_destroy(mesh: *SkzMesh) void;
pub extern fn skz_canvas_draw_mesh(canvas: *SkzCanvas, mesh: *const SkzMesh, blender: ?*SkzBlender, paint: *const SkzPaint) void;

pub extern fn skz_gainmap_info_serialize(info: *const SkzGainmapInfo) ?*SkzData;
pub extern fn skz_gainmap_info_parse(data: [*]const u8, len: usize, out_info: *SkzGainmapInfo) bool;
pub extern fn skz_gainmap_info_is_ultrahdr_v1_compatible(info: *const SkzGainmapInfo) bool;
pub extern fn skz_shader_make_gainmap(base_img: *const SkzImage, base_rect: SkzRect, base_sampling: ?*const SkzSamplingOptions, gainmap_img: *const SkzImage, gainmap_rect: SkzRect, gainmap_sampling: ?*const SkzSamplingOptions, info: *const SkzGainmapInfo, dst_rect: SkzRect, dst_hdr_ratio: f32, dst_cs: ?*SkzColorSpace) ?*SkzShader;
