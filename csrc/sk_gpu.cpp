#include "sk_gpu_internal.h"

#include <chrono>

#if defined(SK_GANESH)
#include "include/core/SkPixmap.h"
#include "include/core/SkYUVAInfo.h"
#include "include/core/SkYUVAPixmaps.h"
#include "include/gpu/ganesh/GrBackendSurface.h"
#include "include/gpu/ganesh/GrDirectContext.h"
#include "include/gpu/ganesh/SkImageGanesh.h"
#include "include/gpu/ganesh/SkSurfaceGanesh.h"
#if defined(SK_GL)
#include "include/gpu/ganesh/gl/GrGLAssembleInterface.h"
#include "include/gpu/ganesh/gl/GrGLBackendSurface.h"
#include "include/gpu/ganesh/gl/GrGLDirectContext.h"
#include "include/gpu/ganesh/gl/GrGLInterface.h"
#endif
#if defined(SK_VULKAN)
#include "include/gpu/ganesh/vk/GrVkBackendSurface.h"
#include "include/gpu/ganesh/vk/GrVkDirectContext.h"
#include "include/gpu/ganesh/vk/GrVkTypes.h"
#include "include/gpu/vk/VulkanBackendContext.h"
#endif
#endif

extern "C" {

bool skz_gpu_has_metal(void) {
#if defined(SKZ_HAS_METAL)
    return true;
#else
    return false;
#endif
}

bool skz_gpu_has_vulkan(void) {
#if defined(SK_VULKAN)
    return true;
#else
    return false;
#endif
}

bool skz_gpu_has_gl(void) {
#if defined(SK_GL)
    return true;
#else
    return false;
#endif
}

#if !defined(SKZ_HAS_METAL)
skz_direct_context_t* skz_gpu_direct_context_make_metal_default(void) {
    return nullptr;
}

skz_direct_context_t* skz_gpu_direct_context_make_metal(void* mtl_device, void* mtl_queue) {
    (void)mtl_device; (void)mtl_queue;
    return nullptr;
}

skz_direct_context_t* skz_gpu_direct_context_make_metal_default_ex(const skz_gpu_context_options_t* opts) {
    (void)opts;
    return nullptr;
}

skz_direct_context_t* skz_gpu_direct_context_make_metal_ex(void* mtl_device, void* mtl_queue, const skz_gpu_context_options_t* opts) {
    (void)mtl_device; (void)mtl_queue; (void)opts;
    return nullptr;
}

skz_backend_texture_t* skz_gpu_backend_texture_make_metal(int32_t width, int32_t height, bool mipmapped, void* mtl_texture) {
    (void)width; (void)height; (void)mipmapped; (void)mtl_texture;
    return nullptr;
}

skz_surface_t* skz_gpu_surface_wrap_ca_metal_layer(skz_direct_context_t* ctx, void* ca_metal_layer, int origin, int32_t sample_count, int color_type, skz_color_space_t* cs, const skz_surface_props_t* props, void** out_drawable) {
    (void)ctx; (void)ca_metal_layer; (void)origin; (void)sample_count; (void)color_type; (void)cs; (void)props;
    if (out_drawable) *out_drawable = nullptr;
    return nullptr;
}

skz_surface_t* skz_gpu_surface_wrap_mtk_view(skz_direct_context_t* ctx, void* mtk_view, int origin, int32_t sample_count, int color_type, skz_color_space_t* cs, const skz_surface_props_t* props) {
    (void)ctx; (void)mtk_view; (void)origin; (void)sample_count; (void)color_type; (void)cs; (void)props;
    return nullptr;
}

void skz_gpu_metal_present_drawable(void* mtl_queue, void* mtl_drawable) {
    (void)mtl_queue; (void)mtl_drawable;
}
#endif

skz_direct_context_t* skz_gpu_direct_context_make_gl_native(void) {
#if defined(SK_GANESH) && defined(SK_GL)
    auto iface = GrGLMakeNativeInterface();
    if (!iface) return nullptr;
    return reinterpret_cast<skz_direct_context_t*>(
        GrDirectContexts::MakeGL(std::move(iface)).release());
#else
    return nullptr;
#endif
}

skz_direct_context_t* skz_gpu_direct_context_make_gl_assembled(void* ctx, skz_gl_get_proc_fn get_proc, bool gles) {
#if defined(SK_GANESH) && defined(SK_GL)
    if (!get_proc) return nullptr;
    struct LoaderCtx { void* user; skz_gl_get_proc_fn fn; };
    LoaderCtx lctx{ ctx, get_proc };
    auto thunk = [](void* p, const char name[]) -> GrGLFuncPtr {
        auto* l = static_cast<LoaderCtx*>(p);
        return reinterpret_cast<GrGLFuncPtr>(l->fn(l->user, name));
    };
    auto iface = gles ? GrGLMakeAssembledGLESInterface(&lctx, thunk)
                      : GrGLMakeAssembledGLInterface(&lctx, thunk);
    if (!iface) return nullptr;
    return reinterpret_cast<skz_direct_context_t*>(
        GrDirectContexts::MakeGL(std::move(iface)).release());
#else
    (void)ctx; (void)get_proc; (void)gles;
    return nullptr;
#endif
}

skz_direct_context_t* skz_gpu_direct_context_make_vulkan(void* vk_instance, void* vk_physical_device, void* vk_device, void* vk_queue, uint32_t graphics_queue_index, uint32_t max_api_version, void* get_proc_ctx, skz_vk_get_proc_fn get_proc) {
#if defined(SK_GANESH) && defined(SK_VULKAN)
    if (!get_proc) return nullptr;
    skgpu::VulkanBackendContext vk_ctx{};
    vk_ctx.fInstance = reinterpret_cast<VkInstance>(vk_instance);
    vk_ctx.fPhysicalDevice = reinterpret_cast<VkPhysicalDevice>(vk_physical_device);
    vk_ctx.fDevice = reinterpret_cast<VkDevice>(vk_device);
    vk_ctx.fQueue = reinterpret_cast<VkQueue>(vk_queue);
    vk_ctx.fGraphicsQueueIndex = graphics_queue_index;
    vk_ctx.fMaxAPIVersion = max_api_version;
    vk_ctx.fGetProc = [get_proc_ctx, get_proc](const char* name, VkInstance inst, VkDevice dev) -> PFN_vkVoidFunction {
        return reinterpret_cast<PFN_vkVoidFunction>(get_proc(get_proc_ctx, name, inst, dev));
    };
    return reinterpret_cast<skz_direct_context_t*>(
        GrDirectContexts::MakeVulkan(vk_ctx).release());
#else
    (void)vk_instance; (void)vk_physical_device; (void)vk_device; (void)vk_queue;
    (void)graphics_queue_index; (void)max_api_version; (void)get_proc_ctx; (void)get_proc;
    return nullptr;
#endif
}

void skz_gpu_direct_context_flush(skz_direct_context_t* ctx) {
#if defined(SK_GANESH)
    reinterpret_cast<GrDirectContext*>(ctx)->flush();
#else
    (void)ctx;
#endif
}

void skz_gpu_direct_context_flush_surface(skz_direct_context_t* ctx, skz_surface_t* surface) {
#if defined(SK_GANESH)
    reinterpret_cast<GrDirectContext*>(ctx)->flush(reinterpret_cast<SkSurface*>(surface));
#else
    (void)ctx; (void)surface;
#endif
}

bool skz_gpu_direct_context_submit(skz_direct_context_t* ctx, bool sync_cpu) {
#if defined(SK_GANESH)
    return reinterpret_cast<GrDirectContext*>(ctx)->submit(
        sync_cpu ? GrSyncCpu::kYes : GrSyncCpu::kNo);
#else
    (void)ctx; (void)sync_cpu; return false;
#endif
}

void skz_gpu_direct_context_flush_and_submit(skz_direct_context_t* ctx, bool sync_cpu) {
#if defined(SK_GANESH)
    reinterpret_cast<GrDirectContext*>(ctx)->flushAndSubmit(
        sync_cpu ? GrSyncCpu::kYes : GrSyncCpu::kNo);
#else
    (void)ctx; (void)sync_cpu;
#endif
}

void skz_gpu_direct_context_reset(skz_direct_context_t* ctx, uint32_t backend_state) {
#if defined(SK_GANESH)
    reinterpret_cast<GrDirectContext*>(ctx)->resetContext(backend_state);
#else
    (void)ctx; (void)backend_state;
#endif
}

void skz_gpu_direct_context_abandon(skz_direct_context_t* ctx) {
#if defined(SK_GANESH)
    reinterpret_cast<GrDirectContext*>(ctx)->abandonContext();
#else
    (void)ctx;
#endif
}

void skz_gpu_direct_context_release_resources_and_abandon(skz_direct_context_t* ctx) {
#if defined(SK_GANESH)
    reinterpret_cast<GrDirectContext*>(ctx)->releaseResourcesAndAbandonContext();
#else
    (void)ctx;
#endif
}

size_t skz_gpu_direct_context_get_resource_cache_limit(const skz_direct_context_t* ctx) {
#if defined(SK_GANESH)
    return reinterpret_cast<const GrDirectContext*>(ctx)->getResourceCacheLimit();
#else
    (void)ctx; return 0;
#endif
}

void skz_gpu_direct_context_set_resource_cache_limit(skz_direct_context_t* ctx, size_t max_bytes) {
#if defined(SK_GANESH)
    reinterpret_cast<GrDirectContext*>(ctx)->setResourceCacheLimit(max_bytes);
#else
    (void)ctx; (void)max_bytes;
#endif
}

void skz_gpu_direct_context_get_resource_cache_usage(const skz_direct_context_t* ctx, int32_t* out_count, size_t* out_bytes) {
#if defined(SK_GANESH)
    int count = 0;
    size_t bytes = 0;
    reinterpret_cast<const GrDirectContext*>(ctx)->getResourceCacheUsage(&count, &bytes);
    if (out_count) *out_count = count;
    if (out_bytes) *out_bytes = bytes;
#else
    (void)ctx;
    if (out_count) *out_count = 0;
    if (out_bytes) *out_bytes = 0;
#endif
}

void skz_gpu_direct_context_free_gpu_resources(skz_direct_context_t* ctx) {
#if defined(SK_GANESH)
    reinterpret_cast<GrDirectContext*>(ctx)->freeGpuResources();
#else
    (void)ctx;
#endif
}

void skz_gpu_direct_context_purge_unlocked_resources(skz_direct_context_t* ctx, bool scratch_only) {
#if defined(SK_GANESH)
    reinterpret_cast<GrDirectContext*>(ctx)->purgeUnlockedResources(
        scratch_only ? GrPurgeResourceOptions::kScratchResourcesOnly : GrPurgeResourceOptions::kAllResources);
#else
    (void)ctx; (void)scratch_only;
#endif
}

void skz_gpu_direct_context_perform_deferred_cleanup(skz_direct_context_t* ctx, int64_t ms_not_used, bool scratch_only) {
#if defined(SK_GANESH)
    reinterpret_cast<GrDirectContext*>(ctx)->performDeferredCleanup(
        std::chrono::milliseconds(ms_not_used),
        scratch_only ? GrPurgeResourceOptions::kScratchResourcesOnly : GrPurgeResourceOptions::kAllResources);
#else
    (void)ctx; (void)ms_not_used; (void)scratch_only;
#endif
}

int32_t skz_gpu_direct_context_max_texture_size(const skz_direct_context_t* ctx) {
#if defined(SK_GANESH)
    return reinterpret_cast<const GrDirectContext*>(ctx)->maxTextureSize();
#else
    (void)ctx; return 0;
#endif
}

int32_t skz_gpu_direct_context_max_render_target_size(const skz_direct_context_t* ctx) {
#if defined(SK_GANESH)
    return reinterpret_cast<const GrDirectContext*>(ctx)->maxRenderTargetSize();
#else
    (void)ctx; return 0;
#endif
}

int32_t skz_gpu_direct_context_max_surface_sample_count(const skz_direct_context_t* ctx, int color_type) {
#if defined(SK_GANESH)
    return reinterpret_cast<const GrDirectContext*>(ctx)->maxSurfaceSampleCountForColorType(
        static_cast<SkColorType>(color_type));
#else
    (void)ctx; (void)color_type; return 0;
#endif
}

void skz_gpu_direct_context_ref(skz_direct_context_t* ctx) {
#if defined(SK_GANESH)
    reinterpret_cast<GrDirectContext*>(ctx)->ref();
#else
    (void)ctx;
#endif
}

void skz_gpu_direct_context_unref(skz_direct_context_t* ctx) {
#if defined(SK_GANESH)
    reinterpret_cast<GrDirectContext*>(ctx)->unref();
#else
    (void)ctx;
#endif
}

skz_backend_texture_t* skz_gpu_direct_context_create_backend_texture(skz_direct_context_t* ctx, int32_t width, int32_t height, int color_type, bool mipmapped, bool renderable) {
#if defined(SK_GANESH)
    auto tex = reinterpret_cast<GrDirectContext*>(ctx)->createBackendTexture(
        width, height,
        static_cast<SkColorType>(color_type),
        mipmapped ? skgpu::Mipmapped::kYes : skgpu::Mipmapped::kNo,
        renderable ? GrRenderable::kYes : GrRenderable::kNo);
    if (!tex.isValid()) return nullptr;
    return reinterpret_cast<skz_backend_texture_t*>(new GrBackendTexture(tex));
#else
    (void)ctx; (void)width; (void)height; (void)color_type; (void)mipmapped; (void)renderable;
    return nullptr;
#endif
}

void skz_gpu_direct_context_delete_backend_texture(skz_direct_context_t* ctx, skz_backend_texture_t* tex) {
#if defined(SK_GANESH)
    auto* bt = reinterpret_cast<GrBackendTexture*>(tex);
    reinterpret_cast<GrDirectContext*>(ctx)->deleteBackendTexture(*bt);
    delete bt;
#else
    (void)ctx; (void)tex;
#endif
}

skz_backend_texture_t* skz_gpu_backend_texture_make_gl(int32_t width, int32_t height, bool mipmapped, uint32_t target, uint32_t id, uint32_t format) {
#if defined(SK_GANESH) && defined(SK_GL)
    GrGLTextureInfo info{};
    info.fTarget = target;
    info.fID = id;
    info.fFormat = format;
    auto bt = GrBackendTextures::MakeGL(
        width, height,
        mipmapped ? skgpu::Mipmapped::kYes : skgpu::Mipmapped::kNo,
        info);
    if (!bt.isValid()) return nullptr;
    return reinterpret_cast<skz_backend_texture_t*>(new GrBackendTexture(bt));
#else
    (void)width; (void)height; (void)mipmapped; (void)target; (void)id; (void)format;
    return nullptr;
#endif
}

void skz_gpu_backend_texture_destroy(skz_backend_texture_t* tex) {
#if defined(SK_GANESH)
    delete reinterpret_cast<GrBackendTexture*>(tex);
#else
    (void)tex;
#endif
}

bool skz_gpu_backend_texture_is_valid(const skz_backend_texture_t* tex) {
#if defined(SK_GANESH)
    return reinterpret_cast<const GrBackendTexture*>(tex)->isValid();
#else
    (void)tex; return false;
#endif
}

int32_t skz_gpu_backend_texture_width(const skz_backend_texture_t* tex) {
#if defined(SK_GANESH)
    return reinterpret_cast<const GrBackendTexture*>(tex)->width();
#else
    (void)tex; return 0;
#endif
}

int32_t skz_gpu_backend_texture_height(const skz_backend_texture_t* tex) {
#if defined(SK_GANESH)
    return reinterpret_cast<const GrBackendTexture*>(tex)->height();
#else
    (void)tex; return 0;
#endif
}

bool skz_gpu_backend_texture_has_mipmaps(const skz_backend_texture_t* tex) {
#if defined(SK_GANESH)
    return reinterpret_cast<const GrBackendTexture*>(tex)->hasMipmaps();
#else
    (void)tex; return false;
#endif
}

skz_surface_t* skz_gpu_surface_make_render_target(skz_direct_context_t* ctx, const skz_image_info_t* info, int32_t sample_count, int origin, bool budgeted) {
#if defined(SK_GANESH)
    GrSurfaceOrigin gr_origin = (origin == 0) ? kTopLeft_GrSurfaceOrigin : kBottomLeft_GrSurfaceOrigin;
    return reinterpret_cast<skz_surface_t*>(
        SkSurfaces::RenderTarget(
            reinterpret_cast<GrDirectContext*>(ctx),
            budgeted ? skgpu::Budgeted::kYes : skgpu::Budgeted::kNo,
            skz::toSk(*info),
            sample_count,
            gr_origin,
            nullptr).release());
#else
    (void)ctx; (void)info; (void)sample_count; (void)origin; (void)budgeted;
    return nullptr;
#endif
}

skz_surface_t* skz_gpu_surface_wrap_backend_texture(skz_direct_context_t* ctx, const skz_backend_texture_t* tex, int origin, int32_t sample_count, int color_type, skz_color_space_t* cs, const skz_surface_props_t* props) {
#if defined(SK_GANESH)
    GrSurfaceOrigin gr_origin = (origin == 0) ? kTopLeft_GrSurfaceOrigin : kBottomLeft_GrSurfaceOrigin;
    SkSurfaceProps sp = props ? skz::toSk(*props) : SkSurfaceProps();
    return reinterpret_cast<skz_surface_t*>(
        SkSurfaces::WrapBackendTexture(
            reinterpret_cast<GrDirectContext*>(ctx),
            *reinterpret_cast<const GrBackendTexture*>(tex),
            gr_origin,
            sample_count,
            static_cast<SkColorType>(color_type),
            sk_ref_sp(reinterpret_cast<SkColorSpace*>(cs)),
            props ? &sp : nullptr).release());
#else
    (void)ctx; (void)tex; (void)origin; (void)sample_count; (void)color_type; (void)cs; (void)props;
    return nullptr;
#endif
}

skz_backend_texture_t* skz_gpu_surface_get_backend_texture(skz_surface_t* surface, int access) {
#if defined(SK_GANESH)
    auto bt = SkSurfaces::GetBackendTexture(
        reinterpret_cast<SkSurface*>(surface),
        static_cast<SkSurfaces::BackendHandleAccess>(access));
    if (!bt.isValid()) return nullptr;
    return reinterpret_cast<skz_backend_texture_t*>(new GrBackendTexture(bt));
#else
    (void)surface; (void)access;
    return nullptr;
#endif
}

void skz_gpu_surface_resolve_msaa(skz_surface_t* surface) {
#if defined(SK_GANESH)
    SkSurfaces::ResolveMSAA(reinterpret_cast<SkSurface*>(surface));
#else
    (void)surface;
#endif
}

skz_surface_t* skz_gpu_surface_wrap_gl_framebuffer(skz_direct_context_t* ctx, int32_t width, int32_t height, int32_t sample_count, int32_t stencil_bits, uint32_t fbo_id, uint32_t gl_format, int origin, int color_type, skz_color_space_t* cs, const skz_surface_props_t* props) {
#if defined(SK_GANESH) && defined(SK_GL)
    GrGLFramebufferInfo fb_info{};
    fb_info.fFBOID = fbo_id;
    fb_info.fFormat = gl_format;
    auto rt = GrBackendRenderTargets::MakeGL(width, height, sample_count, stencil_bits, fb_info);
    GrSurfaceOrigin gr_origin = (origin == 0) ? kTopLeft_GrSurfaceOrigin : kBottomLeft_GrSurfaceOrigin;
    SkSurfaceProps sp = props ? skz::toSk(*props) : SkSurfaceProps();
    return reinterpret_cast<skz_surface_t*>(
        SkSurfaces::WrapBackendRenderTarget(
            reinterpret_cast<GrDirectContext*>(ctx),
            rt,
            gr_origin,
            static_cast<SkColorType>(color_type),
            sk_ref_sp(reinterpret_cast<SkColorSpace*>(cs)),
            props ? &sp : nullptr).release());
#else
    (void)ctx; (void)width; (void)height; (void)sample_count; (void)stencil_bits;
    (void)fbo_id; (void)gl_format; (void)origin; (void)color_type; (void)cs; (void)props;
    return nullptr;
#endif
}

skz_image_t* skz_gpu_image_borrow_texture(skz_direct_context_t* ctx, const skz_backend_texture_t* tex, int origin, int color_type, int alpha_type, skz_color_space_t* cs) {
#if defined(SK_GANESH)
    GrSurfaceOrigin gr_origin = (origin == 0) ? kTopLeft_GrSurfaceOrigin : kBottomLeft_GrSurfaceOrigin;
    return reinterpret_cast<skz_image_t*>(
        SkImages::BorrowTextureFrom(
            reinterpret_cast<GrDirectContext*>(ctx),
            *reinterpret_cast<const GrBackendTexture*>(tex),
            gr_origin,
            static_cast<SkColorType>(color_type),
            static_cast<SkAlphaType>(alpha_type),
            sk_ref_sp(reinterpret_cast<SkColorSpace*>(cs))).release());
#else
    (void)ctx; (void)tex; (void)origin; (void)color_type; (void)alpha_type; (void)cs;
    return nullptr;
#endif
}

skz_image_t* skz_gpu_image_adopt_texture(skz_direct_context_t* ctx, const skz_backend_texture_t* tex, int origin, int color_type, int alpha_type, skz_color_space_t* cs) {
#if defined(SK_GANESH)
    GrSurfaceOrigin gr_origin = (origin == 0) ? kTopLeft_GrSurfaceOrigin : kBottomLeft_GrSurfaceOrigin;
    return reinterpret_cast<skz_image_t*>(
        SkImages::AdoptTextureFrom(
            reinterpret_cast<GrDirectContext*>(ctx),
            *reinterpret_cast<const GrBackendTexture*>(tex),
            gr_origin,
            static_cast<SkColorType>(color_type),
            static_cast<SkAlphaType>(alpha_type),
            sk_ref_sp(reinterpret_cast<SkColorSpace*>(cs))).release());
#else
    (void)ctx; (void)tex; (void)origin; (void)color_type; (void)alpha_type; (void)cs;
    return nullptr;
#endif
}

skz_image_t* skz_gpu_image_texture_from_image(skz_direct_context_t* ctx, const skz_image_t* img, bool mipmapped, bool budgeted) {
#if defined(SK_GANESH)
    return reinterpret_cast<skz_image_t*>(
        SkImages::TextureFromImage(
            reinterpret_cast<GrDirectContext*>(ctx),
            reinterpret_cast<const SkImage*>(img),
            mipmapped ? skgpu::Mipmapped::kYes : skgpu::Mipmapped::kNo,
            budgeted ? skgpu::Budgeted::kYes : skgpu::Budgeted::kNo).release());
#else
    (void)ctx; (void)img; (void)mipmapped; (void)budgeted;
    return nullptr;
#endif
}

skz_image_t* skz_gpu_image_from_yuva_pixmaps(skz_direct_context_t* ctx, const skz_yuva_info_t* yuva_info, const skz_yuva_plane_t* planes, size_t plane_count, bool build_mips, bool limit_to_max_tex, skz_color_space_t* dst_cs) {
#if defined(SK_GANESH)
    if (!ctx || !yuva_info || !planes || plane_count == 0 || plane_count > SkYUVAInfo::kMaxPlanes) {
        return nullptr;
    }
    SkYUVAInfo info(
        {yuva_info->width, yuva_info->height},
        static_cast<SkYUVAInfo::PlaneConfig>(yuva_info->plane_config),
        static_cast<SkYUVAInfo::Subsampling>(yuva_info->subsampling),
        static_cast<SkYUVColorSpace>(yuva_info->yuv_color_space),
        static_cast<SkEncodedOrigin>(yuva_info->origin));
    SkPixmap pixmaps[SkYUVAInfo::kMaxPlanes];
    for (size_t i = 0; i < plane_count; ++i) {
        pixmaps[i] = SkPixmap(skz::toSk(planes[i].info), planes[i].pixels, planes[i].row_bytes);
    }
    SkYUVAPixmaps yuva = SkYUVAPixmaps::FromExternalPixmaps(info, pixmaps);
    if (!yuva.isValid()) return nullptr;
    return reinterpret_cast<skz_image_t*>(
        SkImages::TextureFromYUVAPixmaps(
            reinterpret_cast<GrDirectContext*>(ctx),
            yuva,
            build_mips ? skgpu::Mipmapped::kYes : skgpu::Mipmapped::kNo,
            limit_to_max_tex,
            sk_ref_sp(reinterpret_cast<SkColorSpace*>(dst_cs))).release());
#else
    (void)ctx; (void)yuva_info; (void)planes; (void)plane_count;
    (void)build_mips; (void)limit_to_max_tex; (void)dst_cs;
    return nullptr;
#endif
}

skz_direct_context_t* skz_gpu_direct_context_make_gl_assembled_ex(void* ctx, skz_gl_get_proc_fn get_proc, bool gles, const skz_gpu_context_options_t* opts) {
#if defined(SK_GANESH) && defined(SK_GL)
    if (!get_proc) return nullptr;
    struct LoaderCtx { void* user; skz_gl_get_proc_fn fn; };
    LoaderCtx lctx{ ctx, get_proc };
    auto thunk = [](void* p, const char name[]) -> GrGLFuncPtr {
        auto* l = static_cast<LoaderCtx*>(p);
        return reinterpret_cast<GrGLFuncPtr>(l->fn(l->user, name));
    };
    auto iface = gles ? GrGLMakeAssembledGLESInterface(&lctx, thunk)
                      : GrGLMakeAssembledGLInterface(&lctx, thunk);
    if (!iface) return nullptr;
    skz::GaneshOwnedContextResources* owned = nullptr;
    GrContextOptions gr_opts = skz::toSkGaneshContextOptions(opts, &owned);
    auto dc = GrDirectContexts::MakeGL(std::move(iface), gr_opts);
    if (!dc && owned) delete owned;
    return reinterpret_cast<skz_direct_context_t*>(dc.release());
#else
    (void)ctx; (void)get_proc; (void)gles; (void)opts;
    return nullptr;
#endif
}

skz_direct_context_t* skz_gpu_direct_context_make_vulkan_ex(void* vk_instance, void* vk_physical_device, void* vk_device, void* vk_queue, uint32_t graphics_queue_index, uint32_t max_api_version, void* get_proc_ctx, skz_vk_get_proc_fn get_proc, const skz_gpu_context_options_t* opts) {
#if defined(SK_GANESH) && defined(SK_VULKAN)
    if (!get_proc) return nullptr;
    skgpu::VulkanBackendContext vk_ctx{};
    vk_ctx.fInstance = reinterpret_cast<VkInstance>(vk_instance);
    vk_ctx.fPhysicalDevice = reinterpret_cast<VkPhysicalDevice>(vk_physical_device);
    vk_ctx.fDevice = reinterpret_cast<VkDevice>(vk_device);
    vk_ctx.fQueue = reinterpret_cast<VkQueue>(vk_queue);
    vk_ctx.fGraphicsQueueIndex = graphics_queue_index;
    vk_ctx.fMaxAPIVersion = max_api_version;
    vk_ctx.fGetProc = [get_proc_ctx, get_proc](const char* name, VkInstance inst, VkDevice dev) -> PFN_vkVoidFunction {
        return reinterpret_cast<PFN_vkVoidFunction>(get_proc(get_proc_ctx, name, inst, dev));
    };
    skz::GaneshOwnedContextResources* owned = nullptr;
    GrContextOptions gr_opts = skz::toSkGaneshContextOptions(opts, &owned);
    auto dc = GrDirectContexts::MakeVulkan(vk_ctx, gr_opts);
    if (!dc && owned) delete owned;
    return reinterpret_cast<skz_direct_context_t*>(dc.release());
#else
    (void)vk_instance; (void)vk_physical_device; (void)vk_device; (void)vk_queue;
    (void)graphics_queue_index; (void)max_api_version; (void)get_proc_ctx; (void)get_proc; (void)opts;
    return nullptr;
#endif
}

skz_backend_texture_t* skz_gpu_backend_texture_make_vulkan(int32_t width, int32_t height, uint64_t vk_image, uint32_t vk_image_tiling, uint32_t vk_image_layout, uint32_t vk_format, uint32_t vk_usage_flags, uint32_t sample_count, uint32_t level_count, uint32_t queue_family_index) {
#if defined(SK_GANESH) && defined(SK_VULKAN)
    GrVkImageInfo info{};
    info.fImage = reinterpret_cast<VkImage>(static_cast<uintptr_t>(vk_image));
    info.fImageTiling = static_cast<VkImageTiling>(vk_image_tiling);
    info.fImageLayout = static_cast<VkImageLayout>(vk_image_layout);
    info.fFormat = static_cast<VkFormat>(vk_format);
    info.fImageUsageFlags = static_cast<VkImageUsageFlags>(vk_usage_flags);
    info.fSampleCount = sample_count > 0 ? sample_count : 1;
    info.fLevelCount = level_count > 0 ? level_count : 1;
    info.fCurrentQueueFamily = queue_family_index;
    auto bt = GrBackendTextures::MakeVk(width, height, info);
    if (!bt.isValid()) return nullptr;
    return reinterpret_cast<skz_backend_texture_t*>(new GrBackendTexture(bt));
#else
    (void)width; (void)height; (void)vk_image; (void)vk_image_tiling; (void)vk_image_layout;
    (void)vk_format; (void)vk_usage_flags; (void)sample_count; (void)level_count; (void)queue_family_index;
    return nullptr;
#endif
}

}  // extern "C"
