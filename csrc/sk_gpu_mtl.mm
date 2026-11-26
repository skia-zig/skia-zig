#include "sk_gpu_internal.h"

#ifdef SKZ_HAS_METAL
#import <Metal/Metal.h>
#import <QuartzCore/CAMetalLayer.h>

#include "include/gpu/ganesh/GrBackendSurface.h"
#include "include/gpu/ganesh/GrDirectContext.h"
#include "include/gpu/ganesh/mtl/GrMtlBackendContext.h"
#include "include/gpu/ganesh/mtl/GrMtlBackendSurface.h"
#include "include/gpu/ganesh/mtl/GrMtlDirectContext.h"
#include "include/gpu/ganesh/mtl/SkSurfaceMetal.h"

extern "C" {

skz_direct_context_t* skz_gpu_direct_context_make_metal_default(void) {
    @autoreleasepool {
        id<MTLDevice> device = MTLCreateSystemDefaultDevice();
        if (!device) return nullptr;
        id<MTLCommandQueue> queue = [device newCommandQueue];
        if (!queue) return nullptr;

        GrMtlBackendContext ctx{};
        ctx.fDevice.retain((__bridge const void*)device);
        ctx.fQueue.retain((__bridge const void*)queue);
        return reinterpret_cast<skz_direct_context_t*>(
            GrDirectContexts::MakeMetal(ctx).release());
    }
}

skz_direct_context_t* skz_gpu_direct_context_make_metal(void* mtl_device, void* mtl_queue) {
    if (!mtl_device || !mtl_queue) return nullptr;
    GrMtlBackendContext ctx{};
    ctx.fDevice.retain(mtl_device);
    ctx.fQueue.retain(mtl_queue);
    return reinterpret_cast<skz_direct_context_t*>(
        GrDirectContexts::MakeMetal(ctx).release());
}

skz_direct_context_t* skz_gpu_direct_context_make_metal_default_ex(const skz_gpu_context_options_t* opts) {
    @autoreleasepool {
        id<MTLDevice> device = MTLCreateSystemDefaultDevice();
        if (!device) return nullptr;
        id<MTLCommandQueue> queue = [device newCommandQueue];
        if (!queue) return nullptr;

        GrMtlBackendContext ctx{};
        ctx.fDevice.retain((__bridge const void*)device);
        ctx.fQueue.retain((__bridge const void*)queue);
        skz::GaneshOwnedContextResources* owned = nullptr;
        GrContextOptions gr_opts = skz::toSkGaneshContextOptions(opts, &owned);
        auto dc = GrDirectContexts::MakeMetal(ctx, gr_opts);
        if (!dc && owned) {
            delete owned;
        }
        return reinterpret_cast<skz_direct_context_t*>(dc.release());
    }
}

skz_direct_context_t* skz_gpu_direct_context_make_metal_ex(void* mtl_device, void* mtl_queue, const skz_gpu_context_options_t* opts) {
    if (!mtl_device || !mtl_queue) return nullptr;
    GrMtlBackendContext ctx{};
    ctx.fDevice.retain(mtl_device);
    ctx.fQueue.retain(mtl_queue);
    skz::GaneshOwnedContextResources* owned = nullptr;
    GrContextOptions gr_opts = skz::toSkGaneshContextOptions(opts, &owned);
    auto dc = GrDirectContexts::MakeMetal(ctx, gr_opts);
    if (!dc && owned) {
        delete owned;
    }
    return reinterpret_cast<skz_direct_context_t*>(dc.release());
}

skz_backend_texture_t* skz_gpu_backend_texture_make_metal(int32_t width, int32_t height, bool mipmapped, void* mtl_texture) {
    if (!mtl_texture) return nullptr;
    GrMtlTextureInfo info;
    info.fTexture.retain(mtl_texture);
    auto bt = GrBackendTextures::MakeMtl(
        width, height,
        mipmapped ? skgpu::Mipmapped::kYes : skgpu::Mipmapped::kNo,
        info);
    if (!bt.isValid()) return nullptr;
    return reinterpret_cast<skz_backend_texture_t*>(new GrBackendTexture(bt));
}

skz_surface_t* skz_gpu_surface_wrap_ca_metal_layer(skz_direct_context_t* ctx, void* ca_metal_layer, int origin, int32_t sample_count, int color_type, skz_color_space_t* cs, const skz_surface_props_t* props, void** out_drawable) {
    if (!ca_metal_layer || !out_drawable) return nullptr;
    @autoreleasepool {
        GrSurfaceOrigin gr_origin = (origin == 0) ? kTopLeft_GrSurfaceOrigin : kBottomLeft_GrSurfaceOrigin;
        SkSurfaceProps sp = props ? skz::toSk(*props) : SkSurfaceProps();
        GrMTLHandle drawable = nullptr;
        auto surf = SkSurfaces::WrapCAMetalLayer(
            reinterpret_cast<GrDirectContext*>(ctx),
            ca_metal_layer,
            gr_origin,
            sample_count,
            static_cast<SkColorType>(color_type),
            sk_ref_sp(reinterpret_cast<SkColorSpace*>(cs)),
            props ? &sp : nullptr,
            &drawable);
        *out_drawable = const_cast<void*>(drawable);
        return reinterpret_cast<skz_surface_t*>(surf.release());
    }
}

skz_surface_t* skz_gpu_surface_wrap_mtk_view(skz_direct_context_t* ctx, void* mtk_view, int origin, int32_t sample_count, int color_type, skz_color_space_t* cs, const skz_surface_props_t* props) {
    if (!mtk_view) return nullptr;
    @autoreleasepool {
        GrSurfaceOrigin gr_origin = (origin == 0) ? kTopLeft_GrSurfaceOrigin : kBottomLeft_GrSurfaceOrigin;
        SkSurfaceProps sp = props ? skz::toSk(*props) : SkSurfaceProps();
        auto surf = SkSurfaces::WrapMTKView(
            reinterpret_cast<GrDirectContext*>(ctx),
            mtk_view,
            gr_origin,
            sample_count,
            static_cast<SkColorType>(color_type),
            sk_ref_sp(reinterpret_cast<SkColorSpace*>(cs)),
            props ? &sp : nullptr);
        return reinterpret_cast<skz_surface_t*>(surf.release());
    }
}

void skz_gpu_metal_present_drawable(void* mtl_queue, void* mtl_drawable) {
    if (!mtl_queue || !mtl_drawable) return;
    @autoreleasepool {
        id<MTLCommandQueue> queue = (__bridge id<MTLCommandQueue>)mtl_queue;
        id<CAMetalDrawable> drawable = (__bridge_transfer id<CAMetalDrawable>)mtl_drawable;
        id<MTLCommandBuffer> cmd = [queue commandBuffer];
        [cmd presentDrawable:drawable];
        [cmd commit];
    }
}

}  // extern "C"
#endif
