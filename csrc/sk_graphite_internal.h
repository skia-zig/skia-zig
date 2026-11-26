#ifndef SKIA_ZIG_GRAPHITE_INTERNAL_H
#define SKIA_ZIG_GRAPHITE_INTERNAL_H

#include "sk_internal.h"

#if defined(SK_GRAPHITE)
#include "include/core/SkData.h"
#include "include/core/SkExecutor.h"
#include "include/gpu/graphite/Context.h"
#include "include/gpu/graphite/ContextOptions.h"
#include "include/gpu/graphite/PersistentPipelineStorage.h"

#include <memory>
#include <string>

namespace skz {

class GraphitePersistentStorageBridge final : public skgpu::graphite::PersistentPipelineStorage {
public:
    GraphitePersistentStorageBridge(
        void* ctx,
        skz_graphite_pipeline_load_fn load_fn,
        skz_graphite_pipeline_store_fn store_fn)
        : fCtx(ctx), fLoad(load_fn), fStore(store_fn) {}

    sk_sp<SkData> load() override {
        if (!fLoad) return nullptr;
        skz_data_t* raw = fLoad(fCtx);
        if (!raw) return nullptr;
        return sk_sp<SkData>(reinterpret_cast<SkData*>(raw));
    }

    void store(const SkData& data) override {
        if (!fStore) return;
        fStore(fCtx, data.data(), data.size());
    }

private:
    void* fCtx;
    skz_graphite_pipeline_load_fn fLoad;
    skz_graphite_pipeline_store_fn fStore;
};

struct GraphiteContextHolder {
    std::unique_ptr<SkExecutor> executor;
    std::unique_ptr<GraphitePersistentStorageBridge> persistent_storage;
    std::unique_ptr<skgpu::graphite::Context> ctx;
    void* user_pipeline_ctx = nullptr;
    skz_graphite_pipeline_caching_fn user_pipeline_cb = nullptr;

    ~GraphiteContextHolder() {
        // Destroy Context before executor and persistent_storage so Graphite stops using them first.
        ctx.reset();
        persistent_storage.reset();
        executor.reset();
    }

    static void pipeline_caching_trampoline(
        void* cb_ctx,
        skgpu::graphite::ContextOptions::PipelineCacheOp op,
        const std::string& label,
        uint32_t unique_key_hash,
        bool from_precompile,
        sk_sp<SkData> pipeline_data)
    {
        auto* holder = static_cast<GraphiteContextHolder*>(cb_ctx);
        if (!holder || !holder->user_pipeline_cb) return;
        holder->user_pipeline_cb(
            holder->user_pipeline_ctx,
            static_cast<int>(op),
            label.data(),
            label.size(),
            unique_key_hash,
            from_precompile,
            reinterpret_cast<skz_data_t*>(pipeline_data.get()));
    }
};

inline skgpu::graphite::ContextOptions toSkGraphiteContextOptions(
    const skz_graphite_context_options_t* opts,
    GraphiteContextHolder* holder)
{
    skgpu::graphite::ContextOptions out{};
    if (!opts) return out;
    if (opts->internal_multisample_count > 0) {
        out.fInternalMultisampleCount = skgpu::graphite::ToSampleCount(opts->internal_multisample_count);
    }
    if (opts->gpu_budget_bytes > 0) {
        out.fGpuBudgetInBytes = opts->gpu_budget_bytes;
    }
    out.fRequireOrderedRecordings = opts->require_ordered_recordings;
    out.fDisableDriverCorrectnessWorkarounds = opts->disable_driver_correctness_workarounds;
    out.fSetBackendLabels = opts->set_backend_labels;
    out.fAvoidDepthMode = opts->avoid_depth_mode;
    if (holder) {
        if (opts->executor_threads > 0) {
            holder->executor = SkExecutor::MakeFIFOThreadPool(opts->executor_threads);
            out.fExecutor = holder->executor.get();
        }
        if (opts->pipeline_callback) {
            holder->user_pipeline_ctx = opts->pipeline_callback_ctx;
            holder->user_pipeline_cb = opts->pipeline_callback;
            out.fPipelineCallbackContext = holder;
            out.fPipelineCachingCallback = &GraphiteContextHolder::pipeline_caching_trampoline;
        }
        if (opts->persistent_storage_load || opts->persistent_storage_store) {
            holder->persistent_storage = std::make_unique<GraphitePersistentStorageBridge>(
                opts->persistent_storage_ctx,
                opts->persistent_storage_load,
                opts->persistent_storage_store);
            out.fPersistentPipelineStorage = holder->persistent_storage.get();
        }
    }
    return out;
}

}  // namespace skz
#endif  // SK_GRAPHITE

#endif  // SKIA_ZIG_GRAPHITE_INTERNAL_H
