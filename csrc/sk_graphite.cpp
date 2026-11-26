#include "sk_graphite_internal.h"

#include <chrono>
#include <vector>

#if defined(SK_GRAPHITE)
#include "include/core/SkBlendMode.h"
#include "include/core/SkData.h"
#include "include/core/SkImageFilter.h"
#include "include/core/SkPixmap.h"
#include "include/core/SkSurface.h"
#include "include/core/SkYUVAInfo.h"
#include "include/core/SkYUVAPixmaps.h"
#include "include/gpu/graphite/BackendSemaphore.h"
#include "include/gpu/graphite/BackendTexture.h"
#include "include/gpu/graphite/Context.h"
#include "include/gpu/graphite/GraphiteTypes.h"
#include "include/gpu/graphite/Image.h"
#include "include/gpu/graphite/PrecompileContext.h"
#include "include/gpu/graphite/Recorder.h"
#include "include/gpu/graphite/Recording.h"
#include "include/gpu/graphite/Surface.h"
#include "include/gpu/graphite/TextureInfo.h"
#include "include/gpu/graphite/precompile/PaintOptions.h"
#include "include/gpu/graphite/precompile/Precompile.h"
#include "include/gpu/graphite/precompile/PrecompileBlender.h"
#include "include/gpu/graphite/precompile/PrecompileColorFilter.h"
#include "include/gpu/graphite/precompile/PrecompileImageFilter.h"
#include "include/gpu/graphite/precompile/PrecompileShader.h"
#if defined(SK_VULKAN)
#include "include/gpu/graphite/vk/VulkanGraphiteContext.h"
#include "include/gpu/graphite/vk/VulkanGraphiteTypes.h"
#include "include/gpu/vk/VulkanBackendContext.h"
#endif

namespace {

struct GraphiteFinishedWrapper {
    void* ctx;
    skz_graphite_finished_fn fn;
};

void graphite_finished_trampoline(void* p, skgpu::CallbackResult result) {
    auto* w = static_cast<GraphiteFinishedWrapper*>(p);
    if (w && w->fn) {
        w->fn(w->ctx, result == skgpu::CallbackResult::kSuccess);
    }
    delete w;
}

struct GraphiteAsyncReadWrapper {
    void* ctx;
    skz_async_read_pixels_fn fn;
};

void graphite_async_read_trampoline(
    void* p,
    std::unique_ptr<const SkImage::AsyncReadResult> result)
{
    auto* w = static_cast<GraphiteAsyncReadWrapper*>(p);
    if (w && w->fn) {
        if (!result || result->count() <= 0) {
            w->fn(w->ctx, 0, nullptr, nullptr);
        } else {
            int count = result->count();
            const void* ptrs[4] = {};
            size_t row_bytes[4] = {};
            int clamped = count > 4 ? 4 : count;
            for (int i = 0; i < clamped; ++i) {
                ptrs[i] = result->data(i);
                row_bytes[i] = result->rowBytes(i);
            }
            w->fn(w->ctx, clamped, ptrs, row_bytes);
        }
    }
    delete w;
}

inline skgpu::graphite::Context* asCtx(skz_graphite_context_t* c) {
    return reinterpret_cast<skz::GraphiteContextHolder*>(c)->ctx.get();
}

inline const skgpu::graphite::Context* asCtx(const skz_graphite_context_t* c) {
    return reinterpret_cast<const skz::GraphiteContextHolder*>(c)->ctx.get();
}

}  // namespace
#endif  // SK_GRAPHITE

extern "C" {

bool skz_graphite_is_available(void) {
#if defined(SK_GRAPHITE)
    return true;
#else
    return false;
#endif
}

bool skz_graphite_has_metal(void) {
#if defined(SKZ_HAS_GRAPHITE_METAL)
    return true;
#else
    return false;
#endif
}

bool skz_graphite_has_vulkan(void) {
#if defined(SK_GRAPHITE) && defined(SK_VULKAN)
    return true;
#else
    return false;
#endif
}

#if !defined(SKZ_HAS_GRAPHITE_METAL)
skz_graphite_context_t* skz_graphite_context_make_metal_default(const skz_graphite_context_options_t* opts) {
    (void)opts;
    return nullptr;
}

skz_graphite_context_t* skz_graphite_context_make_metal(void* mtl_device, void* mtl_queue, const skz_graphite_context_options_t* opts) {
    (void)mtl_device; (void)mtl_queue; (void)opts;
    return nullptr;
}

skz_graphite_texture_info_t* skz_graphite_texture_info_make_metal(uint8_t sample_count, bool mipmapped, uint32_t mtl_pixel_format, uint32_t mtl_usage, uint32_t mtl_storage_mode, bool framebuffer_only) {
    (void)sample_count; (void)mipmapped; (void)mtl_pixel_format;
    (void)mtl_usage; (void)mtl_storage_mode; (void)framebuffer_only;
    return nullptr;
}

skz_graphite_texture_info_t* skz_graphite_texture_info_from_mtl_texture(void* mtl_texture) {
    (void)mtl_texture;
    return nullptr;
}

skz_graphite_backend_texture_t* skz_graphite_backend_texture_make_metal(int32_t width, int32_t height, void* mtl_texture) {
    (void)width; (void)height; (void)mtl_texture;
    return nullptr;
}

void* skz_graphite_backend_texture_get_mtl_texture(const skz_graphite_backend_texture_t* tex) {
    (void)tex;
    return nullptr;
}

skz_graphite_backend_semaphore_t* skz_graphite_backend_semaphore_make_metal(void* mtl_event, uint64_t value) {
    (void)mtl_event; (void)value;
    return nullptr;
}

skz_surface_t* skz_graphite_surface_wrap_ca_metal_layer(skz_graphite_recorder_t* rec, void* ca_metal_layer, skz_color_space_t* cs, const skz_surface_props_t* props, const char* label, void** out_drawable) {
    (void)rec; (void)ca_metal_layer; (void)cs; (void)props; (void)label;
    if (out_drawable) *out_drawable = nullptr;
    return nullptr;
}
#endif

skz_graphite_context_t* skz_graphite_context_make_vulkan(
    void* vk_instance,
    void* vk_physical_device,
    void* vk_device,
    void* vk_queue,
    uint32_t graphics_queue_index,
    uint32_t max_api_version,
    void* get_proc_ctx,
    skz_vk_get_proc_fn get_proc,
    const skz_graphite_context_options_t* opts)
{
#if defined(SK_GRAPHITE) && defined(SK_VULKAN)
    if (!get_proc) return nullptr;
    auto* holder = new skz::GraphiteContextHolder{};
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
    auto sk_opts = skz::toSkGraphiteContextOptions(opts, holder);
    holder->ctx = skgpu::graphite::ContextFactory::MakeVulkan(vk_ctx, sk_opts);
    if (!holder->ctx) {
        delete holder;
        return nullptr;
    }
    return reinterpret_cast<skz_graphite_context_t*>(holder);
#else
    (void)vk_instance; (void)vk_physical_device; (void)vk_device; (void)vk_queue;
    (void)graphics_queue_index; (void)max_api_version; (void)get_proc_ctx; (void)get_proc;
    (void)opts;
    return nullptr;
#endif
}

void skz_graphite_context_destroy(skz_graphite_context_t* ctx) {
#if defined(SK_GRAPHITE)
    auto* holder = reinterpret_cast<skz::GraphiteContextHolder*>(ctx);
    if (!holder) return;
    holder->ctx.reset();
    delete holder;
#else
    (void)ctx;
#endif
}

int skz_graphite_context_backend(const skz_graphite_context_t* ctx) {
#if defined(SK_GRAPHITE)
    return static_cast<int>(asCtx(ctx)->backend());
#else
    (void)ctx;
    return 4; // kUnsupported
#endif
}

skz_graphite_recorder_t* skz_graphite_context_make_recorder(skz_graphite_context_t* ctx, const skz_graphite_recorder_options_t* opts) {
#if defined(SK_GRAPHITE)
    skgpu::graphite::RecorderOptions sk_opts{};
    if (opts) {
        if (opts->gpu_budget_bytes > 0) {
            sk_opts.fGpuBudgetInBytes = opts->gpu_budget_bytes;
        }
        if (opts->require_ordered_recordings >= 0) {
            sk_opts.fRequireOrderedRecordings = (opts->require_ordered_recordings != 0);
        }
    }
    auto rec = asCtx(ctx)->makeRecorder(sk_opts);
    return reinterpret_cast<skz_graphite_recorder_t*>(rec.release());
#else
    (void)ctx; (void)opts;
    return nullptr;
#endif
}

skz_graphite_precompile_context_t* skz_graphite_context_make_precompile_context(skz_graphite_context_t* ctx) {
#if defined(SK_GRAPHITE)
    auto pctx = asCtx(ctx)->makePrecompileContext();
    return reinterpret_cast<skz_graphite_precompile_context_t*>(pctx.release());
#else
    (void)ctx;
    return nullptr;
#endif
}

int skz_graphite_context_insert_recording(skz_graphite_context_t* ctx, const skz_graphite_insert_recording_info_t* info) {
#if defined(SK_GRAPHITE)
    if (!info || !info->recording) {
        return static_cast<int>(skgpu::graphite::InsertStatus::kInvalidRecording);
    }
    skgpu::graphite::InsertRecordingInfo sk_info{};
    sk_info.fRecording = reinterpret_cast<skgpu::graphite::Recording*>(info->recording);
    sk_info.fTargetSurface = reinterpret_cast<SkSurface*>(info->target_surface);
    sk_info.fTargetTranslation = {info->target_translation.x, info->target_translation.y};
    sk_info.fTargetClip = skz::toSk(info->target_clip);
    std::vector<skgpu::graphite::BackendSemaphore> wait_sems;
    if (info->wait_semaphores && info->wait_semaphore_count > 0) {
        wait_sems.reserve(info->wait_semaphore_count);
        for (size_t i = 0; i < info->wait_semaphore_count; ++i) {
            wait_sems.push_back(*reinterpret_cast<const skgpu::graphite::BackendSemaphore*>(info->wait_semaphores[i]));
        }
        sk_info.fWaitSemaphores = wait_sems.data();
        sk_info.fNumWaitSemaphores = wait_sems.size();
    }
    std::vector<skgpu::graphite::BackendSemaphore> signal_sems;
    if (info->signal_semaphores && info->signal_semaphore_count > 0) {
        signal_sems.reserve(info->signal_semaphore_count);
        for (size_t i = 0; i < info->signal_semaphore_count; ++i) {
            signal_sems.push_back(*reinterpret_cast<const skgpu::graphite::BackendSemaphore*>(info->signal_semaphores[i]));
        }
        sk_info.fSignalSemaphores = signal_sems.data();
        sk_info.fNumSignalSemaphores = signal_sems.size();
    }
    if (info->finished_proc) {
        auto* w = new GraphiteFinishedWrapper{ info->finished_ctx, info->finished_proc };
        sk_info.fFinishedContext = w;
        sk_info.fFinishedProc = graphite_finished_trampoline;
    }
    skgpu::graphite::InsertStatus status = asCtx(ctx)->insertRecording(sk_info);
    return static_cast<int>(static_cast<skgpu::graphite::InsertStatus::V>(status));
#else
    (void)ctx; (void)info;
    return 1;
#endif
}

bool skz_graphite_context_submit(skz_graphite_context_t* ctx, bool sync_cpu) {
#if defined(SK_GRAPHITE)
    return asCtx(ctx)->submit(sync_cpu ? skgpu::graphite::SyncToCpu::kYes
                                       : skgpu::graphite::SyncToCpu::kNo);
#else
    (void)ctx; (void)sync_cpu;
    return false;
#endif
}

bool skz_graphite_context_submit_ex(
    skz_graphite_context_t* ctx,
    bool sync_cpu,
    bool mark_frame_boundary,
    uint64_t frame_id,
    void* finished_ctx,
    skz_graphite_finished_fn finished_proc)
{
#if defined(SK_GRAPHITE)
    skgpu::graphite::SubmitInfo info{};
    info.fSync = sync_cpu ? skgpu::graphite::SyncToCpu::kYes : skgpu::graphite::SyncToCpu::kNo;
    info.fMarkBoundary = mark_frame_boundary ? skgpu::graphite::MarkFrameBoundary::kYes
                                             : skgpu::graphite::MarkFrameBoundary::kNo;
    info.fFrameID = frame_id;
    if (finished_proc) {
        auto* w = new GraphiteFinishedWrapper{ finished_ctx, finished_proc };
        info.fFinishedContext = w;
        info.fFinishedProc = graphite_finished_trampoline;
    }
    return asCtx(ctx)->submit(info);
#else
    (void)ctx; (void)sync_cpu; (void)mark_frame_boundary; (void)frame_id;
    (void)finished_ctx; (void)finished_proc;
    return false;
#endif
}

bool skz_graphite_context_has_unfinished_gpu_work(const skz_graphite_context_t* ctx) {
#if defined(SK_GRAPHITE)
    return asCtx(ctx)->hasUnfinishedGpuWork();
#else
    (void)ctx; return false;
#endif
}

bool skz_graphite_context_has_pending_gpu_work(const skz_graphite_context_t* ctx) {
#if defined(SK_GRAPHITE)
    return asCtx(ctx)->hasPendingGPUWork();
#else
    (void)ctx; return false;
#endif
}

void skz_graphite_context_check_async_work_completion(skz_graphite_context_t* ctx) {
#if defined(SK_GRAPHITE)
    asCtx(ctx)->checkAsyncWorkCompletion();
#else
    (void)ctx;
#endif
}

bool skz_graphite_context_is_device_lost(const skz_graphite_context_t* ctx) {
#if defined(SK_GRAPHITE)
    return asCtx(ctx)->isDeviceLost();
#else
    (void)ctx; return true;
#endif
}

int32_t skz_graphite_context_max_texture_size(const skz_graphite_context_t* ctx) {
#if defined(SK_GRAPHITE)
    return asCtx(ctx)->maxTextureSize();
#else
    (void)ctx; return 0;
#endif
}

bool skz_graphite_context_supports_protected_content(const skz_graphite_context_t* ctx) {
#if defined(SK_GRAPHITE)
    return asCtx(ctx)->supportsProtectedContent();
#else
    (void)ctx; return false;
#endif
}

void skz_graphite_context_free_gpu_resources(skz_graphite_context_t* ctx) {
#if defined(SK_GRAPHITE)
    asCtx(ctx)->freeGpuResources();
#else
    (void)ctx;
#endif
}

void skz_graphite_context_perform_deferred_cleanup(skz_graphite_context_t* ctx, int64_t ms_not_used) {
#if defined(SK_GRAPHITE)
    asCtx(ctx)->performDeferredCleanup(std::chrono::milliseconds(ms_not_used));
#else
    (void)ctx; (void)ms_not_used;
#endif
}

size_t skz_graphite_context_current_budgeted_bytes(const skz_graphite_context_t* ctx) {
#if defined(SK_GRAPHITE)
    return asCtx(ctx)->currentBudgetedBytes();
#else
    (void)ctx; return 0;
#endif
}

size_t skz_graphite_context_current_purgeable_bytes(const skz_graphite_context_t* ctx) {
#if defined(SK_GRAPHITE)
    return asCtx(ctx)->currentPurgeableBytes();
#else
    (void)ctx; return 0;
#endif
}

size_t skz_graphite_context_max_budgeted_bytes(const skz_graphite_context_t* ctx) {
#if defined(SK_GRAPHITE)
    return asCtx(ctx)->maxBudgetedBytes();
#else
    (void)ctx; return 0;
#endif
}

void skz_graphite_context_set_max_budgeted_bytes(skz_graphite_context_t* ctx, size_t max_bytes) {
#if defined(SK_GRAPHITE)
    asCtx(ctx)->setMaxBudgetedBytes(max_bytes);
#else
    (void)ctx; (void)max_bytes;
#endif
}

void skz_graphite_context_delete_backend_texture(skz_graphite_context_t* ctx, const skz_graphite_backend_texture_t* tex) {
#if defined(SK_GRAPHITE)
    if (!tex) return;
    asCtx(ctx)->deleteBackendTexture(*reinterpret_cast<const skgpu::graphite::BackendTexture*>(tex));
#else
    (void)ctx; (void)tex;
#endif
}

void skz_graphite_context_async_rescale_and_read_pixels_surface(
    skz_graphite_context_t* ctx,
    const skz_surface_t* src,
    const skz_image_info_t* dst_info,
    skz_irect_t src_rect,
    int rescale_gamma,
    int rescale_mode,
    void* cb_ctx,
    skz_async_read_pixels_fn cb)
{
#if defined(SK_GRAPHITE)
    auto* w = new GraphiteAsyncReadWrapper{ cb_ctx, cb };
    asCtx(ctx)->asyncRescaleAndReadPixels(
        reinterpret_cast<const SkSurface*>(src),
        skz::toSk(*dst_info),
        skz::toSk(src_rect),
        static_cast<SkImage::RescaleGamma>(rescale_gamma != 0),
        static_cast<SkImage::RescaleMode>(rescale_mode),
        graphite_async_read_trampoline,
        w);
#else
    (void)ctx; (void)src; (void)dst_info; (void)src_rect; (void)rescale_gamma; (void)rescale_mode;
    if (cb) cb(cb_ctx, 0, nullptr, nullptr);
#endif
}

void skz_graphite_context_async_rescale_and_read_pixels_image(
    skz_graphite_context_t* ctx,
    const skz_image_t* src,
    const skz_image_info_t* dst_info,
    skz_irect_t src_rect,
    int rescale_gamma,
    int rescale_mode,
    void* cb_ctx,
    skz_async_read_pixels_fn cb)
{
#if defined(SK_GRAPHITE)
    auto* w = new GraphiteAsyncReadWrapper{ cb_ctx, cb };
    asCtx(ctx)->asyncRescaleAndReadPixels(
        reinterpret_cast<const SkImage*>(src),
        skz::toSk(*dst_info),
        skz::toSk(src_rect),
        static_cast<SkImage::RescaleGamma>(rescale_gamma != 0),
        static_cast<SkImage::RescaleMode>(rescale_mode),
        graphite_async_read_trampoline,
        w);
#else
    (void)ctx; (void)src; (void)dst_info; (void)src_rect; (void)rescale_gamma; (void)rescale_mode;
    if (cb) cb(cb_ctx, 0, nullptr, nullptr);
#endif
}

void skz_graphite_context_async_rescale_and_read_pixels_yuv420_surface(
    skz_graphite_context_t* ctx,
    const skz_surface_t* src,
    int yuv_color_space,
    skz_color_space_t* dst_cs,
    skz_irect_t src_rect,
    skz_isize_t dst_size,
    int rescale_gamma,
    int rescale_mode,
    void* cb_ctx,
    skz_async_read_pixels_fn cb)
{
#if defined(SK_GRAPHITE)
    auto* w = new GraphiteAsyncReadWrapper{ cb_ctx, cb };
    asCtx(ctx)->asyncRescaleAndReadPixelsYUV420(
        reinterpret_cast<const SkSurface*>(src),
        static_cast<SkYUVColorSpace>(yuv_color_space),
        sk_ref_sp(reinterpret_cast<SkColorSpace*>(dst_cs)),
        skz::toSk(src_rect),
        skz::toSk(dst_size),
        static_cast<SkImage::RescaleGamma>(rescale_gamma != 0),
        static_cast<SkImage::RescaleMode>(rescale_mode),
        graphite_async_read_trampoline,
        w);
#else
    (void)ctx; (void)src; (void)yuv_color_space; (void)dst_cs; (void)src_rect; (void)dst_size;
    (void)rescale_gamma; (void)rescale_mode;
    if (cb) cb(cb_ctx, 0, nullptr, nullptr);
#endif
}

// ============================================================================
// Recorder & Recording
// ============================================================================
void skz_graphite_recorder_destroy(skz_graphite_recorder_t* rec) {
#if defined(SK_GRAPHITE)
    delete reinterpret_cast<skgpu::graphite::Recorder*>(rec);
#else
    (void)rec;
#endif
}

skz_graphite_recording_t* skz_graphite_recorder_snap(skz_graphite_recorder_t* rec) {
#if defined(SK_GRAPHITE)
    auto recording = reinterpret_cast<skgpu::graphite::Recorder*>(rec)->snap();
    return reinterpret_cast<skz_graphite_recording_t*>(recording.release());
#else
    (void)rec; return nullptr;
#endif
}

int32_t skz_graphite_recorder_max_texture_size(const skz_graphite_recorder_t* rec) {
#if defined(SK_GRAPHITE)
    return reinterpret_cast<const skgpu::graphite::Recorder*>(rec)->maxTextureSize();
#else
    (void)rec; return 0;
#endif
}

skz_canvas_t* skz_graphite_recorder_make_deferred_canvas(skz_graphite_recorder_t* rec, const skz_image_info_t* info, const skz_graphite_texture_info_t* tex_info) {
#if defined(SK_GRAPHITE)
    if (!info || !tex_info) return nullptr;
    SkCanvas* canvas = reinterpret_cast<skgpu::graphite::Recorder*>(rec)->makeDeferredCanvas(
        skz::toSk(*info),
        *reinterpret_cast<const skgpu::graphite::TextureInfo*>(tex_info));
    return reinterpret_cast<skz_canvas_t*>(canvas);
#else
    (void)rec; (void)info; (void)tex_info; return nullptr;
#endif
}

skz_graphite_backend_texture_t* skz_graphite_recorder_create_backend_texture(skz_graphite_recorder_t* rec, int32_t width, int32_t height, const skz_graphite_texture_info_t* tex_info) {
#if defined(SK_GRAPHITE)
    if (!tex_info) return nullptr;
    auto bt = reinterpret_cast<skgpu::graphite::Recorder*>(rec)->createBackendTexture(
        SkISize::Make(width, height),
        *reinterpret_cast<const skgpu::graphite::TextureInfo*>(tex_info));
    if (!bt.isValid()) return nullptr;
    return reinterpret_cast<skz_graphite_backend_texture_t*>(new skgpu::graphite::BackendTexture(bt));
#else
    (void)rec; (void)width; (void)height; (void)tex_info; return nullptr;
#endif
}

bool skz_graphite_recorder_update_backend_texture(skz_graphite_recorder_t* rec, const skz_graphite_backend_texture_t* tex, const skz_image_info_t* info, const void* pixels, size_t row_bytes) {
#if defined(SK_GRAPHITE)
    if (!tex || !info || !pixels) return false;
    SkPixmap pm(skz::toSk(*info), pixels, row_bytes);
    return reinterpret_cast<skgpu::graphite::Recorder*>(rec)->updateBackendTexture(
        *reinterpret_cast<const skgpu::graphite::BackendTexture*>(tex),
        &pm,
        1);
#else
    (void)rec; (void)tex; (void)info; (void)pixels; (void)row_bytes; return false;
#endif
}

void skz_graphite_recorder_delete_backend_texture(skz_graphite_recorder_t* rec, const skz_graphite_backend_texture_t* tex) {
#if defined(SK_GRAPHITE)
    if (!tex) return;
    reinterpret_cast<skgpu::graphite::Recorder*>(rec)->deleteBackendTexture(
        *reinterpret_cast<const skgpu::graphite::BackendTexture*>(tex));
#else
    (void)rec; (void)tex;
#endif
}

void skz_graphite_recorder_free_gpu_resources(skz_graphite_recorder_t* rec) {
#if defined(SK_GRAPHITE)
    reinterpret_cast<skgpu::graphite::Recorder*>(rec)->freeGpuResources();
#else
    (void)rec;
#endif
}

void skz_graphite_recorder_perform_deferred_cleanup(skz_graphite_recorder_t* rec, int64_t ms_not_used) {
#if defined(SK_GRAPHITE)
    reinterpret_cast<skgpu::graphite::Recorder*>(rec)->performDeferredCleanup(
        std::chrono::milliseconds(ms_not_used));
#else
    (void)rec; (void)ms_not_used;
#endif
}

size_t skz_graphite_recorder_current_budgeted_bytes(const skz_graphite_recorder_t* rec) {
#if defined(SK_GRAPHITE)
    return reinterpret_cast<const skgpu::graphite::Recorder*>(rec)->currentBudgetedBytes();
#else
    (void)rec; return 0;
#endif
}

size_t skz_graphite_recorder_current_purgeable_bytes(const skz_graphite_recorder_t* rec) {
#if defined(SK_GRAPHITE)
    return reinterpret_cast<const skgpu::graphite::Recorder*>(rec)->currentPurgeableBytes();
#else
    (void)rec; return 0;
#endif
}

size_t skz_graphite_recorder_max_budgeted_bytes(const skz_graphite_recorder_t* rec) {
#if defined(SK_GRAPHITE)
    return reinterpret_cast<const skgpu::graphite::Recorder*>(rec)->maxBudgetedBytes();
#else
    (void)rec; return 0;
#endif
}

void skz_graphite_recorder_set_max_budgeted_bytes(skz_graphite_recorder_t* rec, size_t max_bytes) {
#if defined(SK_GRAPHITE)
    reinterpret_cast<skgpu::graphite::Recorder*>(rec)->setMaxBudgetedBytes(max_bytes);
#else
    (void)rec; (void)max_bytes;
#endif
}

void skz_graphite_recording_destroy(skz_graphite_recording_t* recording) {
#if defined(SK_GRAPHITE)
    delete reinterpret_cast<skgpu::graphite::Recording*>(recording);
#else
    (void)recording;
#endif
}

// ============================================================================
// TextureInfo & BackendTexture
// ============================================================================
void skz_graphite_texture_info_destroy(skz_graphite_texture_info_t* info) {
#if defined(SK_GRAPHITE)
    delete reinterpret_cast<skgpu::graphite::TextureInfo*>(info);
#else
    (void)info;
#endif
}

bool skz_graphite_texture_info_is_valid(const skz_graphite_texture_info_t* info) {
#if defined(SK_GRAPHITE)
    return info && reinterpret_cast<const skgpu::graphite::TextureInfo*>(info)->isValid();
#else
    (void)info; return false;
#endif
}

uint8_t skz_graphite_texture_info_sample_count(const skz_graphite_texture_info_t* info) {
#if defined(SK_GRAPHITE)
    return static_cast<uint8_t>(reinterpret_cast<const skgpu::graphite::TextureInfo*>(info)->sampleCount());
#else
    (void)info; return 1;
#endif
}

bool skz_graphite_texture_info_is_mipmapped(const skz_graphite_texture_info_t* info) {
#if defined(SK_GRAPHITE)
    return reinterpret_cast<const skgpu::graphite::TextureInfo*>(info)->mipmapped() == skgpu::Mipmapped::kYes;
#else
    (void)info; return false;
#endif
}

skz_data_t* skz_graphite_texture_info_to_string(const skz_graphite_texture_info_t* info) {
#if defined(SK_GRAPHITE)
    SkString s = reinterpret_cast<const skgpu::graphite::TextureInfo*>(info)->toString();
    return reinterpret_cast<skz_data_t*>(SkData::MakeWithCopy(s.data(), s.size()).release());
#else
    (void)info; return nullptr;
#endif
}

void skz_graphite_backend_texture_destroy(skz_graphite_backend_texture_t* tex) {
#if defined(SK_GRAPHITE)
    delete reinterpret_cast<skgpu::graphite::BackendTexture*>(tex);
#else
    (void)tex;
#endif
}

bool skz_graphite_backend_texture_is_valid(const skz_graphite_backend_texture_t* tex) {
#if defined(SK_GRAPHITE)
    return tex && reinterpret_cast<const skgpu::graphite::BackendTexture*>(tex)->isValid();
#else
    (void)tex; return false;
#endif
}

int32_t skz_graphite_backend_texture_width(const skz_graphite_backend_texture_t* tex) {
#if defined(SK_GRAPHITE)
    return reinterpret_cast<const skgpu::graphite::BackendTexture*>(tex)->dimensions().width();
#else
    (void)tex; return 0;
#endif
}

int32_t skz_graphite_backend_texture_height(const skz_graphite_backend_texture_t* tex) {
#if defined(SK_GRAPHITE)
    return reinterpret_cast<const skgpu::graphite::BackendTexture*>(tex)->dimensions().height();
#else
    (void)tex; return 0;
#endif
}

skz_graphite_texture_info_t* skz_graphite_backend_texture_get_info(const skz_graphite_backend_texture_t* tex) {
#if defined(SK_GRAPHITE)
    if (!tex) return nullptr;
    const auto& ti = reinterpret_cast<const skgpu::graphite::BackendTexture*>(tex)->info();
    if (!ti.isValid()) return nullptr;
    return reinterpret_cast<skz_graphite_texture_info_t*>(new skgpu::graphite::TextureInfo(ti));
#else
    (void)tex; return nullptr;
#endif
}

// ============================================================================
// Surfaces & Images
// ============================================================================
skz_surface_t* skz_graphite_surface_make_render_target(skz_graphite_recorder_t* rec, const skz_image_info_t* info, bool mipmapped, const skz_surface_props_t* props, const char* label) {
#if defined(SK_GRAPHITE)
    if (!rec || !info) return nullptr;
    SkSurfaceProps sp = props ? skz::toSk(*props) : SkSurfaceProps();
    auto surf = SkSurfaces::RenderTarget(
        reinterpret_cast<skgpu::graphite::Recorder*>(rec),
        skz::toSk(*info),
        mipmapped ? skgpu::Mipmapped::kYes : skgpu::Mipmapped::kNo,
        props ? &sp : nullptr,
        label ? std::string_view(label) : std::string_view{});
    return reinterpret_cast<skz_surface_t*>(surf.release());
#else
    (void)rec; (void)info; (void)mipmapped; (void)props; (void)label; return nullptr;
#endif
}

skz_surface_t* skz_graphite_surface_wrap_backend_texture(skz_graphite_recorder_t* rec, const skz_graphite_backend_texture_t* tex, skz_color_space_t* cs, const skz_surface_props_t* props, const char* label) {
#if defined(SK_GRAPHITE)
    if (!rec || !tex) return nullptr;
    SkSurfaceProps sp = props ? skz::toSk(*props) : SkSurfaceProps();
    auto surf = SkSurfaces::WrapBackendTexture(
        reinterpret_cast<skgpu::graphite::Recorder*>(rec),
        *reinterpret_cast<const skgpu::graphite::BackendTexture*>(tex),
        sk_ref_sp(reinterpret_cast<SkColorSpace*>(cs)),
        props ? &sp : nullptr,
        nullptr,
        nullptr,
        label ? std::string_view(label) : std::string_view{});
    return reinterpret_cast<skz_surface_t*>(surf.release());
#else
    (void)rec; (void)tex; (void)cs; (void)props; (void)label; return nullptr;
#endif
}

skz_image_t* skz_graphite_surface_as_image(const skz_surface_t* surface) {
#if defined(SK_GRAPHITE)
    if (!surface) return nullptr;
    auto img = SkSurfaces::AsImage(sk_ref_sp(reinterpret_cast<const SkSurface*>(surface)));
    return reinterpret_cast<skz_image_t*>(img.release());
#else
    (void)surface; return nullptr;
#endif
}

skz_image_t* skz_graphite_surface_as_image_copy(const skz_surface_t* surface, const skz_irect_t* subset, bool mipmapped) {
#if defined(SK_GRAPHITE)
    if (!surface) return nullptr;
    SkIRect sub{};
    if (subset) sub = skz::toSk(*subset);
    auto img = SkSurfaces::AsImageCopy(
        sk_ref_sp(reinterpret_cast<const SkSurface*>(surface)),
        subset ? &sub : nullptr,
        mipmapped ? skgpu::Mipmapped::kYes : skgpu::Mipmapped::kNo);
    return reinterpret_cast<skz_image_t*>(img.release());
#else
    (void)surface; (void)subset; (void)mipmapped; return nullptr;
#endif
}

skz_image_t* skz_graphite_image_wrap_texture(skz_graphite_recorder_t* rec, const skz_graphite_backend_texture_t* tex, int alpha_type, skz_color_space_t* cs, int origin, bool generate_mipmaps, const char* label) {
#if defined(SK_GRAPHITE)
    if (!rec || !tex) return nullptr;
    auto img = SkImages::WrapTexture(
        reinterpret_cast<skgpu::graphite::Recorder*>(rec),
        *reinterpret_cast<const skgpu::graphite::BackendTexture*>(tex),
        static_cast<SkAlphaType>(alpha_type),
        sk_ref_sp(reinterpret_cast<SkColorSpace*>(cs)),
        origin == 0 ? skgpu::Origin::kTopLeft : skgpu::Origin::kBottomLeft,
        generate_mipmaps ? SkImages::GenerateMipmapsFromBase::kYes : SkImages::GenerateMipmapsFromBase::kNo,
        nullptr,
        nullptr,
        label ? std::string_view(label) : std::string_view{});
    return reinterpret_cast<skz_image_t*>(img.release());
#else
    (void)rec; (void)tex; (void)alpha_type; (void)cs; (void)origin; (void)generate_mipmaps; (void)label;
    return nullptr;
#endif
}

skz_image_t* skz_graphite_image_texture_from_image(skz_graphite_recorder_t* rec, const skz_image_t* img, bool mipmapped) {
#if defined(SK_GRAPHITE)
    if (!rec || !img) return nullptr;
    SkImage::RequiredProperties props{};
    props.fMipmapped = mipmapped;
    auto out = SkImages::TextureFromImage(
        reinterpret_cast<skgpu::graphite::Recorder*>(rec),
        reinterpret_cast<const SkImage*>(img),
        props);
    return reinterpret_cast<skz_image_t*>(out.release());
#else
    (void)rec; (void)img; (void)mipmapped; return nullptr;
#endif
}

skz_image_t* skz_graphite_image_subset_texture_from(skz_graphite_recorder_t* rec, const skz_image_t* img, const skz_irect_t* subset, bool mipmapped) {
#if defined(SK_GRAPHITE)
    if (!rec || !img || !subset) return nullptr;
    SkImage::RequiredProperties props{};
    props.fMipmapped = mipmapped;
    auto out = SkImages::SubsetTextureFrom(
        reinterpret_cast<skgpu::graphite::Recorder*>(rec),
        reinterpret_cast<const SkImage*>(img),
        skz::toSk(*subset),
        props);
    return reinterpret_cast<skz_image_t*>(out.release());
#else
    (void)rec; (void)img; (void)subset; (void)mipmapped; return nullptr;
#endif
}

skz_image_t* skz_graphite_image_texture_from_yuva_pixmaps(skz_graphite_recorder_t* rec, const skz_yuva_info_t* yuva_info, const skz_yuva_plane_t* planes, size_t plane_count, bool mipmapped, bool limit_to_max_tex, skz_color_space_t* dst_cs, const char* label) {
#if defined(SK_GRAPHITE)
    if (!rec || !yuva_info || !planes || plane_count == 0 || plane_count > SkYUVAInfo::kMaxPlanes) {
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
    SkImage::RequiredProperties props{};
    props.fMipmapped = mipmapped;
    auto out = SkImages::TextureFromYUVAPixmaps(
        reinterpret_cast<skgpu::graphite::Recorder*>(rec),
        yuva,
        props,
        limit_to_max_tex,
        sk_ref_sp(reinterpret_cast<SkColorSpace*>(dst_cs)),
        label ? std::string_view(label) : std::string_view{});
    return reinterpret_cast<skz_image_t*>(out.release());
#else
    (void)rec; (void)yuva_info; (void)planes; (void)plane_count;
    (void)mipmapped; (void)limit_to_max_tex; (void)dst_cs; (void)label;
    return nullptr;
#endif
}

skz_image_t* skz_graphite_image_make_with_filter(skz_graphite_recorder_t* rec, skz_image_t* src, const skz_image_filter_t* filter, skz_irect_t subset, skz_irect_t clip_bounds, skz_irect_t* out_subset, skz_ipoint_t* out_offset) {
#if defined(SK_GRAPHITE)
    if (!rec || !src || !filter || !out_subset || !out_offset) return nullptr;
    SkIRect sk_out_subset{};
    SkIPoint sk_out_offset{};
    auto out = SkImages::MakeWithFilter(
        reinterpret_cast<skgpu::graphite::Recorder*>(rec),
        sk_ref_sp(reinterpret_cast<SkImage*>(src)),
        reinterpret_cast<const SkImageFilter*>(filter),
        skz::toSk(subset),
        skz::toSk(clip_bounds),
        &sk_out_subset,
        &sk_out_offset);
    if (!out) return nullptr;
    *out_subset = skz::fromSk(sk_out_subset);
    *out_offset = skz::fromSk(sk_out_offset);
    return reinterpret_cast<skz_image_t*>(out.release());
#else
    (void)rec; (void)src; (void)filter; (void)subset; (void)clip_bounds; (void)out_subset; (void)out_offset;
    return nullptr;
#endif
}

// ============================================================================
// PrecompileContext
// ============================================================================
void skz_graphite_precompile_context_destroy(skz_graphite_precompile_context_t* pctx) {
#if defined(SK_GRAPHITE)
    delete reinterpret_cast<skgpu::graphite::PrecompileContext*>(pctx);
#else
    (void)pctx;
#endif
}

bool skz_graphite_precompile_context_precompile_key(skz_graphite_precompile_context_t* pctx, skz_data_t* serialized_key) {
#if defined(SK_GRAPHITE)
    if (!pctx || !serialized_key) return false;
    return reinterpret_cast<skgpu::graphite::PrecompileContext*>(pctx)->precompile(
        sk_ref_sp(reinterpret_cast<SkData*>(serialized_key)));
#else
    (void)pctx; (void)serialized_key; return false;
#endif
}

skz_data_t* skz_graphite_precompile_context_get_pipeline_label(skz_graphite_precompile_context_t* pctx, skz_data_t* serialized_key, uint32_t* out_hash) {
#if defined(SK_GRAPHITE)
    if (!pctx || !serialized_key) return nullptr;
    uint32_t hash = 0;
    std::string label = reinterpret_cast<skgpu::graphite::PrecompileContext*>(pctx)->getPipelineLabel(
        sk_ref_sp(reinterpret_cast<SkData*>(serialized_key)),
        out_hash ? &hash : nullptr);
    if (out_hash) *out_hash = hash;
    if (label.empty()) return nullptr;
    return reinterpret_cast<skz_data_t*>(SkData::MakeWithCopy(label.data(), label.size()).release());
#else
    (void)pctx; (void)serialized_key; (void)out_hash; return nullptr;
#endif
}

void skz_graphite_precompile_context_purge_not_used(skz_graphite_precompile_context_t* pctx, int64_t ms_not_used) {
#if defined(SK_GRAPHITE)
    if (!pctx) return;
    reinterpret_cast<skgpu::graphite::PrecompileContext*>(pctx)->purgePipelinesNotUsedInMs(
        std::chrono::milliseconds(ms_not_used));
#else
    (void)pctx; (void)ms_not_used;
#endif
}

void skz_graphite_precompile_default_paints(
    skz_graphite_precompile_context_t* pctx,
    uint16_t draw_type_flags,
    const skz_graphite_render_pass_props_t* props,
    size_t props_count,
    const int* blend_modes,
    size_t blend_mode_count,
    bool dither)
{
#if defined(SK_GRAPHITE) && defined(SK_ENABLE_PRECOMPILE)
    if (!pctx || !props || props_count == 0) return;
    skgpu::graphite::PaintOptions paint_opts;
    paint_opts.setDither(dither);
    if (blend_modes && blend_mode_count > 0) {
        std::vector<SkBlendMode> bms;
        bms.reserve(blend_mode_count);
        for (size_t i = 0; i < blend_mode_count; ++i) {
            bms.push_back(static_cast<SkBlendMode>(blend_modes[i]));
        }
        paint_opts.setBlendModes(bms);
    }
    std::vector<skgpu::graphite::RenderPassProperties> rps;
    rps.reserve(props_count);
    for (size_t i = 0; i < props_count; ++i) {
        skgpu::graphite::RenderPassProperties rp{};
        rp.fDSFlags = static_cast<skgpu::graphite::DepthStencilFlags>(props[i].depth_stencil_flags);
        rp.fDstCT = static_cast<SkColorType>(props[i].color_type);
        rp.fDstCS = sk_ref_sp(reinterpret_cast<SkColorSpace*>(props[i].color_space));
        rp.fRequiresMSAA = props[i].requires_msaa;
        rps.push_back(std::move(rp));
    }
    skgpu::graphite::Precompile(
        reinterpret_cast<skgpu::graphite::PrecompileContext*>(pctx),
        paint_opts,
        static_cast<skgpu::graphite::DrawTypeFlags>(draw_type_flags),
        rps);
#else
    (void)pctx; (void)draw_type_flags; (void)props; (void)props_count;
    (void)blend_modes; (void)blend_mode_count; (void)dither;
#endif
}

void skz_graphite_context_sync_pipeline_data(skz_graphite_context_t* ctx, size_t max_size) {
#if defined(SK_GRAPHITE)
    asCtx(ctx)->syncPipelineData(max_size);
#else
    (void)ctx; (void)max_size;
#endif
}

skz_graphite_backend_semaphore_t* skz_graphite_backend_semaphore_make_vulkan(void* vk_semaphore) {
#if defined(SK_GRAPHITE) && defined(SK_VULKAN)
    auto sem = skgpu::graphite::BackendSemaphores::MakeVulkan(reinterpret_cast<VkSemaphore>(vk_semaphore));
    if (!sem.isValid()) return nullptr;
    return reinterpret_cast<skz_graphite_backend_semaphore_t*>(new skgpu::graphite::BackendSemaphore(sem));
#else
    (void)vk_semaphore; return nullptr;
#endif
}

void skz_graphite_backend_semaphore_destroy(skz_graphite_backend_semaphore_t* sem) {
#if defined(SK_GRAPHITE)
    delete reinterpret_cast<skgpu::graphite::BackendSemaphore*>(sem);
#else
    (void)sem;
#endif
}

bool skz_graphite_backend_semaphore_is_valid(const skz_graphite_backend_semaphore_t* sem) {
#if defined(SK_GRAPHITE)
    return sem && reinterpret_cast<const skgpu::graphite::BackendSemaphore*>(sem)->isValid();
#else
    (void)sem; return false;
#endif
}

skz_graphite_texture_info_t* skz_graphite_texture_info_make_vulkan(
    uint32_t sample_count,
    bool mipmapped,
    uint32_t vk_flags,
    uint32_t vk_format,
    uint32_t vk_tiling,
    uint32_t vk_usage,
    uint32_t vk_sharing_mode,
    uint32_t vk_aspect_mask)
{
#if defined(SK_GRAPHITE) && defined(SK_VULKAN)
    skgpu::graphite::VulkanTextureInfo vk_info(
        static_cast<VkSampleCountFlagBits>(sample_count > 0 ? sample_count : 1),
        mipmapped ? skgpu::Mipmapped::kYes : skgpu::Mipmapped::kNo,
        static_cast<VkImageCreateFlags>(vk_flags),
        static_cast<VkFormat>(vk_format),
        static_cast<VkImageTiling>(vk_tiling),
        static_cast<VkImageUsageFlags>(vk_usage),
        static_cast<VkSharingMode>(vk_sharing_mode),
        static_cast<VkImageAspectFlags>(vk_aspect_mask),
        skgpu::VulkanYcbcrConversionInfo{});
    auto ti = skgpu::graphite::TextureInfos::MakeVulkan(vk_info);
    if (!ti.isValid()) return nullptr;
    return reinterpret_cast<skz_graphite_texture_info_t*>(new skgpu::graphite::TextureInfo(ti));
#else
    (void)sample_count; (void)mipmapped; (void)vk_flags; (void)vk_format;
    (void)vk_tiling; (void)vk_usage; (void)vk_sharing_mode; (void)vk_aspect_mask;
    return nullptr;
#endif
}

skz_graphite_backend_texture_t* skz_graphite_backend_texture_make_vulkan(
    int32_t width,
    int32_t height,
    const skz_graphite_texture_info_t* tex_info,
    uint32_t vk_image_layout,
    uint32_t queue_family_index,
    uint64_t vk_image)
{
#if defined(SK_GRAPHITE) && defined(SK_VULKAN)
    if (!tex_info) return nullptr;
    skgpu::graphite::VulkanTextureInfo vk_ti{};
    if (!skgpu::graphite::TextureInfos::GetVulkanTextureInfo(
            *reinterpret_cast<const skgpu::graphite::TextureInfo*>(tex_info), &vk_ti)) {
        return nullptr;
    }
    auto bt = skgpu::graphite::BackendTextures::MakeVulkan(
        SkISize::Make(width, height),
        vk_ti,
        static_cast<VkImageLayout>(vk_image_layout),
        queue_family_index,
        reinterpret_cast<VkImage>(static_cast<uintptr_t>(vk_image)),
        skgpu::VulkanAlloc{});
    if (!bt.isValid()) return nullptr;
    return reinterpret_cast<skz_graphite_backend_texture_t*>(new skgpu::graphite::BackendTexture(bt));
#else
    (void)width; (void)height; (void)tex_info; (void)vk_image_layout;
    (void)queue_family_index; (void)vk_image;
    return nullptr;
#endif
}

skz_image_t* skz_graphite_image_promise_texture_from(
    skz_graphite_recorder_t* rec,
    int32_t width,
    int32_t height,
    const skz_graphite_texture_info_t* tex_info,
    int color_type,
    int alpha_type,
    skz_color_space_t* cs,
    int origin,
    bool is_volatile,
    skz_graphite_promise_fulfill_fn fulfill_fn,
    skz_graphite_promise_release_fn image_release_fn,
    skz_graphite_promise_release_fn texture_release_fn,
    void* image_ctx,
    const char* label)
{
#if defined(SK_GRAPHITE)
    if (!rec || !tex_info || !fulfill_fn) return nullptr;
    struct PromiseBridge {
        void* user_ctx;
        skz_graphite_promise_fulfill_fn fulfill;
        skz_graphite_promise_release_fn image_release;
        skz_graphite_promise_release_fn texture_release;
    };
    struct TexReleaseBridge {
        void* user_tex_ctx;
        skz_graphite_promise_release_fn fn;
    };
    auto* bridge = new PromiseBridge{ image_ctx, fulfill_fn, image_release_fn, texture_release_fn };
    auto sk_fulfill = [](SkImages::GraphitePromiseTextureFulfillContext p)
        -> std::tuple<skgpu::graphite::BackendTexture, SkImages::GraphitePromiseTextureReleaseContext> {
        auto* b = static_cast<PromiseBridge*>(p);
        void* user_rel_ctx = nullptr;
        skz_graphite_backend_texture_t* raw_bt = b->fulfill(b->user_ctx, &user_rel_ctx);
        if (!raw_bt) {
            return { skgpu::graphite::BackendTexture(), nullptr };
        }
        auto* cpp_bt = reinterpret_cast<skgpu::graphite::BackendTexture*>(raw_bt);
        skgpu::graphite::BackendTexture copy = *cpp_bt;
        delete cpp_bt;
        auto* rel = new TexReleaseBridge{ user_rel_ctx, b->texture_release };
        return { copy, rel };
    };
    auto sk_img_rel = [](SkImages::GraphitePromiseImageContext p) {
        auto* b = static_cast<PromiseBridge*>(p);
        if (b->image_release) b->image_release(b->user_ctx);
        delete b;
    };
    auto sk_tex_rel = [](SkImages::GraphitePromiseTextureReleaseContext p) {
        auto* r = static_cast<TexReleaseBridge*>(p);
        if (r) {
            if (r->fn) r->fn(r->user_tex_ctx);
            delete r;
        }
    };
    SkColorInfo ci(
        static_cast<SkColorType>(color_type),
        static_cast<SkAlphaType>(alpha_type),
        sk_ref_sp(reinterpret_cast<SkColorSpace*>(cs)));
    auto img = SkImages::PromiseTextureFrom(
        reinterpret_cast<skgpu::graphite::Recorder*>(rec),
        SkISize::Make(width, height),
        *reinterpret_cast<const skgpu::graphite::TextureInfo*>(tex_info),
        ci,
        origin == 0 ? skgpu::Origin::kTopLeft : skgpu::Origin::kBottomLeft,
        is_volatile ? skgpu::graphite::Volatile::kYes : skgpu::graphite::Volatile::kNo,
        sk_fulfill,
        sk_img_rel,
        sk_tex_rel,
        bridge,
        label ? std::string_view(label) : std::string_view{});
    return reinterpret_cast<skz_image_t*>(img.release());
#else
    (void)rec; (void)width; (void)height; (void)tex_info; (void)color_type; (void)alpha_type;
    (void)cs; (void)origin; (void)is_volatile; (void)fulfill_fn; (void)image_release_fn;
    (void)texture_release_fn; (void)image_ctx; (void)label;
    return nullptr;
#endif
}

// Fine-grained Precompile API
skz_graphite_paint_options_t* skz_graphite_paint_options_new(void) {
#if defined(SK_GRAPHITE) && defined(SK_ENABLE_PRECOMPILE)
    return reinterpret_cast<skz_graphite_paint_options_t*>(new skgpu::graphite::PaintOptions());
#else
    return nullptr;
#endif
}

void skz_graphite_paint_options_destroy(skz_graphite_paint_options_t* opts) {
#if defined(SK_GRAPHITE) && defined(SK_ENABLE_PRECOMPILE)
    delete reinterpret_cast<skgpu::graphite::PaintOptions*>(opts);
#else
    (void)opts;
#endif
}

void skz_graphite_paint_options_set_shaders(skz_graphite_paint_options_t* opts, skz_graphite_precompile_shader_t* const* shaders, size_t count) {
#if defined(SK_GRAPHITE) && defined(SK_ENABLE_PRECOMPILE)
    std::vector<sk_sp<skgpu::graphite::PrecompileShader>> vec;
    vec.reserve(count);
    for (size_t i = 0; i < count; ++i) {
        vec.push_back(sk_ref_sp(reinterpret_cast<skgpu::graphite::PrecompileShader*>(shaders[i])));
    }
    reinterpret_cast<skgpu::graphite::PaintOptions*>(opts)->setShaders(vec);
#else
    (void)opts; (void)shaders; (void)count;
#endif
}

void skz_graphite_paint_options_set_color_filters(skz_graphite_paint_options_t* opts, skz_graphite_precompile_color_filter_t* const* filters, size_t count) {
#if defined(SK_GRAPHITE) && defined(SK_ENABLE_PRECOMPILE)
    std::vector<sk_sp<skgpu::graphite::PrecompileColorFilter>> vec;
    vec.reserve(count);
    for (size_t i = 0; i < count; ++i) {
        vec.push_back(sk_ref_sp(reinterpret_cast<skgpu::graphite::PrecompileColorFilter*>(filters[i])));
    }
    reinterpret_cast<skgpu::graphite::PaintOptions*>(opts)->setColorFilters(vec);
#else
    (void)opts; (void)filters; (void)count;
#endif
}

void skz_graphite_paint_options_set_image_filters(skz_graphite_paint_options_t* opts, skz_graphite_precompile_image_filter_t* const* filters, size_t count) {
#if defined(SK_GRAPHITE) && defined(SK_ENABLE_PRECOMPILE)
    std::vector<sk_sp<skgpu::graphite::PrecompileImageFilter>> vec;
    vec.reserve(count);
    for (size_t i = 0; i < count; ++i) {
        vec.push_back(sk_ref_sp(reinterpret_cast<skgpu::graphite::PrecompileImageFilter*>(filters[i])));
    }
    reinterpret_cast<skgpu::graphite::PaintOptions*>(opts)->setImageFilters(vec);
#else
    (void)opts; (void)filters; (void)count;
#endif
}

void skz_graphite_paint_options_set_blend_modes(skz_graphite_paint_options_t* opts, const int* blend_modes, size_t count) {
#if defined(SK_GRAPHITE) && defined(SK_ENABLE_PRECOMPILE)
    std::vector<SkBlendMode> vec;
    vec.reserve(count);
    for (size_t i = 0; i < count; ++i) {
        vec.push_back(static_cast<SkBlendMode>(blend_modes[i]));
    }
    reinterpret_cast<skgpu::graphite::PaintOptions*>(opts)->setBlendModes(vec);
#else
    (void)opts; (void)blend_modes; (void)count;
#endif
}

void skz_graphite_paint_options_set_blenders(skz_graphite_paint_options_t* opts, skz_graphite_precompile_blender_t* const* blenders, size_t count) {
#if defined(SK_GRAPHITE) && defined(SK_ENABLE_PRECOMPILE)
    std::vector<sk_sp<skgpu::graphite::PrecompileBlender>> vec;
    vec.reserve(count);
    for (size_t i = 0; i < count; ++i) {
        vec.push_back(sk_ref_sp(reinterpret_cast<skgpu::graphite::PrecompileBlender*>(blenders[i])));
    }
    reinterpret_cast<skgpu::graphite::PaintOptions*>(opts)->setBlenders(vec);
#else
    (void)opts; (void)blenders; (void)count;
#endif
}

void skz_graphite_paint_options_set_dither(skz_graphite_paint_options_t* opts, bool dither) {
#if defined(SK_GRAPHITE) && defined(SK_ENABLE_PRECOMPILE)
    reinterpret_cast<skgpu::graphite::PaintOptions*>(opts)->setDither(dither);
#else
    (void)opts; (void)dither;
#endif
}

void skz_graphite_paint_options_set_paint_color_is_opaque(skz_graphite_paint_options_t* opts, bool is_opaque) {
#if defined(SK_GRAPHITE) && defined(SK_ENABLE_PRECOMPILE)
    reinterpret_cast<skgpu::graphite::PaintOptions*>(opts)->setPaintColorIsOpaque(is_opaque);
#else
    (void)opts; (void)is_opaque;
#endif
}

void skz_graphite_precompile(
    skz_graphite_precompile_context_t* pctx,
    const skz_graphite_paint_options_t* paint_opts,
    uint16_t draw_type_flags,
    const skz_graphite_render_pass_props_t* props,
    size_t props_count)
{
#if defined(SK_GRAPHITE) && defined(SK_ENABLE_PRECOMPILE)
    if (!pctx || !paint_opts || !props || props_count == 0) return;
    std::vector<skgpu::graphite::RenderPassProperties> rps;
    rps.reserve(props_count);
    for (size_t i = 0; i < props_count; ++i) {
        skgpu::graphite::RenderPassProperties rp{};
        rp.fDSFlags = static_cast<skgpu::graphite::DepthStencilFlags>(props[i].depth_stencil_flags);
        rp.fDstCT = static_cast<SkColorType>(props[i].color_type);
        rp.fDstCS = sk_ref_sp(reinterpret_cast<SkColorSpace*>(props[i].color_space));
        rp.fRequiresMSAA = props[i].requires_msaa;
        rps.push_back(std::move(rp));
    }
    skgpu::graphite::Precompile(
        reinterpret_cast<skgpu::graphite::PrecompileContext*>(pctx),
        *reinterpret_cast<const skgpu::graphite::PaintOptions*>(paint_opts),
        static_cast<skgpu::graphite::DrawTypeFlags>(draw_type_flags),
        rps);
#else
    (void)pctx; (void)paint_opts; (void)draw_type_flags; (void)props; (void)props_count;
#endif
}

skz_graphite_precompile_shader_t* skz_graphite_precompile_shader_color(skz_color_space_t* cs) {
#if defined(SK_GRAPHITE) && defined(SK_ENABLE_PRECOMPILE)
    auto s = cs ? skgpu::graphite::PrecompileShaders::Color(sk_ref_sp(reinterpret_cast<SkColorSpace*>(cs)))
                : skgpu::graphite::PrecompileShaders::Color();
    return reinterpret_cast<skz_graphite_precompile_shader_t*>(s.release());
#else
    (void)cs; return nullptr;
#endif
}

skz_graphite_precompile_shader_t* skz_graphite_precompile_shader_linear_gradient(uint16_t flags) {
#if defined(SK_GRAPHITE) && defined(SK_ENABLE_PRECOMPILE)
    auto f = flags ? static_cast<skgpu::graphite::PrecompileShaders::GradientShaderFlags>(flags)
                   : skgpu::graphite::PrecompileShaders::GradientShaderFlags::kAll;
    return reinterpret_cast<skz_graphite_precompile_shader_t*>(
        skgpu::graphite::PrecompileShaders::LinearGradient(f).release());
#else
    (void)flags; return nullptr;
#endif
}

skz_graphite_precompile_shader_t* skz_graphite_precompile_shader_radial_gradient(uint16_t flags) {
#if defined(SK_GRAPHITE) && defined(SK_ENABLE_PRECOMPILE)
    auto f = flags ? static_cast<skgpu::graphite::PrecompileShaders::GradientShaderFlags>(flags)
                   : skgpu::graphite::PrecompileShaders::GradientShaderFlags::kAll;
    return reinterpret_cast<skz_graphite_precompile_shader_t*>(
        skgpu::graphite::PrecompileShaders::RadialGradient(f).release());
#else
    (void)flags; return nullptr;
#endif
}

skz_graphite_precompile_shader_t* skz_graphite_precompile_shader_sweep_gradient(uint16_t flags) {
#if defined(SK_GRAPHITE) && defined(SK_ENABLE_PRECOMPILE)
    auto f = flags ? static_cast<skgpu::graphite::PrecompileShaders::GradientShaderFlags>(flags)
                   : skgpu::graphite::PrecompileShaders::GradientShaderFlags::kAll;
    return reinterpret_cast<skz_graphite_precompile_shader_t*>(
        skgpu::graphite::PrecompileShaders::SweepGradient(f).release());
#else
    (void)flags; return nullptr;
#endif
}

skz_graphite_precompile_shader_t* skz_graphite_precompile_shader_two_point_conical_gradient(uint16_t flags) {
#if defined(SK_GRAPHITE) && defined(SK_ENABLE_PRECOMPILE)
    auto f = flags ? static_cast<skgpu::graphite::PrecompileShaders::GradientShaderFlags>(flags)
                   : skgpu::graphite::PrecompileShaders::GradientShaderFlags::kAll;
    return reinterpret_cast<skz_graphite_precompile_shader_t*>(
        skgpu::graphite::PrecompileShaders::TwoPointConicalGradient(f).release());
#else
    (void)flags; return nullptr;
#endif
}

skz_graphite_precompile_shader_t* skz_graphite_precompile_shader_image(uint16_t flags) {
#if defined(SK_GRAPHITE) && defined(SK_ENABLE_PRECOMPILE)
    auto f = static_cast<skgpu::graphite::PrecompileShaders::ImageShaderFlags>(flags);
    return reinterpret_cast<skz_graphite_precompile_shader_t*>(
        skgpu::graphite::PrecompileShaders::Image(f).release());
#else
    (void)flags; return nullptr;
#endif
}

skz_graphite_precompile_shader_t* skz_graphite_precompile_shader_yuv_image(uint16_t flags) {
#if defined(SK_GRAPHITE) && defined(SK_ENABLE_PRECOMPILE)
    auto f = flags ? static_cast<skgpu::graphite::PrecompileShaders::YUVImageShaderFlags>(flags)
                   : skgpu::graphite::PrecompileShaders::YUVImageShaderFlags::kExcludeCubic;
    return reinterpret_cast<skz_graphite_precompile_shader_t*>(
        skgpu::graphite::PrecompileShaders::YUVImage(f).release());
#else
    (void)flags; return nullptr;
#endif
}

skz_graphite_precompile_shader_t* skz_graphite_precompile_shader_fractal_noise(void) {
#if defined(SK_GRAPHITE) && defined(SK_ENABLE_PRECOMPILE)
    return reinterpret_cast<skz_graphite_precompile_shader_t*>(
        skgpu::graphite::PrecompileShaders::MakeFractalNoise().release());
#else
    return nullptr;
#endif
}

skz_graphite_precompile_shader_t* skz_graphite_precompile_shader_turbulence(void) {
#if defined(SK_GRAPHITE) && defined(SK_ENABLE_PRECOMPILE)
    return reinterpret_cast<skz_graphite_precompile_shader_t*>(
        skgpu::graphite::PrecompileShaders::MakeTurbulence().release());
#else
    return nullptr;
#endif
}

skz_graphite_precompile_shader_t* skz_graphite_precompile_shader_local_matrix(const skz_graphite_precompile_shader_t* shader, bool is_perspective) {
#if defined(SK_GRAPHITE) && defined(SK_ENABLE_PRECOMPILE)
    return reinterpret_cast<skz_graphite_precompile_shader_t*>(
        reinterpret_cast<const skgpu::graphite::PrecompileShader*>(shader)->makeWithLocalMatrix(is_perspective).release());
#else
    (void)shader; (void)is_perspective; return nullptr;
#endif
}

void skz_graphite_precompile_shader_unref(skz_graphite_precompile_shader_t* shader) {
#if defined(SK_GRAPHITE) && defined(SK_ENABLE_PRECOMPILE)
    reinterpret_cast<skgpu::graphite::PrecompileShader*>(shader)->unref();
#else
    (void)shader;
#endif
}

skz_graphite_precompile_color_filter_t* skz_graphite_precompile_color_filter_blend(const int* blend_modes, size_t count) {
#if defined(SK_GRAPHITE) && defined(SK_ENABLE_PRECOMPILE)
    if (blend_modes && count > 0) {
        std::vector<SkBlendMode> bms;
        bms.reserve(count);
        for (size_t i = 0; i < count; ++i) bms.push_back(static_cast<SkBlendMode>(blend_modes[i]));
        return reinterpret_cast<skz_graphite_precompile_color_filter_t*>(
            skgpu::graphite::PrecompileColorFilters::Blend(bms).release());
    }
    return reinterpret_cast<skz_graphite_precompile_color_filter_t*>(
        skgpu::graphite::PrecompileColorFilters::Blend().release());
#else
    (void)blend_modes; (void)count; return nullptr;
#endif
}

skz_graphite_precompile_color_filter_t* skz_graphite_precompile_color_filter_matrix(bool clamp) {
#if defined(SK_GRAPHITE) && defined(SK_ENABLE_PRECOMPILE)
    return reinterpret_cast<skz_graphite_precompile_color_filter_t*>(
        skgpu::graphite::PrecompileColorFilters::Matrix(clamp).release());
#else
    (void)clamp; return nullptr;
#endif
}

skz_graphite_precompile_color_filter_t* skz_graphite_precompile_color_filter_hsla_matrix(void) {
#if defined(SK_GRAPHITE) && defined(SK_ENABLE_PRECOMPILE)
    return reinterpret_cast<skz_graphite_precompile_color_filter_t*>(
        skgpu::graphite::PrecompileColorFilters::HSLAMatrix().release());
#else
    return nullptr;
#endif
}

skz_graphite_precompile_color_filter_t* skz_graphite_precompile_color_filter_linear_to_srgb(void) {
#if defined(SK_GRAPHITE) && defined(SK_ENABLE_PRECOMPILE)
    return reinterpret_cast<skz_graphite_precompile_color_filter_t*>(
        skgpu::graphite::PrecompileColorFilters::LinearToSRGBGamma().release());
#else
    return nullptr;
#endif
}

skz_graphite_precompile_color_filter_t* skz_graphite_precompile_color_filter_srgb_to_linear(void) {
#if defined(SK_GRAPHITE) && defined(SK_ENABLE_PRECOMPILE)
    return reinterpret_cast<skz_graphite_precompile_color_filter_t*>(
        skgpu::graphite::PrecompileColorFilters::SRGBToLinearGamma().release());
#else
    return nullptr;
#endif
}

skz_graphite_precompile_color_filter_t* skz_graphite_precompile_color_filter_table(void) {
#if defined(SK_GRAPHITE) && defined(SK_ENABLE_PRECOMPILE)
    return reinterpret_cast<skz_graphite_precompile_color_filter_t*>(
        skgpu::graphite::PrecompileColorFilters::Table().release());
#else
    return nullptr;
#endif
}

skz_graphite_precompile_color_filter_t* skz_graphite_precompile_color_filter_lighting(void) {
#if defined(SK_GRAPHITE) && defined(SK_ENABLE_PRECOMPILE)
    return reinterpret_cast<skz_graphite_precompile_color_filter_t*>(
        skgpu::graphite::PrecompileColorFilters::Lighting().release());
#else
    return nullptr;
#endif
}

skz_graphite_precompile_color_filter_t* skz_graphite_precompile_color_filter_luma(void) {
#if defined(SK_GRAPHITE) && defined(SK_ENABLE_PRECOMPILE)
    return reinterpret_cast<skz_graphite_precompile_color_filter_t*>(
        skgpu::graphite::PrecompileColorFilters::Luma().release());
#else
    return nullptr;
#endif
}

void skz_graphite_precompile_color_filter_unref(skz_graphite_precompile_color_filter_t* cf) {
#if defined(SK_GRAPHITE) && defined(SK_ENABLE_PRECOMPILE)
    reinterpret_cast<skgpu::graphite::PrecompileColorFilter*>(cf)->unref();
#else
    (void)cf;
#endif
}

skz_graphite_precompile_image_filter_t* skz_graphite_precompile_image_filter_blur(skz_graphite_precompile_image_filter_t* input) {
#if defined(SK_GRAPHITE) && defined(SK_ENABLE_PRECOMPILE)
    return reinterpret_cast<skz_graphite_precompile_image_filter_t*>(
        skgpu::graphite::PrecompileImageFilters::Blur(
            sk_ref_sp(reinterpret_cast<skgpu::graphite::PrecompileImageFilter*>(input))).release());
#else
    (void)input; return nullptr;
#endif
}

skz_graphite_precompile_image_filter_t* skz_graphite_precompile_image_filter_color_filter(skz_graphite_precompile_color_filter_t* cf, skz_graphite_precompile_image_filter_t* input) {
#if defined(SK_GRAPHITE) && defined(SK_ENABLE_PRECOMPILE)
    return reinterpret_cast<skz_graphite_precompile_image_filter_t*>(
        skgpu::graphite::PrecompileImageFilters::ColorFilter(
            sk_ref_sp(reinterpret_cast<skgpu::graphite::PrecompileColorFilter*>(cf)),
            sk_ref_sp(reinterpret_cast<skgpu::graphite::PrecompileImageFilter*>(input))).release());
#else
    (void)cf; (void)input; return nullptr;
#endif
}

skz_graphite_precompile_image_filter_t* skz_graphite_precompile_image_filter_blend(int blend_mode, skz_graphite_precompile_image_filter_t* bg, skz_graphite_precompile_image_filter_t* fg) {
#if defined(SK_GRAPHITE) && defined(SK_ENABLE_PRECOMPILE)
    return reinterpret_cast<skz_graphite_precompile_image_filter_t*>(
        skgpu::graphite::PrecompileImageFilters::Blend(
            static_cast<SkBlendMode>(blend_mode),
            sk_ref_sp(reinterpret_cast<skgpu::graphite::PrecompileImageFilter*>(bg)),
            sk_ref_sp(reinterpret_cast<skgpu::graphite::PrecompileImageFilter*>(fg))).release());
#else
    (void)blend_mode; (void)bg; (void)fg; return nullptr;
#endif
}

skz_graphite_precompile_image_filter_t* skz_graphite_precompile_image_filter_lighting(skz_graphite_precompile_image_filter_t* input) {
#if defined(SK_GRAPHITE) && defined(SK_ENABLE_PRECOMPILE)
    return reinterpret_cast<skz_graphite_precompile_image_filter_t*>(
        skgpu::graphite::PrecompileImageFilters::Lighting(
            sk_ref_sp(reinterpret_cast<skgpu::graphite::PrecompileImageFilter*>(input))).release());
#else
    (void)input; return nullptr;
#endif
}

skz_graphite_precompile_image_filter_t* skz_graphite_precompile_image_filter_morphology(skz_graphite_precompile_image_filter_t* input) {
#if defined(SK_GRAPHITE) && defined(SK_ENABLE_PRECOMPILE)
    return reinterpret_cast<skz_graphite_precompile_image_filter_t*>(
        skgpu::graphite::PrecompileImageFilters::Morphology(
            sk_ref_sp(reinterpret_cast<skgpu::graphite::PrecompileImageFilter*>(input))).release());
#else
    (void)input; return nullptr;
#endif
}

skz_graphite_precompile_image_filter_t* skz_graphite_precompile_image_filter_matrix_convolution(skz_graphite_precompile_image_filter_t* input) {
#if defined(SK_GRAPHITE) && defined(SK_ENABLE_PRECOMPILE)
    return reinterpret_cast<skz_graphite_precompile_image_filter_t*>(
        skgpu::graphite::PrecompileImageFilters::MatrixConvolution(
            sk_ref_sp(reinterpret_cast<skgpu::graphite::PrecompileImageFilter*>(input))).release());
#else
    (void)input; return nullptr;
#endif
}

void skz_graphite_precompile_image_filter_unref(skz_graphite_precompile_image_filter_t* f) {
#if defined(SK_GRAPHITE) && defined(SK_ENABLE_PRECOMPILE)
    reinterpret_cast<skgpu::graphite::PrecompileImageFilter*>(f)->unref();
#else
    (void)f;
#endif
}

skz_graphite_precompile_blender_t* skz_graphite_precompile_blender_mode(int blend_mode) {
#if defined(SK_GRAPHITE) && defined(SK_ENABLE_PRECOMPILE)
    return reinterpret_cast<skz_graphite_precompile_blender_t*>(
        skgpu::graphite::PrecompileBlenders::Mode(static_cast<SkBlendMode>(blend_mode)).release());
#else
    (void)blend_mode; return nullptr;
#endif
}

skz_graphite_precompile_blender_t* skz_graphite_precompile_blender_arithmetic(void) {
#if defined(SK_GRAPHITE) && defined(SK_ENABLE_PRECOMPILE)
    return reinterpret_cast<skz_graphite_precompile_blender_t*>(
        skgpu::graphite::PrecompileBlenders::Arithmetic().release());
#else
    return nullptr;
#endif
}

void skz_graphite_precompile_blender_unref(skz_graphite_precompile_blender_t* b) {
#if defined(SK_GRAPHITE) && defined(SK_ENABLE_PRECOMPILE)
    reinterpret_cast<skgpu::graphite::PrecompileBlender*>(b)->unref();
#else
    (void)b;
#endif
}

}  // extern "C"
