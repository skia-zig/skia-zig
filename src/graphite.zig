//! Skia Graphite next-generation GPU backend bindings for Zig.
//!
//! Graphite splits GPU work into three decoupled roles:
//! - `Context`: owns the GPU device/queue, global pipeline cache, and submission queue.
//! - `Recorder`: lightweight command recorder; multiple recorders can run concurrently on worker threads.
//! - `Recording`: immutable snapped command list submitted via `Context.insertRecording` + `Context.submit`.
//! - `PrecompileContext`: thread-safe ahead-of-time pipeline precompiler to eliminate runtime shader jank.

const std = @import("std");
const c = @import("c.zig");
const math = @import("math.zig");
const color_mod = @import("color.zig");
const data_mod = @import("data.zig");
const canvas_mod = @import("canvas.zig");
const image_mod = @import("image.zig");
const effects_mod = @import("effects.zig");
const gpu_mod = @import("gpu.zig");

pub const BackendApi = enum(c_int) {
    dawn = 0,
    metal = 1,
    vulkan = 2,
    mock = 3,
    unsupported = 4,
};

pub const InsertStatus = enum(c_int) {
    success = 0,
    invalid_recording = 1,
    promise_image_instantiation_failed = 2,
    add_commands_failed = 3,
    async_shader_compiles_failed = 4,
    out_of_order_recording = 5,
};

pub const PipelineCacheOp = enum(c_int) {
    adding_pipeline = 0,
    pipeline_found = 1,
};

pub const DepthStencilFlags = enum(c_int) {
    none = 0b000,
    depth = 0b001,
    stencil = 0b010,
    depth_stencil = 0b011,
};

/// Bitmask flags matching `skgpu::graphite::DrawTypeFlags` for pipeline precompilation.
pub const DrawTypeFlags = struct {
    pub const none: u16 = 0;
    pub const bitmap_text_mask: u16 = 1 << 0;
    pub const bitmap_text_lcd: u16 = 1 << 1;
    pub const bitmap_text_color: u16 = 1 << 2;
    pub const sdf_text: u16 = 1 << 3;
    pub const sdf_text_lcd: u16 = 1 << 4;
    pub const draw_vertices: u16 = 1 << 5;
    pub const circular_arc: u16 = 1 << 6;
    pub const analytic_rrect: u16 = 1 << 7;
    pub const per_edge_aa_quad: u16 = 1 << 8;
    pub const non_aa_fill_rect: u16 = 1 << 9;
    pub const simple_shape: u16 = analytic_rrect | per_edge_aa_quad | non_aa_fill_rect;
    pub const non_simple_shape: u16 = 1 << 10;
    pub const drop_shadows: u16 = 1 << 11;
};

/// Common Apple Metal constants for constructing `TextureInfo.makeMetal`.
pub const MetalPixelFormat = struct {
    pub const r8_unorm: u32 = 10;
    pub const rg8_unorm: u32 = 30;
    pub const rgba8_unorm: u32 = 70;
    pub const rgba8_unorm_srgb: u32 = 71;
    pub const bgra8_unorm: u32 = 80;
    pub const bgra8_unorm_srgb: u32 = 81;
    pub const rgb10a2_unorm: u32 = 90;
    pub const rgba16_float: u32 = 115;
};

pub const MetalTextureUsage = struct {
    pub const shader_read: u32 = 1 << 0;
    pub const shader_write: u32 = 1 << 1;
    pub const render_target: u32 = 1 << 2;
    pub const pixel_format_view: u32 = 1 << 4;
    pub const default_renderable: u32 = shader_read | render_target;
};

pub const MetalStorageMode = struct {
    pub const shared: u32 = 0;
    pub const managed: u32 = 1;
    pub const private: u32 = 2;
    pub const memoryless: u32 = 3;
};

pub const ContextOptions = struct {
    /// 0 uses Skia's default (4x MSAA); otherwise 1, 2, 4, 8, or 16.
    internal_multisample_count: u8 = 0,
    /// 0 uses Skia's default (256 MiB).
    gpu_budget_bytes: usize = 0,
    require_ordered_recordings: bool = false,
    disable_driver_correctness_workarounds: bool = false,
    set_backend_labels: bool = false,
    avoid_depth_mode: bool = false,
    /// >0 creates a FIFO thread pool `SkExecutor` for parallel pipeline compilation inside Graphite & `PrecompileContext`.
    executor_threads: i32 = 0,
    /// Optional C callback invoked when Graphite compiles/hits cached pipelines.
    /// `pipeline_data` is borrowed for the duration of the callback; copy `.bytes()` or `clone()` to retain.
    pipeline_callback_ctx: ?*anyopaque = null,
    pipeline_callback: ?c.SkzGraphitePipelineCachingFn = null,
    /// Optional `PersistentPipelineStorage` load/store callbacks to persist compiled pipeline cache across sessions.
    persistent_storage_ctx: ?*anyopaque = null,
    persistent_storage_load: ?c.SkzGraphitePipelineLoadFn = null,
    persistent_storage_store: ?c.SkzGraphitePipelineStoreFn = null,

    pub fn toC(self: ContextOptions) c.SkzGraphiteContextOptions {
        return .{
            .internal_multisample_count = self.internal_multisample_count,
            .gpu_budget_bytes = self.gpu_budget_bytes,
            .require_ordered_recordings = self.require_ordered_recordings,
            .disable_driver_correctness_workarounds = self.disable_driver_correctness_workarounds,
            .set_backend_labels = self.set_backend_labels,
            .avoid_depth_mode = self.avoid_depth_mode,
            .executor_threads = self.executor_threads,
            .pipeline_callback_ctx = self.pipeline_callback_ctx,
            .pipeline_callback = self.pipeline_callback,
            .persistent_storage_ctx = self.persistent_storage_ctx,
            .persistent_storage_load = self.persistent_storage_load,
            .persistent_storage_store = self.persistent_storage_store,
        };
    }
};

pub const RecorderOptions = struct {
    /// 0 uses Skia's default (256 MiB).
    gpu_budget_bytes: usize = 0,
    /// `null` inherits the parent `Context`'s `require_ordered_recordings`.
    require_ordered_recordings: ?bool = null,

    pub fn toC(self: RecorderOptions) c.SkzGraphiteRecorderOptions {
        return .{
            .gpu_budget_bytes = self.gpu_budget_bytes,
            .require_ordered_recordings = if (self.require_ordered_recordings) |v| (if (v) 1 else 0) else -1,
        };
    }
};

pub const InsertRecordingInfo = struct {
    recording: Recording,
    /// Target surface for drawings recorded on `Recorder.makeDeferredCanvas`.
    target_surface: ?canvas_mod.Surface = null,
    target_translation: math.IPoint = .{ .x = 0, .y = 0 },
    target_clip: math.IRect = math.IRect.empty,
    wait_semaphores: []const BackendSemaphore = &.{},
    signal_semaphores: []const BackendSemaphore = &.{},
    finished_ctx: ?*anyopaque = null,
    finished_proc: ?c.SkzGraphiteFinishedFn = null,
};

pub const RenderPassProperties = struct {
    depth_stencil: DepthStencilFlags = .depth,
    color_type: color_mod.ColorType = .rgba_8888,
    color_space: ?color_mod.ColorSpace = null,
    requires_msaa: bool = false,

    pub fn toC(self: RenderPassProperties) c.SkzGraphiteRenderPassProps {
        return .{
            .depth_stencil_flags = @backingInt(self.depth_stencil),
            .color_type = @backingInt(self.color_type),
            .color_space = if (self.color_space) |cs| cs.ptr else null,
            .requires_msaa = self.requires_msaa,
        };
    }
};

pub fn isAvailable() bool {
    return c.skz_graphite_is_available();
}

pub fn hasMetal() bool {
    return c.skz_graphite_has_metal();
}

pub fn hasVulkan() bool {
    return c.skz_graphite_has_vulkan();
}

/// Zero-copy Graphite image view sharing a `Surface`'s backing texture (`SkSurfaces::AsImage`).
pub fn surfaceAsImage(surface: canvas_mod.Surface) ?image_mod.Image {
    const p = c.skz_graphite_surface_as_image(surface.ptr) orelse return null;
    return .{ .ptr = p };
}

/// Explicit copy of a Graphite `Surface` (with optional subset & mipmaps) (`SkSurfaces::AsImageCopy`).
pub fn surfaceAsImageCopy(surface: canvas_mod.Surface, subset: ?math.IRect, mipmapped: bool) ?image_mod.Image {
    const p = c.skz_graphite_surface_as_image_copy(
        surface.ptr,
        if (subset) |*s| s else null,
        mipmapped,
    ) orelse return null;
    return .{ .ptr = p };
}

/// Graphite backend-agnostic texture properties (`skgpu::graphite::TextureInfo`).
pub const TextureInfo = struct {
    ptr: *c.SkzGraphiteTextureInfo,

    pub fn makeMetal(
        sample_count: u8,
        mipmapped: bool,
        pixel_format: u32,
        usage: u32,
        storage_mode: u32,
        framebuffer_only: bool,
    ) error{InvalidTextureInfo}!TextureInfo {
        const p = c.skz_graphite_texture_info_make_metal(
            sample_count,
            mipmapped,
            pixel_format,
            usage,
            storage_mode,
            framebuffer_only,
        ) orelse return error.InvalidTextureInfo;
        return .{ .ptr = p };
    }

    pub fn fromMetalTexture(mtl_texture: *anyopaque) error{InvalidTextureInfo}!TextureInfo {
        const p = c.skz_graphite_texture_info_from_mtl_texture(mtl_texture) orelse return error.InvalidTextureInfo;
        return .{ .ptr = p };
    }

    pub fn makeVulkan(
        sample_count: u32,
        mipmapped: bool,
        vk_flags: u32,
        vk_format: u32,
        vk_tiling: u32,
        vk_usage: u32,
        vk_sharing_mode: u32,
        vk_aspect_mask: u32,
    ) error{InvalidTextureInfo}!TextureInfo {
        const p = c.skz_graphite_texture_info_make_vulkan(
            sample_count,
            mipmapped,
            vk_flags,
            vk_format,
            vk_tiling,
            vk_usage,
            vk_sharing_mode,
            vk_aspect_mask,
        ) orelse return error.InvalidTextureInfo;
        return .{ .ptr = p };
    }

    pub fn isValid(self: TextureInfo) bool {
        return c.skz_graphite_texture_info_is_valid(self.ptr);
    }

    pub fn sampleCount(self: TextureInfo) u8 {
        return c.skz_graphite_texture_info_sample_count(self.ptr);
    }

    pub fn isMipmapped(self: TextureInfo) bool {
        return c.skz_graphite_texture_info_is_mipmapped(self.ptr);
    }

    pub fn toString(self: TextureInfo) ?data_mod.Data {
        const p = c.skz_graphite_texture_info_to_string(self.ptr) orelse return null;
        return .{ .ptr = p };
    }

    pub fn deinit(self: *TextureInfo) void {
        c.skz_graphite_texture_info_destroy(self.ptr);
        self.* = undefined;
    }
};

/// Graphite backend texture handle (`skgpu::graphite::BackendTexture`).
pub const BackendTexture = struct {
    ptr: *c.SkzGraphiteBackendTexture,

    pub fn makeMetal(w: i32, h: i32, mtl_texture: *anyopaque) error{InvalidBackendTexture}!BackendTexture {
        const p = c.skz_graphite_backend_texture_make_metal(w, h, mtl_texture) orelse
            return error.InvalidBackendTexture;
        return .{ .ptr = p };
    }

    pub fn makeVulkan(
        w: i32,
        h: i32,
        tex_info: TextureInfo,
        vk_image_layout: u32,
        queue_family_index: u32,
        vk_image: u64,
    ) error{InvalidBackendTexture}!BackendTexture {
        const p = c.skz_graphite_backend_texture_make_vulkan(
            w,
            h,
            tex_info.ptr,
            vk_image_layout,
            queue_family_index,
            vk_image,
        ) orelse return error.InvalidBackendTexture;
        return .{ .ptr = p };
    }

    pub fn getMetalTexture(self: BackendTexture) ?*anyopaque {
        return c.skz_graphite_backend_texture_get_mtl_texture(self.ptr);
    }

    pub fn isValid(self: BackendTexture) bool {
        return c.skz_graphite_backend_texture_is_valid(self.ptr);
    }

    pub fn width(self: BackendTexture) i32 {
        return c.skz_graphite_backend_texture_width(self.ptr);
    }

    pub fn height(self: BackendTexture) i32 {
        return c.skz_graphite_backend_texture_height(self.ptr);
    }

    pub fn getTextureInfo(self: BackendTexture) ?TextureInfo {
        const p = c.skz_graphite_backend_texture_get_info(self.ptr) orelse return null;
        return .{ .ptr = p };
    }

    /// Destroys only the handle wrapper. If allocated via `Recorder.createBackendTexture`,
    /// free the underlying GPU texture with `Context.deleteBackendTexture` or `Recorder.deleteBackendTexture`.
    pub fn deinit(self: *BackendTexture) void {
        c.skz_graphite_backend_texture_destroy(self.ptr);
        self.* = undefined;
    }
};

/// Graphite GPU synchronization semaphore (`skgpu::graphite::BackendSemaphore`).
pub const BackendSemaphore = struct {
    ptr: *c.SkzGraphiteBackendSemaphore,

    pub fn makeMetal(mtl_event: *anyopaque, value: u64) error{InvalidSemaphore}!BackendSemaphore {
        const p = c.skz_graphite_backend_semaphore_make_metal(mtl_event, value) orelse
            return error.InvalidSemaphore;
        return .{ .ptr = p };
    }

    pub fn makeVulkan(vk_semaphore: *anyopaque) error{InvalidSemaphore}!BackendSemaphore {
        const p = c.skz_graphite_backend_semaphore_make_vulkan(vk_semaphore) orelse
            return error.InvalidSemaphore;
        return .{ .ptr = p };
    }

    pub fn isValid(self: BackendSemaphore) bool {
        return c.skz_graphite_backend_semaphore_is_valid(self.ptr);
    }

    pub fn deinit(self: *BackendSemaphore) void {
        c.skz_graphite_backend_semaphore_destroy(self.ptr);
        self.* = undefined;
    }
};

pub const GradientPrecompileFlags = struct {
    pub const small: u16 = 1 << 1;
    pub const medium: u16 = 1 << 2;
    pub const large: u16 = 1 << 3;
    pub const all: u16 = small | medium | large;
    pub const no_large: u16 = small | medium;
};

pub const ImagePrecompileFlags = struct {
    pub const none: u16 = 0;
    pub const cubic_sampling: u16 = 1 << 1;
    pub const include_alpha_only: u16 = 1 << 2;
    pub const all: u16 = cubic_sampling | include_alpha_only;
    pub const exclude_cubic: u16 = include_alpha_only;
};

pub const YuvImagePrecompileFlags = struct {
    pub const hardware_no_swizzle: u16 = 1 << 1;
    pub const hardware: u16 = 1 << 2;
    pub const shader_based: u16 = 1 << 3;
    pub const cubic: u16 = 1 << 4;
    pub const exclude_cubic: u16 = hardware_no_swizzle | hardware | shader_based;
};

pub const PrecompileShader = struct {
    ptr: *c.SkzGraphitePrecompileShader,

    pub fn color(cs: ?color_mod.ColorSpace) ?PrecompileShader {
        const p = c.skz_graphite_precompile_shader_color(if (cs) |v| v.ptr else null) orelse return null;
        return .{ .ptr = p };
    }
    pub fn linearGradient(flags: u16) ?PrecompileShader {
        const p = c.skz_graphite_precompile_shader_linear_gradient(flags) orelse return null;
        return .{ .ptr = p };
    }
    pub fn radialGradient(flags: u16) ?PrecompileShader {
        const p = c.skz_graphite_precompile_shader_radial_gradient(flags) orelse return null;
        return .{ .ptr = p };
    }
    pub fn sweepGradient(flags: u16) ?PrecompileShader {
        const p = c.skz_graphite_precompile_shader_sweep_gradient(flags) orelse return null;
        return .{ .ptr = p };
    }
    pub fn twoPointConicalGradient(flags: u16) ?PrecompileShader {
        const p = c.skz_graphite_precompile_shader_two_point_conical_gradient(flags) orelse return null;
        return .{ .ptr = p };
    }
    pub fn image(flags: u16) ?PrecompileShader {
        const p = c.skz_graphite_precompile_shader_image(flags) orelse return null;
        return .{ .ptr = p };
    }
    pub fn yuvImage(flags: u16) ?PrecompileShader {
        const p = c.skz_graphite_precompile_shader_yuv_image(flags) orelse return null;
        return .{ .ptr = p };
    }
    pub fn fractalNoise() ?PrecompileShader {
        const p = c.skz_graphite_precompile_shader_fractal_noise() orelse return null;
        return .{ .ptr = p };
    }
    pub fn turbulence() ?PrecompileShader {
        const p = c.skz_graphite_precompile_shader_turbulence() orelse return null;
        return .{ .ptr = p };
    }
    pub fn withLocalMatrix(self: PrecompileShader, is_perspective: bool) ?PrecompileShader {
        const p = c.skz_graphite_precompile_shader_local_matrix(self.ptr, is_perspective) orelse return null;
        return .{ .ptr = p };
    }
    pub fn deinit(self: *PrecompileShader) void {
        c.skz_graphite_precompile_shader_unref(self.ptr);
        self.* = undefined;
    }
};

pub const PrecompileColorFilter = struct {
    ptr: *c.SkzGraphitePrecompileColorFilter,

    pub fn blend(modes: []const color_mod.BlendMode) ?PrecompileColorFilter {
        var buf: [32]c_int = undefined;
        const n = @min(modes.len, buf.len);
        for (0..n) |i| buf[i] = @backingInt(modes[i]);
        const p = c.skz_graphite_precompile_color_filter_blend(if (n > 0) &buf else null, n) orelse return null;
        return .{ .ptr = p };
    }
    pub fn matrix(clamp: bool) ?PrecompileColorFilter {
        const p = c.skz_graphite_precompile_color_filter_matrix(clamp) orelse return null;
        return .{ .ptr = p };
    }
    pub fn hslaMatrix() ?PrecompileColorFilter {
        const p = c.skz_graphite_precompile_color_filter_hsla_matrix() orelse return null;
        return .{ .ptr = p };
    }
    pub fn linearToSrgb() ?PrecompileColorFilter {
        const p = c.skz_graphite_precompile_color_filter_linear_to_srgb() orelse return null;
        return .{ .ptr = p };
    }
    pub fn srgbToLinear() ?PrecompileColorFilter {
        const p = c.skz_graphite_precompile_color_filter_srgb_to_linear() orelse return null;
        return .{ .ptr = p };
    }
    pub fn table() ?PrecompileColorFilter {
        const p = c.skz_graphite_precompile_color_filter_table() orelse return null;
        return .{ .ptr = p };
    }
    pub fn lighting() ?PrecompileColorFilter {
        const p = c.skz_graphite_precompile_color_filter_lighting() orelse return null;
        return .{ .ptr = p };
    }
    pub fn luma() ?PrecompileColorFilter {
        const p = c.skz_graphite_precompile_color_filter_luma() orelse return null;
        return .{ .ptr = p };
    }
    pub fn deinit(self: *PrecompileColorFilter) void {
        c.skz_graphite_precompile_color_filter_unref(self.ptr);
        self.* = undefined;
    }
};

pub const PrecompileImageFilter = struct {
    ptr: *c.SkzGraphitePrecompileImageFilter,

    pub fn blur(input: ?PrecompileImageFilter) ?PrecompileImageFilter {
        const p = c.skz_graphite_precompile_image_filter_blur(if (input) |v| v.ptr else null) orelse return null;
        return .{ .ptr = p };
    }
    pub fn colorFilter(cf: PrecompileColorFilter, input: ?PrecompileImageFilter) ?PrecompileImageFilter {
        const p = c.skz_graphite_precompile_image_filter_color_filter(cf.ptr, if (input) |v| v.ptr else null) orelse return null;
        return .{ .ptr = p };
    }
    pub fn blend(mode: color_mod.BlendMode, bg: ?PrecompileImageFilter, fg: ?PrecompileImageFilter) ?PrecompileImageFilter {
        const p = c.skz_graphite_precompile_image_filter_blend(
            @backingInt(mode),
            if (bg) |v| v.ptr else null,
            if (fg) |v| v.ptr else null,
        ) orelse return null;
        return .{ .ptr = p };
    }
    pub fn lighting(input: ?PrecompileImageFilter) ?PrecompileImageFilter {
        const p = c.skz_graphite_precompile_image_filter_lighting(if (input) |v| v.ptr else null) orelse return null;
        return .{ .ptr = p };
    }
    pub fn morphology(input: ?PrecompileImageFilter) ?PrecompileImageFilter {
        const p = c.skz_graphite_precompile_image_filter_morphology(if (input) |v| v.ptr else null) orelse return null;
        return .{ .ptr = p };
    }
    pub fn matrixConvolution(input: ?PrecompileImageFilter) ?PrecompileImageFilter {
        const p = c.skz_graphite_precompile_image_filter_matrix_convolution(if (input) |v| v.ptr else null) orelse return null;
        return .{ .ptr = p };
    }
    pub fn deinit(self: *PrecompileImageFilter) void {
        c.skz_graphite_precompile_image_filter_unref(self.ptr);
        self.* = undefined;
    }
};

pub const PrecompileBlender = struct {
    ptr: *c.SkzGraphitePrecompileBlender,

    pub fn mode(bm: color_mod.BlendMode) ?PrecompileBlender {
        const p = c.skz_graphite_precompile_blender_mode(@backingInt(bm)) orelse return null;
        return .{ .ptr = p };
    }
    pub fn arithmetic() ?PrecompileBlender {
        const p = c.skz_graphite_precompile_blender_arithmetic() orelse return null;
        return .{ .ptr = p };
    }
    pub fn deinit(self: *PrecompileBlender) void {
        c.skz_graphite_precompile_blender_unref(self.ptr);
        self.* = undefined;
    }
};

/// Combination specification for fine-grained Graphite pipeline precompilation (`skgpu::graphite::PaintOptions`).
pub const PaintOptions = struct {
    ptr: *c.SkzGraphitePaintOptions,

    pub fn init() error{SkiaFailure}!PaintOptions {
        const p = c.skz_graphite_paint_options_new() orelse return error.SkiaFailure;
        return .{ .ptr = p };
    }

    pub fn deinit(self: *PaintOptions) void {
        c.skz_graphite_paint_options_destroy(self.ptr);
        self.* = undefined;
    }

    pub fn setShaders(self: PaintOptions, shaders: []const PrecompileShader) void {
        var buf: [32]*c.SkzGraphitePrecompileShader = undefined;
        const n = @min(shaders.len, buf.len);
        for (0..n) |i| buf[i] = shaders[i].ptr;
        c.skz_graphite_paint_options_set_shaders(self.ptr, &buf, n);
    }

    pub fn setColorFilters(self: PaintOptions, filters: []const PrecompileColorFilter) void {
        var buf: [32]*c.SkzGraphitePrecompileColorFilter = undefined;
        const n = @min(filters.len, buf.len);
        for (0..n) |i| buf[i] = filters[i].ptr;
        c.skz_graphite_paint_options_set_color_filters(self.ptr, &buf, n);
    }

    pub fn setImageFilters(self: PaintOptions, filters: []const PrecompileImageFilter) void {
        var buf: [32]*c.SkzGraphitePrecompileImageFilter = undefined;
        const n = @min(filters.len, buf.len);
        for (0..n) |i| buf[i] = filters[i].ptr;
        c.skz_graphite_paint_options_set_image_filters(self.ptr, &buf, n);
    }

    pub fn setBlendModes(self: PaintOptions, modes: []const color_mod.BlendMode) void {
        var buf: [32]c_int = undefined;
        const n = @min(modes.len, buf.len);
        for (0..n) |i| buf[i] = @backingInt(modes[i]);
        c.skz_graphite_paint_options_set_blend_modes(self.ptr, &buf, n);
    }

    pub fn setBlenders(self: PaintOptions, blenders: []const PrecompileBlender) void {
        var buf: [32]*c.SkzGraphitePrecompileBlender = undefined;
        const n = @min(blenders.len, buf.len);
        for (0..n) |i| buf[i] = blenders[i].ptr;
        c.skz_graphite_paint_options_set_blenders(self.ptr, &buf, n);
    }

    pub fn setDither(self: PaintOptions, dither: bool) void {
        c.skz_graphite_paint_options_set_dither(self.ptr, dither);
    }

    pub fn setPaintColorIsOpaque(self: PaintOptions, is_opaque: bool) void {
        c.skz_graphite_paint_options_set_paint_color_is_opaque(self.ptr, is_opaque);
    }
};

/// Immutable command list produced by `Recorder.snap()` (`skgpu::graphite::Recording`).
pub const Recording = struct {
    ptr: *c.SkzGraphiteRecording,

    pub fn deinit(self: *Recording) void {
        c.skz_graphite_recording_destroy(self.ptr);
        self.* = undefined;
    }
};

/// Thread-safe pipeline precompilation helper (`skgpu::graphite::PrecompileContext`).
pub const PrecompileContext = struct {
    ptr: *c.SkzGraphitePrecompileContext,

    pub fn deinit(self: *PrecompileContext) void {
        c.skz_graphite_precompile_context_destroy(self.ptr);
        self.* = undefined;
    }

    /// Precompiles a single serialized pipeline key captured via `ContextOptions.pipeline_callback`.
    pub fn precompileKey(self: PrecompileContext, serialized_key: data_mod.Data) bool {
        return c.skz_graphite_precompile_context_precompile_key(self.ptr, serialized_key.ptr);
    }

    pub const PipelineLabel = struct {
        label: data_mod.Data,
        unique_hash: u32,
    };

    /// Decodes a human-readable label and unique hash for a serialized pipeline key.
    pub fn getPipelineLabel(self: PrecompileContext, serialized_key: data_mod.Data) ?PipelineLabel {
        var hash: u32 = 0;
        const p = c.skz_graphite_precompile_context_get_pipeline_label(self.ptr, serialized_key.ptr, &hash) orelse
            return null;
        return .{ .label = .{ .ptr = p }, .unique_hash = hash };
    }

    pub fn purgePipelinesNotUsedInMs(self: PrecompileContext, ms_not_used: i64) void {
        c.skz_graphite_precompile_context_purge_not_used(self.ptr, ms_not_used);
    }

    /// Precompiles all pipeline combinations described by `paint_opts`, `draw_type_flags`, and `render_passes`.
    pub fn precompile(
        self: PrecompileContext,
        paint_opts: PaintOptions,
        draw_type_flags: u16,
        render_passes: []const RenderPassProperties,
    ) void {
        if (render_passes.len == 0) return;
        var rp_buf: [16]c.SkzGraphiteRenderPassProps = undefined;
        const rp_count = @min(render_passes.len, rp_buf.len);
        for (0..rp_count) |i| rp_buf[i] = render_passes[i].toC();
        c.skz_graphite_precompile(self.ptr, paint_opts.ptr, draw_type_flags, &rp_buf, rp_count);
    }

    /// Ahead-of-time compiles default solid/shader pipelines for the specified draw types & render passes.
    pub fn precompileDefaultPaints(
        self: PrecompileContext,
        draw_type_flags: u16,
        render_passes: []const RenderPassProperties,
        blend_modes: []const color_mod.BlendMode,
        dither: bool,
    ) void {
        if (render_passes.len == 0) return;
        var rp_buf: [16]c.SkzGraphiteRenderPassProps = undefined;
        const rp_count = @min(render_passes.len, rp_buf.len);
        for (0..rp_count) |i| {
            rp_buf[i] = render_passes[i].toC();
        }
        var bm_buf: [32]c_int = undefined;
        const bm_count = @min(blend_modes.len, bm_buf.len);
        for (0..bm_count) |i| {
            bm_buf[i] = @backingInt(blend_modes[i]);
        }
        c.skz_graphite_precompile_default_paints(
            self.ptr,
            draw_type_flags,
            &rp_buf,
            rp_count,
            if (bm_count > 0) &bm_buf else null,
            bm_count,
            dither,
        );
    }
};

/// Per-thread GPU command recorder (`skgpu::graphite::Recorder`).
pub const Recorder = struct {
    ptr: *c.SkzGraphiteRecorder,

    pub fn deinit(self: *Recorder) void {
        c.skz_graphite_recorder_destroy(self.ptr);
        self.* = undefined;
    }

    /// Snaps all recorded commands into an immutable `Recording` for submission on `Context`.
    pub fn snap(self: Recorder) ?Recording {
        const p = c.skz_graphite_recorder_snap(self.ptr) orelse return null;
        return .{ .ptr = p };
    }

    pub fn maxTextureSize(self: Recorder) i32 {
        return c.skz_graphite_recorder_max_texture_size(self.ptr);
    }

    /// Creates a Graphite-backed offscreen render-target `Surface`.
    pub fn makeRenderTarget(
        self: Recorder,
        info: image_mod.ImageInfo,
        mipmapped: bool,
        props: ?canvas_mod.SurfaceProps,
        label: ?[*:0]const u8,
    ) error{SkiaFailure}!canvas_mod.Surface {
        const raw_info = info.toC();
        const raw_props = if (props) |p| p.toC() else null;
        const s = c.skz_graphite_surface_make_render_target(
            self.ptr,
            &raw_info,
            mipmapped,
            if (raw_props) |*rp| rp else null,
            label,
        ) orelse return error.SkiaFailure;
        return .{ .ptr = s };
    }

    /// Wraps an existing `BackendTexture` as a Graphite render-target `Surface`.
    pub fn wrapBackendTexture(
        self: Recorder,
        tex: BackendTexture,
        color_space: ?color_mod.ColorSpace,
        props: ?canvas_mod.SurfaceProps,
        label: ?[*:0]const u8,
    ) error{SkiaFailure}!canvas_mod.Surface {
        const raw_props = if (props) |p| p.toC() else null;
        const s = c.skz_graphite_surface_wrap_backend_texture(
            self.ptr,
            tex.ptr,
            if (color_space) |cs| cs.ptr else null,
            if (raw_props) |*rp| rp else null,
            label,
        ) orelse return error.SkiaFailure;
        return .{ .ptr = s };
    }

    pub const MetalLayerSurface = struct {
        surface: canvas_mod.Surface,
        /// Retained `CAMetalDrawable` handle; pass to `gpu.presentMetalDrawable(mtl_queue, drawable)` after `Context.submit`.
        drawable: *anyopaque,
    };

    /// Acquires `[ca_metal_layer nextDrawable]` and wraps it as a Graphite `Surface`.
    pub fn wrapCAMetalLayer(
        self: Recorder,
        ca_metal_layer: *anyopaque,
        color_space: ?color_mod.ColorSpace,
        props: ?canvas_mod.SurfaceProps,
        label: ?[*:0]const u8,
    ) error{SkiaFailure}!MetalLayerSurface {
        const raw_props = if (props) |p| p.toC() else null;
        var out_drawable: ?*anyopaque = null;
        const s = c.skz_graphite_surface_wrap_ca_metal_layer(
            self.ptr,
            ca_metal_layer,
            if (color_space) |cs| cs.ptr else null,
            if (raw_props) |*rp| rp else null,
            label,
            &out_drawable,
        ) orelse return error.SkiaFailure;
        return .{
            .surface = .{ .ptr = s },
            .drawable = out_drawable orelse return error.SkiaFailure,
        };
    }

    /// Returns a deferred `Canvas` whose target surface is supplied later at `Context.insertRecording`.
    /// Valid until the next `snap()`.
    pub fn makeDeferredCanvas(self: Recorder, info: image_mod.ImageInfo, tex_info: TextureInfo) ?canvas_mod.Canvas {
        const raw_info = info.toC();
        const cv = c.skz_graphite_recorder_make_deferred_canvas(self.ptr, &raw_info, tex_info.ptr) orelse return null;
        return .{ .ptr = cv };
    }

    pub fn createBackendTexture(self: Recorder, w: i32, h: i32, tex_info: TextureInfo) error{SkiaFailure}!BackendTexture {
        const p = c.skz_graphite_recorder_create_backend_texture(self.ptr, w, h, tex_info.ptr) orelse
            return error.SkiaFailure;
        return .{ .ptr = p };
    }

    pub fn updateBackendTexture(self: Recorder, tex: BackendTexture, pixmap: image_mod.Pixmap) bool {
        const raw_info = pixmap.info.toC();
        return c.skz_graphite_recorder_update_backend_texture(
            self.ptr,
            tex.ptr,
            &raw_info,
            pixmap.pixels.ptr,
            pixmap.row_bytes,
        );
    }

    pub fn deleteBackendTexture(self: Recorder, tex: *BackendTexture) void {
        c.skz_graphite_recorder_delete_backend_texture(self.ptr, tex.ptr);
        c.skz_graphite_backend_texture_destroy(tex.ptr);
        tex.* = undefined;
    }

    pub fn wrapTextureAsImage(
        self: Recorder,
        tex: BackendTexture,
        alpha_type: color_mod.AlphaType,
        color_space: ?color_mod.ColorSpace,
        origin: gpu_mod.SurfaceOrigin,
        generate_mipmaps: bool,
        label: ?[*:0]const u8,
    ) ?image_mod.Image {
        const p = c.skz_graphite_image_wrap_texture(
            self.ptr,
            tex.ptr,
            @backingInt(alpha_type),
            if (color_space) |cs| cs.ptr else null,
            @backingInt(origin),
            generate_mipmaps,
            label,
        ) orelse return null;
        return .{ .ptr = p };
    }

    /// Uploads a raster `Image` into a Graphite GPU texture via this `Recorder`.
    pub fn textureFromImage(self: Recorder, img: image_mod.Image, mipmapped: bool) ?image_mod.Image {
        const p = c.skz_graphite_image_texture_from_image(self.ptr, img.ptr, mipmapped) orelse return null;
        return .{ .ptr = p };
    }

    /// Creates a zero-copy Graphite Promise Image whose backing `BackendTexture` is supplied lazily at `Context.insertRecording`.
    /// `fulfill_fn` returns a `BackendTexture.ptr` (whose C handle wrapper is consumed by Skia; the underlying GPU texture stays owned by caller until `texture_release_fn` fires).
    pub fn promiseTextureFrom(
        self: Recorder,
        w: i32,
        h: i32,
        tex_info: TextureInfo,
        color_type: color_mod.ColorType,
        alpha_type: color_mod.AlphaType,
        color_space: ?color_mod.ColorSpace,
        origin: gpu_mod.SurfaceOrigin,
        is_volatile: bool,
        fulfill_fn: c.SkzGraphitePromiseFulfillFn,
        image_release_fn: ?c.SkzGraphitePromiseReleaseFn,
        texture_release_fn: ?c.SkzGraphitePromiseReleaseFn,
        image_ctx: ?*anyopaque,
        label: ?[*:0]const u8,
    ) ?image_mod.Image {
        const p = c.skz_graphite_image_promise_texture_from(
            self.ptr,
            w,
            h,
            tex_info.ptr,
            @backingInt(color_type),
            @backingInt(alpha_type),
            if (color_space) |cs| cs.ptr else null,
            @backingInt(origin),
            is_volatile,
            fulfill_fn,
            image_release_fn,
            texture_release_fn,
            image_ctx,
            label,
        ) orelse return null;
        return .{ .ptr = p };
    }

    pub fn subsetTextureFrom(self: Recorder, img: image_mod.Image, subset: math.IRect, mipmapped: bool) ?image_mod.Image {
        const p = c.skz_graphite_image_subset_texture_from(self.ptr, img.ptr, &subset, mipmapped) orelse return null;
        return .{ .ptr = p };
    }

    /// Creates a planar YUV/YUVA GPU `Image` from CPU plane `Pixmap`s (I420, NV12, etc.).
    pub fn textureFromYuvaPixmaps(
        self: Recorder,
        yuva_info: gpu_mod.YuvaInfo,
        planes: []const image_mod.Pixmap,
        mipmapped: bool,
        limit_to_max_tex: bool,
        dst_cs: ?color_mod.ColorSpace,
        label: ?[*:0]const u8,
    ) ?image_mod.Image {
        if (planes.len == 0 or planes.len > 4) return null;
        var raw_planes: [4]c.SkzYuvaPlane = undefined;
        for (planes, 0..) |pm, i| {
            raw_planes[i] = .{
                .info = pm.info.toC(),
                .pixels = pm.pixels.ptr,
                .row_bytes = pm.row_bytes,
            };
        }
        const raw_info = yuva_info.toC();
        const p = c.skz_graphite_image_texture_from_yuva_pixmaps(
            self.ptr,
            &raw_info,
            &raw_planes,
            planes.len,
            mipmapped,
            limit_to_max_tex,
            if (dst_cs) |cs| cs.ptr else null,
            label,
        ) orelse return null;
        return .{ .ptr = p };
    }

    /// Applies an `ImageFilter` on the GPU using this `Recorder`.
    pub fn makeImageWithFilter(
        self: Recorder,
        src: image_mod.Image,
        filter: effects_mod.ImageFilter,
        subset: math.IRect,
        clip_bounds: math.IRect,
    ) ?image_mod.Image.FilteredImage {
        var out_sub: math.IRect = undefined;
        var out_off: math.IPoint = undefined;
        const p = c.skz_graphite_image_make_with_filter(
            self.ptr,
            src.ptr,
            filter.ptr,
            subset,
            clip_bounds,
            &out_sub,
            &out_off,
        ) orelse return null;
        return .{
            .image = .{ .ptr = p },
            .out_subset = out_sub,
            .offset = out_off,
        };
    }

    pub fn freeGpuResources(self: Recorder) void {
        c.skz_graphite_recorder_free_gpu_resources(self.ptr);
    }

    pub fn performDeferredCleanup(self: Recorder, ms_not_used: i64) void {
        c.skz_graphite_recorder_perform_deferred_cleanup(self.ptr, ms_not_used);
    }

    pub fn currentBudgetedBytes(self: Recorder) usize {
        return c.skz_graphite_recorder_current_budgeted_bytes(self.ptr);
    }

    pub fn currentPurgeableBytes(self: Recorder) usize {
        return c.skz_graphite_recorder_current_purgeable_bytes(self.ptr);
    }

    pub fn maxBudgetedBytes(self: Recorder) usize {
        return c.skz_graphite_recorder_max_budgeted_bytes(self.ptr);
    }

    pub fn setMaxBudgetedBytes(self: Recorder, max_bytes: usize) void {
        c.skz_graphite_recorder_set_max_budgeted_bytes(self.ptr, max_bytes);
    }
};

/// Main Graphite GPU context (`skgpu::graphite::Context`).
pub const Context = struct {
    ptr: *c.SkzGraphiteContext,

    /// Creates a Graphite Metal `Context` using the system default `MTLDevice` and a fresh `MTLCommandQueue`.
    pub fn makeMetalDefault(opts: ContextOptions) error{GpuUnavailable}!Context {
        const raw_opts = opts.toC();
        const p = c.skz_graphite_context_make_metal_default(&raw_opts) orelse return error.GpuUnavailable;
        return .{ .ptr = p };
    }

    /// Creates a Graphite Metal `Context` from caller-managed `id<MTLDevice>` and `id<MTLCommandQueue>`.
    pub fn makeMetal(mtl_device: *anyopaque, mtl_queue: *anyopaque, opts: ContextOptions) error{GpuUnavailable}!Context {
        const raw_opts = opts.toC();
        const p = c.skz_graphite_context_make_metal(mtl_device, mtl_queue, &raw_opts) orelse return error.GpuUnavailable;
        return .{ .ptr = p };
    }

    /// Creates a Graphite Vulkan `Context` from caller-managed Vulkan handles.
    pub fn makeVulkan(
        vk_instance: *anyopaque,
        vk_physical_device: *anyopaque,
        vk_device: *anyopaque,
        vk_queue: *anyopaque,
        graphics_queue_index: u32,
        max_api_version: u32,
        get_proc_ctx: ?*anyopaque,
        get_proc: gpu_mod.VkGetProcFn,
        opts: ContextOptions,
    ) error{GpuUnavailable}!Context {
        const raw_opts = opts.toC();
        const p = c.skz_graphite_context_make_vulkan(
            vk_instance,
            vk_physical_device,
            vk_device,
            vk_queue,
            graphics_queue_index,
            max_api_version,
            get_proc_ctx,
            get_proc,
            &raw_opts,
        ) orelse return error.GpuUnavailable;
        return .{ .ptr = p };
    }

    pub fn deinit(self: *Context) void {
        c.skz_graphite_context_destroy(self.ptr);
        self.* = undefined;
    }

    pub fn backend(self: Context) BackendApi {
        return @fromBackingInt(c.skz_graphite_context_backend(self.ptr));
    }

    /// Creates a new `Recorder`. Safe to call from worker threads for parallel command recording.
    pub fn makeRecorder(self: Context, opts: RecorderOptions) error{SkiaFailure}!Recorder {
        const raw_opts = opts.toC();
        const p = c.skz_graphite_context_make_recorder(self.ptr, &raw_opts) orelse return error.SkiaFailure;
        return .{ .ptr = p };
    }

    /// Creates a `PrecompileContext` that can be moved to a background thread for pipeline precompilation.
    pub fn makePrecompileContext(self: Context) error{SkiaFailure}!PrecompileContext {
        const p = c.skz_graphite_context_make_precompile_context(self.ptr) orelse return error.SkiaFailure;
        return .{ .ptr = p };
    }

    pub fn insertRecording(self: Context, info: InsertRecordingInfo) InsertStatus {
        var wait_buf: [16]*const c.SkzGraphiteBackendSemaphore = undefined;
        const wait_n = @min(info.wait_semaphores.len, wait_buf.len);
        for (0..wait_n) |i| wait_buf[i] = info.wait_semaphores[i].ptr;

        var sig_buf: [16]*const c.SkzGraphiteBackendSemaphore = undefined;
        const sig_n = @min(info.signal_semaphores.len, sig_buf.len);
        for (0..sig_n) |i| sig_buf[i] = info.signal_semaphores[i].ptr;

        const raw = c.SkzGraphiteInsertRecordingInfo{
            .recording = info.recording.ptr,
            .target_surface = if (info.target_surface) |s| s.ptr else null,
            .target_translation = info.target_translation,
            .target_clip = info.target_clip,
            .wait_semaphores = if (wait_n > 0) &wait_buf else null,
            .wait_semaphore_count = wait_n,
            .signal_semaphores = if (sig_n > 0) &sig_buf else null,
            .signal_semaphore_count = sig_n,
            .finished_ctx = info.finished_ctx,
            .finished_proc = info.finished_proc,
        };
        return @fromBackingInt(c.skz_graphite_context_insert_recording(self.ptr, &raw));
    }

    /// Persists compiled GPU pipeline data into the `PersistentPipelineStorage` callbacks supplied via `ContextOptions`.
    pub fn syncPipelineData(self: Context, max_size: usize) void {
        c.skz_graphite_context_sync_pipeline_data(self.ptr, max_size);
    }

    pub fn submit(self: Context, sync_cpu: bool) bool {
        return c.skz_graphite_context_submit(self.ptr, sync_cpu);
    }

    pub fn submitEx(
        self: Context,
        sync_cpu: bool,
        mark_frame_boundary: bool,
        frame_id: u64,
        finished_ctx: ?*anyopaque,
        finished_proc: ?c.SkzGraphiteFinishedFn,
    ) bool {
        return c.skz_graphite_context_submit_ex(
            self.ptr,
            sync_cpu,
            mark_frame_boundary,
            frame_id,
            finished_ctx,
            finished_proc,
        );
    }

    pub fn hasUnfinishedGpuWork(self: Context) bool {
        return c.skz_graphite_context_has_unfinished_gpu_work(self.ptr);
    }

    pub fn hasPendingGpuWork(self: Context) bool {
        return c.skz_graphite_context_has_pending_gpu_work(self.ptr);
    }

    pub fn checkAsyncWorkCompletion(self: Context) void {
        c.skz_graphite_context_check_async_work_completion(self.ptr);
    }

    pub fn isDeviceLost(self: Context) bool {
        return c.skz_graphite_context_is_device_lost(self.ptr);
    }

    pub fn maxTextureSize(self: Context) i32 {
        return c.skz_graphite_context_max_texture_size(self.ptr);
    }

    pub fn supportsProtectedContent(self: Context) bool {
        return c.skz_graphite_context_supports_protected_content(self.ptr);
    }

    pub fn freeGpuResources(self: Context) void {
        c.skz_graphite_context_free_gpu_resources(self.ptr);
    }

    pub fn performDeferredCleanup(self: Context, ms_not_used: i64) void {
        c.skz_graphite_context_perform_deferred_cleanup(self.ptr, ms_not_used);
    }

    pub fn currentBudgetedBytes(self: Context) usize {
        return c.skz_graphite_context_current_budgeted_bytes(self.ptr);
    }

    pub fn currentPurgeableBytes(self: Context) usize {
        return c.skz_graphite_context_current_purgeable_bytes(self.ptr);
    }

    pub fn maxBudgetedBytes(self: Context) usize {
        return c.skz_graphite_context_max_budgeted_bytes(self.ptr);
    }

    pub fn setMaxBudgetedBytes(self: Context, max_bytes: usize) void {
        c.skz_graphite_context_set_max_budgeted_bytes(self.ptr, max_bytes);
    }

    pub fn deleteBackendTexture(self: Context, tex: *BackendTexture) void {
        c.skz_graphite_context_delete_backend_texture(self.ptr, tex.ptr);
        c.skz_graphite_backend_texture_destroy(tex.ptr);
        tex.* = undefined;
    }

    fn makeAsyncTrampoline(comptime CtxPtr: type, comptime callback: fn (CtxPtr, ?canvas_mod.AsyncReadPlanes) void) c.SkzAsyncReadPixelsFn {
        return struct {
            fn thunk(raw_ctx: ?*anyopaque, plane_count: i32, plane_data: ?[*]const ?*const anyopaque, plane_row_bytes: ?[*]const usize) callconv(.c) void {
                const typed_ctx: CtxPtr = @ptrCast(@alignCast(raw_ctx));
                if (plane_count <= 0 or plane_data == null or plane_row_bytes == null) {
                    callback(typed_ctx, null);
                    return;
                }
                const count: usize = @min(@as(usize, @intCast(plane_count)), 4);
                var result = canvas_mod.AsyncReadPlanes{
                    .plane_count = count,
                    .data = @splat(null),
                    .row_bytes = @splat(0),
                };
                for (0..count) |i| {
                    result.data[i] = if (plane_data.?[i]) |p| @ptrCast(p) else null;
                    result.row_bytes[i] = plane_row_bytes.?[i];
                }
                callback(typed_ctx, result);
            }
        }.thunk;
    }

    /// Schedules asynchronous GPU readback from a Graphite `Surface`.
    /// Trigger completion with `self.submit(true)` or poll with `self.checkAsyncWorkCompletion()`.
    /// `context` must be a pointer whose pointee remains alive until the callback fires.
    pub fn asyncRescaleAndReadPixelsSurface(
        self: Context,
        surface: canvas_mod.Surface,
        dst_info: image_mod.ImageInfo,
        src_rect: math.IRect,
        rescale_gamma: canvas_mod.RescaleGamma,
        rescale_mode: canvas_mod.RescaleMode,
        context: anytype,
        comptime callback: fn (@TypeOf(context), ?canvas_mod.AsyncReadPlanes) void,
    ) void {
        const CtxPtr = @TypeOf(context);
        comptime if (@typeInfo(CtxPtr) != .pointer) {
            @compileError("asyncRescaleAndReadPixelsSurface context must be a pointer whose pointee outlives Context.submit()");
        };
        const raw_dst = dst_info.toC();
        c.skz_graphite_context_async_rescale_and_read_pixels_surface(
            self.ptr,
            surface.ptr,
            &raw_dst,
            src_rect,
            @backingInt(rescale_gamma),
            @backingInt(rescale_mode),
            @ptrCast(context),
            makeAsyncTrampoline(CtxPtr, callback),
        );
    }

    /// Schedules asynchronous GPU readback from a Graphite `Image`.
    pub fn asyncRescaleAndReadPixelsImage(
        self: Context,
        img: image_mod.Image,
        dst_info: image_mod.ImageInfo,
        src_rect: math.IRect,
        rescale_gamma: canvas_mod.RescaleGamma,
        rescale_mode: canvas_mod.RescaleMode,
        context: anytype,
        comptime callback: fn (@TypeOf(context), ?canvas_mod.AsyncReadPlanes) void,
    ) void {
        const CtxPtr = @TypeOf(context);
        comptime if (@typeInfo(CtxPtr) != .pointer) {
            @compileError("asyncRescaleAndReadPixelsImage context must be a pointer whose pointee outlives Context.submit()");
        };
        const raw_dst = dst_info.toC();
        c.skz_graphite_context_async_rescale_and_read_pixels_image(
            self.ptr,
            img.ptr,
            &raw_dst,
            src_rect,
            @backingInt(rescale_gamma),
            @backingInt(rescale_mode),
            @ptrCast(context),
            makeAsyncTrampoline(CtxPtr, callback),
        );
    }

    /// Schedules asynchronous GPU RGB->YUV420 planar readback (Y, U, V) from a Graphite `Surface`.
    pub fn asyncRescaleAndReadPixelsYuv420(
        self: Context,
        surface: canvas_mod.Surface,
        yuv_cs: gpu_mod.YuvColorSpace,
        dst_cs: ?color_mod.ColorSpace,
        src_rect: math.IRect,
        dst_size: math.ISize,
        rescale_gamma: canvas_mod.RescaleGamma,
        rescale_mode: canvas_mod.RescaleMode,
        context: anytype,
        comptime callback: fn (@TypeOf(context), ?canvas_mod.AsyncReadPlanes) void,
    ) void {
        const CtxPtr = @TypeOf(context);
        comptime if (@typeInfo(CtxPtr) != .pointer) {
            @compileError("asyncRescaleAndReadPixelsYuv420 context must be a pointer whose pointee outlives Context.submit()");
        };
        c.skz_graphite_context_async_rescale_and_read_pixels_yuv420_surface(
            self.ptr,
            surface.ptr,
            @backingInt(yuv_cs),
            if (dst_cs) |cs| cs.ptr else null,
            src_rect,
            dst_size,
            @backingInt(rescale_gamma),
            @backingInt(rescale_mode),
            @ptrCast(context),
            makeAsyncTrampoline(CtxPtr, callback),
        );
    }

    const SyncCopyState = struct {
        dst: []u8,
        dst_row_bytes: usize,
        copy_row_bytes: usize,
        height: usize,
        ok: bool = false,

        fn onRead(state: *@This(), planes: ?canvas_mod.AsyncReadPlanes) void {
            const pl = planes orelse return;
            if (pl.plane_count < 1 or pl.data[0] == null) return;
            const src_base = pl.data[0].?;
            const src_rb = pl.row_bytes[0];
            for (0..state.height) |row| {
                const src_slice = src_base[row * src_rb .. row * src_rb + state.copy_row_bytes];
                const dst_slice = state.dst[row * state.dst_row_bytes .. row * state.dst_row_bytes + state.copy_row_bytes];
                @memcpy(dst_slice, src_slice);
            }
            state.ok = true;
        }
    };

    /// Synchronous convenience readback from a Graphite `Surface` into CPU memory.
    /// Internally schedules `asyncRescaleAndReadPixelsSurface` and calls `submit(true)`.
    pub fn readSurfacePixels(
        self: Context,
        surface: canvas_mod.Surface,
        dst_info: image_mod.ImageInfo,
        dst_pixels: []u8,
        dst_row_bytes: usize,
        src_x: i32,
        src_y: i32,
    ) bool {
        if (dst_info.width <= 0 or dst_info.height <= 0) return false;
        const copy_rb = dst_info.minRowBytes();
        if (dst_row_bytes < copy_rb) return false;
        if (dst_pixels.len < dst_info.computeByteSize(dst_row_bytes)) return false;

        var state = SyncCopyState{
            .dst = dst_pixels,
            .dst_row_bytes = dst_row_bytes,
            .copy_row_bytes = copy_rb,
            .height = @intCast(dst_info.height),
        };
        const src_rect = math.IRect.fromXYWH(src_x, src_y, dst_info.width, dst_info.height);
        self.asyncRescaleAndReadPixelsSurface(surface, dst_info, src_rect, .src, .nearest, &state, SyncCopyState.onRead);
        _ = self.submit(true);
        return state.ok;
    }

    /// Synchronous convenience readback from a Graphite `Image` into CPU memory.
    pub fn readImagePixels(
        self: Context,
        img: image_mod.Image,
        dst_info: image_mod.ImageInfo,
        dst_pixels: []u8,
        dst_row_bytes: usize,
        src_x: i32,
        src_y: i32,
    ) bool {
        if (dst_info.width <= 0 or dst_info.height <= 0) return false;
        const copy_rb = dst_info.minRowBytes();
        if (dst_row_bytes < copy_rb) return false;
        if (dst_pixels.len < dst_info.computeByteSize(dst_row_bytes)) return false;

        var state = SyncCopyState{
            .dst = dst_pixels,
            .dst_row_bytes = dst_row_bytes,
            .copy_row_bytes = copy_rb,
            .height = @intCast(dst_info.height),
        };
        const src_rect = math.IRect.fromXYWH(src_x, src_y, dst_info.width, dst_info.height);
        self.asyncRescaleAndReadPixelsImage(img, dst_info, src_rect, .src, .nearest, &state, SyncCopyState.onRead);
        _ = self.submit(true);
        return state.ok;
    }

    /// Convenience helper: reads back a Graphite `Surface` synchronously and encodes it to PNG.
    pub fn encodeSurfacePng(
        self: Context,
        allocator: std.mem.Allocator,
        surface: canvas_mod.Surface,
        zlib_level: i32,
    ) !data_mod.Data {
        const w = surface.width();
        const h = surface.height();
        const info = image_mod.ImageInfo.makeRgba8888(w, h, .premul);
        const rb = info.minRowBytes();
        const buf = try allocator.alloc(u8, info.computeByteSize(rb));
        defer allocator.free(buf);
        if (!self.readSurfacePixels(surface, info, buf, rb, 0, 0)) return error.ReadPixelsFailed;
        var raster = try image_mod.Image.fromRasterCopy(image_mod.Pixmap.init(info, buf, rb));
        defer raster.deinit();
        return raster.encodePng(null, zlib_level);
    }
};
