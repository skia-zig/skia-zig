#ifndef SKIA_ZIG_GPU_INTERNAL_H
#define SKIA_ZIG_GPU_INTERNAL_H

#include "sk_internal.h"

#if defined(SK_GANESH)
#include "include/core/SkData.h"
#include "include/core/SkExecutor.h"
#include "include/gpu/ganesh/GrContextOptions.h"

#include <memory>

namespace skz {

class GaneshPersistentCacheBridge final : public GrContextOptions::PersistentCache {
public:
    GaneshPersistentCacheBridge(void* ctx, skz_gpu_cache_load_fn load_fn, skz_gpu_cache_store_fn store_fn)
        : fCtx(ctx), fLoad(load_fn), fStore(store_fn) {}

    sk_sp<SkData> load(const SkData& key) override {
        if (!fLoad) return nullptr;
        skz_data_t* raw = fLoad(fCtx, key.data(), key.size());
        if (!raw) return nullptr;
        return sk_sp<SkData>(reinterpret_cast<SkData*>(raw));
    }

    void store(const SkData& key, const SkData& data) override {
        if (!fStore) return;
        fStore(fCtx, key.data(), key.size(), data.data(), data.size());
    }

private:
    void* fCtx;
    skz_gpu_cache_load_fn fLoad;
    skz_gpu_cache_store_fn fStore;
};

struct GaneshOwnedContextResources {
    std::unique_ptr<SkExecutor> executor;
    std::unique_ptr<GaneshPersistentCacheBridge> cache;
};

inline void ganesh_delete_owned_resources(void* p) {
    delete static_cast<GaneshOwnedContextResources*>(p);
}

inline GrContextOptions toSkGaneshContextOptions(
    const skz_gpu_context_options_t* opts,
    GaneshOwnedContextResources** out_owned)
{
    GrContextOptions out{};
    if (out_owned) *out_owned = nullptr;
    if (!opts) return out;
    if (opts->glyph_cache_texture_maximum_bytes > 0) {
        out.fGlyphCacheTextureMaximumBytes = opts->glyph_cache_texture_maximum_bytes;
    }
    if (opts->minimum_staging_buffer_size > 0) {
        out.fMinimumStagingBufferSize = opts->minimum_staging_buffer_size;
    }
    if (opts->max_texture_size_override > 0) {
        out.fMaxTextureSizeOverride = opts->max_texture_size_override;
    }
    out.fAvoidStencilBuffers = opts->avoid_stencil_buffers;
    out.fAllowPathMaskCaching = opts->allow_path_mask_caching;
    out.fShaderCacheStrategy = static_cast<GrContextOptions::ShaderCacheStrategy>(opts->shader_cache_strategy);

    if (opts->executor_threads > 0 || opts->cache_load || opts->cache_store) {
        auto* owned = new GaneshOwnedContextResources{};
        if (opts->executor_threads > 0) {
            owned->executor = SkExecutor::MakeFIFOThreadPool(opts->executor_threads);
            out.fExecutor = owned->executor.get();
        }
        if (opts->cache_load || opts->cache_store) {
            owned->cache = std::make_unique<GaneshPersistentCacheBridge>(
                opts->cache_ctx, opts->cache_load, opts->cache_store);
            out.fPersistentCache = owned->cache.get();
        }
        out.fContextDeleteContext = owned;
        out.fContextDeleteProc = ganesh_delete_owned_resources;
        if (out_owned) *out_owned = owned;
    }
    return out;
}

}  // namespace skz
#endif  // SK_GANESH

#endif  // SKIA_ZIG_GPU_INTERNAL_H
