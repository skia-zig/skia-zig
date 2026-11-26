const std = @import("std");
const c = @import("c.zig");
const color_mod = @import("color.zig");
const canvas_mod = @import("canvas.zig");
const image_mod = @import("image.zig");

pub const SurfaceOrigin = enum(c_int) {
    top_left = 0,
    bottom_left = 1,
};

pub const BackendHandleAccess = enum(c_int) {
    flush_read = 0,
    flush_write = 1,
    discard_write = 2,
};

pub const YuvPlaneConfig = enum(c_int) {
    unknown = 0,
    y_u_v = 1,
    y_v_u = 2,
    y_uv = 3,
    y_vu = 4,
    yuv = 5,
    uyv = 6,
    y_u_v_a = 7,
    y_v_u_a = 8,
    y_uv_a = 9,
    y_vu_a = 10,
    yuva = 11,
    uyva = 12,
};

pub const YuvSubsampling = enum(c_int) {
    unknown = 0,
    s444 = 1,
    s422 = 2,
    s420 = 3,
    s440 = 4,
    s411 = 5,
    s410 = 6,
};

pub const YuvColorSpace = enum(c_int) {
    jpeg_full = 0,
    rec601_limited = 1,
    rec709_full = 2,
    rec709_limited = 3,
    bt2020_8bit_full = 4,
    bt2020_8bit_limited = 5,
    bt2020_10bit_full = 6,
    bt2020_10bit_limited = 7,
    identity = 28,
};

pub const YuvaInfo = struct {
    width: i32,
    height: i32,
    plane_config: YuvPlaneConfig,
    subsampling: YuvSubsampling,
    yuv_color_space: YuvColorSpace,
    origin: color_mod.EncodedOrigin = .top_left,

    pub fn toC(self: YuvaInfo) c.SkzYuvaInfo {
        return .{
            .width = self.width,
            .height = self.height,
            .plane_config = @backingInt(self.plane_config),
            .subsampling = @backingInt(self.subsampling),
            .yuv_color_space = @backingInt(self.yuv_color_space),
            .origin = @backingInt(self.origin),
        };
    }
};

pub const GlGetProcFn = c.SkzGlGetProcFn;
pub const VkGetProcFn = c.SkzVkGetProcFn;
pub const CacheLoadFn = c.SkzGpuCacheLoadFn;
pub const CacheStoreFn = c.SkzGpuCacheStoreFn;

pub const ShaderCacheStrategy = enum(c_int) {
    sksl = 0,
    backend_source = 1,
    backend_binary = 2,
};

pub const ContextOptions = struct {
    /// >0 enables an internal FIFO thread pool `SkExecutor` for Ganesh background tasks.
    executor_threads: i32 = 0,
    glyph_cache_texture_maximum_bytes: usize = 0,
    minimum_staging_buffer_size: usize = 0,
    max_texture_size_override: i32 = 0,
    avoid_stencil_buffers: bool = false,
    allow_path_mask_caching: bool = true,
    shader_cache_strategy: ShaderCacheStrategy = .backend_binary,
    cache_ctx: ?*anyopaque = null,
    cache_load: ?CacheLoadFn = null,
    cache_store: ?CacheStoreFn = null,

    pub fn toC(self: ContextOptions) c.SkzGpuContextOptions {
        return .{
            .executor_threads = self.executor_threads,
            .glyph_cache_texture_maximum_bytes = self.glyph_cache_texture_maximum_bytes,
            .minimum_staging_buffer_size = self.minimum_staging_buffer_size,
            .max_texture_size_override = self.max_texture_size_override,
            .avoid_stencil_buffers = self.avoid_stencil_buffers,
            .allow_path_mask_caching = self.allow_path_mask_caching,
            .shader_cache_strategy = @backingInt(self.shader_cache_strategy),
            .cache_ctx = self.cache_ctx,
            .cache_load = self.cache_load,
            .cache_store = self.cache_store,
        };
    }
};

pub fn hasMetal() bool {
    return c.skz_gpu_has_metal();
}

pub fn hasVulkan() bool {
    return c.skz_gpu_has_vulkan();
}

pub fn hasGl() bool {
    return c.skz_gpu_has_gl();
}

/// GPU backend texture handle (`GrBackendTexture`).
/// If created via `DirectContext.createBackendTexture`, free GPU memory with `ctx.deleteBackendTexture(&tex)`.
/// If wrapping an external texture (`makeMetal`) or after `adoptTextureFrom`, free only the handle wrapper with `tex.deinit()`.
pub const BackendTexture = struct {
    ptr: *c.SkzBackendTexture,

    pub fn makeMetal(w: i32, h: i32, mipmapped: bool, mtl_texture: *anyopaque) error{InvalidBackendTexture}!BackendTexture {
        const p = c.skz_gpu_backend_texture_make_metal(w, h, mipmapped, mtl_texture) orelse
            return error.InvalidBackendTexture;
        return .{ .ptr = p };
    }

    pub fn makeGl(w: i32, h: i32, mipmapped: bool, target: u32, id: u32, format: u32) error{InvalidBackendTexture}!BackendTexture {
        const p = c.skz_gpu_backend_texture_make_gl(w, h, mipmapped, target, id, format) orelse
            return error.InvalidBackendTexture;
        return .{ .ptr = p };
    }

    pub fn makeVulkan(
        w: i32,
        h: i32,
        vk_image: u64,
        vk_image_tiling: u32,
        vk_image_layout: u32,
        vk_format: u32,
        vk_usage_flags: u32,
        sample_count: u32,
        level_count: u32,
        queue_family_index: u32,
    ) error{InvalidBackendTexture}!BackendTexture {
        const p = c.skz_gpu_backend_texture_make_vulkan(
            w,
            h,
            vk_image,
            vk_image_tiling,
            vk_image_layout,
            vk_format,
            vk_usage_flags,
            sample_count,
            level_count,
            queue_family_index,
        ) orelse return error.InvalidBackendTexture;
        return .{ .ptr = p };
    }

    pub fn isValid(self: BackendTexture) bool {
        return c.skz_gpu_backend_texture_is_valid(self.ptr);
    }

    pub fn width(self: BackendTexture) i32 {
        return c.skz_gpu_backend_texture_width(self.ptr);
    }

    pub fn height(self: BackendTexture) i32 {
        return c.skz_gpu_backend_texture_height(self.ptr);
    }

    pub fn hasMipmaps(self: BackendTexture) bool {
        return c.skz_gpu_backend_texture_has_mipmaps(self.ptr);
    }

    /// Destroys the handle wrapper without deleting the underlying GPU allocation.
    pub fn deinit(self: *BackendTexture) void {
        c.skz_gpu_backend_texture_destroy(self.ptr);
        self.* = undefined;
    }
};

/// Presents and releases a `CAMetalDrawable` returned by `DirectContext.wrapCAMetalLayer`.
pub fn presentMetalDrawable(mtl_queue: *anyopaque, mtl_drawable: *anyopaque) void {
    c.skz_gpu_metal_present_drawable(mtl_queue, mtl_drawable);
}

/// Retrieves the underlying `BackendTexture` of a GPU-backed `Surface` (free handle wrapper with `tex.deinit()`).
pub fn surfaceGetBackendTexture(surface: canvas_mod.Surface, access: BackendHandleAccess) ?BackendTexture {
    const p = c.skz_gpu_surface_get_backend_texture(surface.ptr, @backingInt(access)) orelse return null;
    return .{ .ptr = p };
}

/// Inserts an MSAA resolve command for a multi-sampled GPU `Surface`.
pub fn surfaceResolveMsaa(surface: canvas_mod.Surface) void {
    c.skz_gpu_surface_resolve_msaa(surface.ptr);
}

/// GPU Ganesh `GrDirectContext` (supports Metal on macOS/iOS, OpenGL, and Vulkan).
pub const DirectContext = struct {
    ptr: *c.SkzDirectContext,

    /// Creates a Metal `DirectContext` using the system default `MTLDevice` and a fresh `MTLCommandQueue`.
    pub fn makeMetalDefault() error{GpuUnavailable}!DirectContext {
        const p = c.skz_gpu_direct_context_make_metal_default() orelse return error.GpuUnavailable;
        return .{ .ptr = p };
    }

    /// Creates a Metal `DirectContext` with explicit `ContextOptions` (executor pool, persistent shader cache, limits).
    pub fn makeMetalDefaultEx(opts: ContextOptions) error{GpuUnavailable}!DirectContext {
        const raw = opts.toC();
        const p = c.skz_gpu_direct_context_make_metal_default_ex(&raw) orelse return error.GpuUnavailable;
        return .{ .ptr = p };
    }

    /// Creates a Metal `DirectContext` from caller-provided `id<MTLDevice>` and `id<MTLCommandQueue>`.
    pub fn makeMetal(mtl_device: *anyopaque, mtl_queue: *anyopaque) error{GpuUnavailable}!DirectContext {
        const p = c.skz_gpu_direct_context_make_metal(mtl_device, mtl_queue) orelse return error.GpuUnavailable;
        return .{ .ptr = p };
    }

    pub fn makeMetalEx(mtl_device: *anyopaque, mtl_queue: *anyopaque, opts: ContextOptions) error{GpuUnavailable}!DirectContext {
        const raw = opts.toC();
        const p = c.skz_gpu_direct_context_make_metal_ex(mtl_device, mtl_queue, &raw) orelse return error.GpuUnavailable;
        return .{ .ptr = p };
    }

    /// Creates an OpenGL `DirectContext` using the active native GL context (Linux/Windows).
    pub fn makeGlNative() error{GpuUnavailable}!DirectContext {
        const p = c.skz_gpu_direct_context_make_gl_native() orelse return error.GpuUnavailable;
        return .{ .ptr = p };
    }

    /// Creates an OpenGL/GLES `DirectContext` using a caller-supplied `get_proc` loader (e.g. GLFW / SDL / EGL).
    pub fn makeGlAssembled(ctx: ?*anyopaque, get_proc: GlGetProcFn, gles: bool) error{GpuUnavailable}!DirectContext {
        const p = c.skz_gpu_direct_context_make_gl_assembled(ctx, get_proc, gles) orelse return error.GpuUnavailable;
        return .{ .ptr = p };
    }

    pub fn makeGlAssembledEx(ctx: ?*anyopaque, get_proc: GlGetProcFn, gles: bool, opts: ContextOptions) error{GpuUnavailable}!DirectContext {
        const raw = opts.toC();
        const p = c.skz_gpu_direct_context_make_gl_assembled_ex(ctx, get_proc, gles, &raw) orelse return error.GpuUnavailable;
        return .{ .ptr = p };
    }

    /// Creates a Vulkan `DirectContext` from caller-managed Vulkan handles and `vkGetInstanceProcAddr`/`vkGetDeviceProcAddr` loader.
    pub fn makeVulkan(
        vk_instance: *anyopaque,
        vk_physical_device: *anyopaque,
        vk_device: *anyopaque,
        vk_queue: *anyopaque,
        graphics_queue_index: u32,
        max_api_version: u32,
        get_proc_ctx: ?*anyopaque,
        get_proc: VkGetProcFn,
    ) error{GpuUnavailable}!DirectContext {
        const p = c.skz_gpu_direct_context_make_vulkan(
            vk_instance,
            vk_physical_device,
            vk_device,
            vk_queue,
            graphics_queue_index,
            max_api_version,
            get_proc_ctx,
            get_proc,
        ) orelse return error.GpuUnavailable;
        return .{ .ptr = p };
    }

    pub fn makeVulkanEx(
        vk_instance: *anyopaque,
        vk_physical_device: *anyopaque,
        vk_device: *anyopaque,
        vk_queue: *anyopaque,
        graphics_queue_index: u32,
        max_api_version: u32,
        get_proc_ctx: ?*anyopaque,
        get_proc: VkGetProcFn,
        opts: ContextOptions,
    ) error{GpuUnavailable}!DirectContext {
        const raw = opts.toC();
        const p = c.skz_gpu_direct_context_make_vulkan_ex(
            vk_instance,
            vk_physical_device,
            vk_device,
            vk_queue,
            graphics_queue_index,
            max_api_version,
            get_proc_ctx,
            get_proc,
            &raw,
        ) orelse return error.GpuUnavailable;
        return .{ .ptr = p };
    }

    /// Creates an offscreen GPU render-target `Surface`.
    pub fn makeRenderTarget(
        self: DirectContext,
        info: image_mod.ImageInfo,
        sample_count: i32,
        origin: SurfaceOrigin,
        budgeted: bool,
    ) error{SurfaceCreationFailed}!canvas_mod.Surface {
        const raw_info = info.toC();
        const p = c.skz_gpu_surface_make_render_target(
            self.ptr,
            &raw_info,
            sample_count,
            @backingInt(origin),
            budgeted,
        ) orelse return error.SurfaceCreationFailed;
        return .{ .ptr = p };
    }

    /// Allocates an explicit GPU `BackendTexture` owned by the caller (free with `deleteBackendTexture`).
    pub fn createBackendTexture(
        self: DirectContext,
        width: i32,
        height: i32,
        color_type: color_mod.ColorType,
        mipmapped: bool,
        renderable: bool,
    ) error{TextureCreationFailed}!BackendTexture {
        const p = c.skz_gpu_direct_context_create_backend_texture(
            self.ptr,
            width,
            height,
            @backingInt(color_type),
            mipmapped,
            renderable,
        ) orelse return error.TextureCreationFailed;
        return .{ .ptr = p };
    }

    /// Deletes both the GPU texture allocation and the `BackendTexture` handle wrapper.
    pub fn deleteBackendTexture(self: DirectContext, tex: *BackendTexture) void {
        c.skz_gpu_direct_context_delete_backend_texture(self.ptr, tex.ptr);
        tex.* = undefined;
    }

    /// Wraps a `BackendTexture` into a renderable GPU `Surface`.
    pub fn wrapBackendTexture(
        self: DirectContext,
        tex: BackendTexture,
        origin: SurfaceOrigin,
        sample_count: i32,
        color_type: color_mod.ColorType,
        cs: ?color_mod.ColorSpace,
        props: ?canvas_mod.SurfaceProps,
    ) error{SurfaceCreationFailed}!canvas_mod.Surface {
        const raw_props: ?c.SkzSurfaceProps = if (props) |p| p.toC() else null;
        const p = c.skz_gpu_surface_wrap_backend_texture(
            self.ptr,
            tex.ptr,
            @backingInt(origin),
            sample_count,
            @backingInt(color_type),
            if (cs) |s| s.ptr else null,
            if (raw_props) |*rp| rp else null,
        ) orelse return error.SurfaceCreationFailed;
        return .{ .ptr = p };
    }

    /// Wraps an OpenGL framebuffer object (FBO) into a GPU `Surface` for window swapchain rendering.
    pub fn wrapGlFramebuffer(
        self: DirectContext,
        width: i32,
        height: i32,
        sample_count: i32,
        stencil_bits: i32,
        fbo_id: u32,
        gl_format: u32,
        origin: SurfaceOrigin,
        color_type: color_mod.ColorType,
        cs: ?color_mod.ColorSpace,
        props: ?canvas_mod.SurfaceProps,
    ) error{SurfaceCreationFailed}!canvas_mod.Surface {
        const raw_props: ?c.SkzSurfaceProps = if (props) |p| p.toC() else null;
        const p = c.skz_gpu_surface_wrap_gl_framebuffer(
            self.ptr,
            width,
            height,
            sample_count,
            stencil_bits,
            fbo_id,
            gl_format,
            @backingInt(origin),
            @backingInt(color_type),
            if (cs) |s| s.ptr else null,
            if (raw_props) |*rp| rp else null,
        ) orelse return error.SurfaceCreationFailed;
        return .{ .ptr = p };
    }

    /// Wraps a macOS/iOS `CAMetalLayer*` drawable into a GPU `Surface` for window presentation.
    /// After drawing and flushing, call `presentMetalDrawable(mtl_queue, result.drawable)`.
    pub fn wrapCAMetalLayer(
        self: DirectContext,
        ca_metal_layer: *anyopaque,
        origin: SurfaceOrigin,
        sample_count: i32,
        color_type: color_mod.ColorType,
        cs: ?color_mod.ColorSpace,
        props: ?canvas_mod.SurfaceProps,
    ) error{SurfaceCreationFailed}!struct { surface: canvas_mod.Surface, drawable: *anyopaque } {
        const raw_props: ?c.SkzSurfaceProps = if (props) |p| p.toC() else null;
        var drawable: ?*anyopaque = null;
        const p = c.skz_gpu_surface_wrap_ca_metal_layer(
            self.ptr,
            ca_metal_layer,
            @backingInt(origin),
            sample_count,
            @backingInt(color_type),
            if (cs) |s| s.ptr else null,
            if (raw_props) |*rp| rp else null,
            &drawable,
        ) orelse return error.SurfaceCreationFailed;
        return .{
            .surface = .{ .ptr = p },
            .drawable = drawable orelse return error.SurfaceCreationFailed,
        };
    }

    /// Wraps an `MTKView*` current drawable into a GPU `Surface`.
    pub fn wrapMTKView(
        self: DirectContext,
        mtk_view: *anyopaque,
        origin: SurfaceOrigin,
        sample_count: i32,
        color_type: color_mod.ColorType,
        cs: ?color_mod.ColorSpace,
        props: ?canvas_mod.SurfaceProps,
    ) error{SurfaceCreationFailed}!canvas_mod.Surface {
        const raw_props: ?c.SkzSurfaceProps = if (props) |p| p.toC() else null;
        const p = c.skz_gpu_surface_wrap_mtk_view(
            self.ptr,
            mtk_view,
            @backingInt(origin),
            sample_count,
            @backingInt(color_type),
            if (cs) |s| s.ptr else null,
            if (raw_props) |*rp| rp else null,
        ) orelse return error.SurfaceCreationFailed;
        return .{ .ptr = p };
    }

    /// Creates a GPU-backed `Image` borrowing `tex` (caller keeps ownership of `tex`).
    pub fn borrowTextureAsImage(
        self: DirectContext,
        tex: BackendTexture,
        origin: SurfaceOrigin,
        color_type: color_mod.ColorType,
        alpha_type: color_mod.AlphaType,
        cs: ?color_mod.ColorSpace,
    ) ?image_mod.Image {
        const p = c.skz_gpu_image_borrow_texture(
            self.ptr,
            tex.ptr,
            @backingInt(origin),
            @backingInt(color_type),
            @backingInt(alpha_type),
            if (cs) |s| s.ptr else null,
        ) orelse return null;
        return .{ .ptr = p };
    }

    /// Creates a GPU-backed `Image` adopting GPU ownership of `tex` (call `tex.deinit()` afterwards to free only the handle wrapper).
    pub fn adoptTextureAsImage(
        self: DirectContext,
        tex: BackendTexture,
        origin: SurfaceOrigin,
        color_type: color_mod.ColorType,
        alpha_type: color_mod.AlphaType,
        cs: ?color_mod.ColorSpace,
    ) ?image_mod.Image {
        const p = c.skz_gpu_image_adopt_texture(
            self.ptr,
            tex.ptr,
            @backingInt(origin),
            @backingInt(color_type),
            @backingInt(alpha_type),
            if (cs) |s| s.ptr else null,
        ) orelse return null;
        return .{ .ptr = p };
    }

    /// Uploads a raster `Image` to a GPU-backed `Image` on this context.
    pub fn uploadImage(self: DirectContext, img: image_mod.Image, mipmapped: bool, budgeted: bool) ?image_mod.Image {
        const p = c.skz_gpu_image_texture_from_image(self.ptr, img.ptr, mipmapped, budgeted) orelse return null;
        return .{ .ptr = p };
    }

    /// Uploads planar YUV[A] `Pixmap` planes (e.g. I420 / NV12 video frames) directly to a GPU-backed `Image`.
    pub fn makeImageFromYuvaPixmaps(
        self: DirectContext,
        yuva_info: YuvaInfo,
        planes: []const image_mod.Pixmap,
        build_mips: bool,
        limit_to_max_tex: bool,
        dst_cs: ?color_mod.ColorSpace,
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
        const p = c.skz_gpu_image_from_yuva_pixmaps(
            self.ptr,
            &raw_info,
            &raw_planes,
            planes.len,
            build_mips,
            limit_to_max_tex,
            if (dst_cs) |cs| cs.ptr else null,
        ) orelse return null;
        return .{ .ptr = p };
    }

    pub fn flush(self: DirectContext) void {
        c.skz_gpu_direct_context_flush(self.ptr);
    }

    pub fn flushSurface(self: DirectContext, surface: canvas_mod.Surface) void {
        c.skz_gpu_direct_context_flush_surface(self.ptr, surface.ptr);
    }

    pub fn submit(self: DirectContext, sync_cpu: bool) bool {
        return c.skz_gpu_direct_context_submit(self.ptr, sync_cpu);
    }

    pub fn flushAndSubmit(self: DirectContext, sync_cpu: bool) void {
        c.skz_gpu_direct_context_flush_and_submit(self.ptr, sync_cpu);
    }

    pub fn resetContext(self: DirectContext, backend_state: u32) void {
        c.skz_gpu_direct_context_reset(self.ptr, backend_state);
    }

    pub fn abandon(self: DirectContext) void {
        c.skz_gpu_direct_context_abandon(self.ptr);
    }

    pub fn releaseResourcesAndAbandon(self: DirectContext) void {
        c.skz_gpu_direct_context_release_resources_and_abandon(self.ptr);
    }

    pub fn getResourceCacheLimit(self: DirectContext) usize {
        return c.skz_gpu_direct_context_get_resource_cache_limit(self.ptr);
    }

    pub fn setResourceCacheLimit(self: DirectContext, max_bytes: usize) void {
        c.skz_gpu_direct_context_set_resource_cache_limit(self.ptr, max_bytes);
    }

    pub fn getResourceCacheUsage(self: DirectContext) struct { count: i32, bytes: usize } {
        var count: i32 = 0;
        var bytes: usize = 0;
        c.skz_gpu_direct_context_get_resource_cache_usage(self.ptr, &count, &bytes);
        return .{ .count = count, .bytes = bytes };
    }

    pub fn freeGpuResources(self: DirectContext) void {
        c.skz_gpu_direct_context_free_gpu_resources(self.ptr);
    }

    pub fn purgeUnlockedResources(self: DirectContext, scratch_only: bool) void {
        c.skz_gpu_direct_context_purge_unlocked_resources(self.ptr, scratch_only);
    }

    pub fn performDeferredCleanup(self: DirectContext, ms_not_used: i64, scratch_only: bool) void {
        c.skz_gpu_direct_context_perform_deferred_cleanup(self.ptr, ms_not_used, scratch_only);
    }

    pub fn maxTextureSize(self: DirectContext) i32 {
        return c.skz_gpu_direct_context_max_texture_size(self.ptr);
    }

    pub fn maxRenderTargetSize(self: DirectContext) i32 {
        return c.skz_gpu_direct_context_max_render_target_size(self.ptr);
    }

    pub fn maxSurfaceSampleCount(self: DirectContext, color_type: color_mod.ColorType) i32 {
        return c.skz_gpu_direct_context_max_surface_sample_count(self.ptr, @backingInt(color_type));
    }

    pub fn clone(self: DirectContext) DirectContext {
        c.skz_gpu_direct_context_ref(self.ptr);
        return .{ .ptr = self.ptr };
    }

    pub fn deinit(self: *DirectContext) void {
        c.skz_gpu_direct_context_unref(self.ptr);
        self.* = undefined;
    }
};
