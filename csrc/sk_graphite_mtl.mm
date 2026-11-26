#include "sk_graphite_internal.h"

#ifdef SKZ_HAS_GRAPHITE_METAL
#import <Metal/Metal.h>
#import <QuartzCore/CAMetalLayer.h>

#include "include/gpu/graphite/BackendSemaphore.h"
#include "include/gpu/graphite/BackendTexture.h"
#include "include/gpu/graphite/Recorder.h"
#include "include/gpu/graphite/Surface.h"
#include "include/gpu/graphite/TextureInfo.h"
#include "include/gpu/graphite/mtl/MtlBackendContext.h"
#include "include/gpu/graphite/mtl/MtlGraphiteTypes.h"

extern "C" {

skz_graphite_context_t* skz_graphite_context_make_metal_default(const skz_graphite_context_options_t* opts) {
    @autoreleasepool {
        id<MTLDevice> device = MTLCreateSystemDefaultDevice();
        if (!device) return nullptr;
        id<MTLCommandQueue> queue = [device newCommandQueue];
        if (!queue) return nullptr;

        auto* holder = new skz::GraphiteContextHolder{};
        skgpu::graphite::MtlBackendContext mtl_ctx{};
        mtl_ctx.fDevice.retain((__bridge CFTypeRef)device);
        mtl_ctx.fQueue.retain((__bridge CFTypeRef)queue);

        auto sk_opts = skz::toSkGraphiteContextOptions(opts, holder);
        holder->ctx = skgpu::graphite::ContextFactory::MakeMetal(mtl_ctx, sk_opts);
        if (!holder->ctx) {
            delete holder;
            return nullptr;
        }
        return reinterpret_cast<skz_graphite_context_t*>(holder);
    }
}

skz_graphite_context_t* skz_graphite_context_make_metal(void* mtl_device, void* mtl_queue, const skz_graphite_context_options_t* opts) {
    if (!mtl_device || !mtl_queue) return nullptr;
    @autoreleasepool {
        auto* holder = new skz::GraphiteContextHolder{};
        skgpu::graphite::MtlBackendContext mtl_ctx{};
        mtl_ctx.fDevice.retain(mtl_device);
        mtl_ctx.fQueue.retain(mtl_queue);

        auto sk_opts = skz::toSkGraphiteContextOptions(opts, holder);
        holder->ctx = skgpu::graphite::ContextFactory::MakeMetal(mtl_ctx, sk_opts);
        if (!holder->ctx) {
            delete holder;
            return nullptr;
        }
        return reinterpret_cast<skz_graphite_context_t*>(holder);
    }
}

skz_graphite_texture_info_t* skz_graphite_texture_info_make_metal(
    uint8_t sample_count,
    bool mipmapped,
    uint32_t mtl_pixel_format,
    uint32_t mtl_usage,
    uint32_t mtl_storage_mode,
    bool framebuffer_only)
{
    skgpu::graphite::MtlTextureInfo mtl_info(
        skgpu::graphite::ToSampleCount(sample_count > 0 ? sample_count : 1),
        mipmapped ? skgpu::Mipmapped::kYes : skgpu::Mipmapped::kNo,
        static_cast<MTLPixelFormat>(mtl_pixel_format),
        static_cast<MTLTextureUsage>(mtl_usage),
        static_cast<MTLStorageMode>(mtl_storage_mode),
        framebuffer_only);
    auto ti = skgpu::graphite::TextureInfos::MakeMetal(mtl_info);
    if (!ti.isValid()) return nullptr;
    return reinterpret_cast<skz_graphite_texture_info_t*>(new skgpu::graphite::TextureInfo(ti));
}

skz_graphite_texture_info_t* skz_graphite_texture_info_from_mtl_texture(void* mtl_texture) {
    if (!mtl_texture) return nullptr;
    auto ti = skgpu::graphite::TextureInfos::MakeMetal(mtl_texture);
    if (!ti.isValid()) return nullptr;
    return reinterpret_cast<skz_graphite_texture_info_t*>(new skgpu::graphite::TextureInfo(ti));
}

skz_graphite_backend_texture_t* skz_graphite_backend_texture_make_metal(int32_t width, int32_t height, void* mtl_texture) {
    if (!mtl_texture) return nullptr;
    auto bt = skgpu::graphite::BackendTextures::MakeMetal(SkISize::Make(width, height), mtl_texture);
    if (!bt.isValid()) return nullptr;
    return reinterpret_cast<skz_graphite_backend_texture_t*>(new skgpu::graphite::BackendTexture(bt));
}

void* skz_graphite_backend_texture_get_mtl_texture(const skz_graphite_backend_texture_t* tex) {
    if (!tex) return nullptr;
    CFTypeRef ref = skgpu::graphite::BackendTextures::GetMtlTexture(
        *reinterpret_cast<const skgpu::graphite::BackendTexture*>(tex));
    return const_cast<void*>(ref);
}

skz_graphite_backend_semaphore_t* skz_graphite_backend_semaphore_make_metal(void* mtl_event, uint64_t value) {
    if (!mtl_event) return nullptr;
    auto sem = skgpu::graphite::BackendSemaphores::MakeMetal(mtl_event, value);
    if (!sem.isValid()) return nullptr;
    return reinterpret_cast<skz_graphite_backend_semaphore_t*>(
        new skgpu::graphite::BackendSemaphore(sem));
}

skz_surface_t* skz_graphite_surface_wrap_ca_metal_layer(
    skz_graphite_recorder_t* rec,
    void* ca_metal_layer,
    skz_color_space_t* cs,
    const skz_surface_props_t* props,
    const char* label,
    void** out_drawable)
{
    if (!rec || !ca_metal_layer || !out_drawable) return nullptr;
    @autoreleasepool {
        CAMetalLayer* layer = (__bridge CAMetalLayer*)ca_metal_layer;
        id<CAMetalDrawable> drawable = [layer nextDrawable];
        if (!drawable) {
            *out_drawable = nullptr;
            return nullptr;
        }
        id<MTLTexture> tex = drawable.texture;
        auto bt = skgpu::graphite::BackendTextures::MakeMetal(
            SkISize::Make(static_cast<int>(tex.width), static_cast<int>(tex.height)),
            (__bridge CFTypeRef)tex);
        if (!bt.isValid()) {
            *out_drawable = nullptr;
            return nullptr;
        }
        SkSurfaceProps sp = props ? skz::toSk(*props) : SkSurfaceProps();
        auto surf = SkSurfaces::WrapBackendTexture(
            reinterpret_cast<skgpu::graphite::Recorder*>(rec),
            bt,
            sk_ref_sp(reinterpret_cast<SkColorSpace*>(cs)),
            props ? &sp : nullptr,
            nullptr,
            nullptr,
            label ? std::string_view(label) : std::string_view{});
        if (!surf) {
            *out_drawable = nullptr;
            return nullptr;
        }
        *out_drawable = (__bridge_retained void*)drawable;
        return reinterpret_cast<skz_surface_t*>(surf.release());
    }
}

}  // extern "C"
#endif  // SKZ_HAS_GRAPHITE_METAL
