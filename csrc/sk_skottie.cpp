#include "sk_internal.h"

#ifdef SKZ_HAS_SKOTTIE
#include "include/core/SkCanvas.h"
#include "include/core/SkFontMgr.h"
#include "include/core/SkImage.h"
#include "include/core/SkM44.h"
#include "include/core/SkStream.h"
#include "include/core/SkString.h"
#include "modules/skottie/include/Skottie.h"
#include "modules/skottie/include/SkottieProperty.h"
#include "modules/skottie/include/SlotManager.h"
#include "modules/skresources/include/SkResources.h"
#include "modules/sksg/include/SkSGInvalidationController.h"

namespace {
class SkzMarkerObserver final : public skottie::MarkerObserver {
public:
    SkzMarkerObserver(void* ctx, skz_skottie_marker_fn cb) : fCtx(ctx), fCb(cb) {}
    void onMarker(const char name[], float t0, float t1) override {
        if (fCb) fCb(fCtx, name, t0, t1);
    }
private:
    void* fCtx;
    skz_skottie_marker_fn fCb;
};

class SkzStaticImageAsset final : public skresources::ImageAsset {
public:
    explicit SkzStaticImageAsset(sk_sp<SkImage> img) : fImg(std::move(img)) {}
    bool isMultiFrame() override { return false; }
    sk_sp<SkImage> getFrame(float) override { return fImg; }
private:
    sk_sp<SkImage> fImg;
};
}  // namespace
#endif

extern "C" {

skz_skottie_animation_t* skz_skottie_make_from_bytes(const uint8_t* json, size_t len, skz_font_mgr_t* font_mgr) {
    return skz_skottie_make_from_bytes_ex(json, len, font_mgr, nullptr, 0, nullptr, nullptr, nullptr);
}

skz_skottie_animation_t* skz_skottie_make_from_bytes_with_slots(const uint8_t* json, size_t len, skz_font_mgr_t* font_mgr, skz_skottie_slot_manager_t** out_slot_manager) {
    return skz_skottie_make_from_bytes_ex(json, len, font_mgr, nullptr, 0, nullptr, nullptr, out_slot_manager);
}

skz_skottie_animation_t* skz_skottie_make_from_bytes_ex(const uint8_t* json, size_t len, skz_font_mgr_t* font_mgr, skz_resource_provider_t* rp, uint32_t builder_flags, void* marker_ctx, skz_skottie_marker_fn marker_cb, skz_skottie_slot_manager_t** out_slot_manager) {
#ifdef SKZ_HAS_SKOTTIE
    skottie::Animation::Builder builder(builder_flags);
    if (font_mgr) {
        builder.setFontManager(sk_ref_sp(reinterpret_cast<SkFontMgr*>(font_mgr)));
    }
    if (rp) {
        builder.setResourceProvider(sk_ref_sp(reinterpret_cast<skresources::ResourceProvider*>(rp)));
    }
    if (marker_cb) {
        builder.setMarkerObserver(sk_make_sp<SkzMarkerObserver>(marker_ctx, marker_cb));
    }
    SkMemoryStream stream(json, len, /*copyData=*/false);
    auto anim = builder.make(&stream);
    if (out_slot_manager) {
        auto sm = builder.getSlotManager();
        *out_slot_manager = reinterpret_cast<skz_skottie_slot_manager_t*>(sm ? sk_ref_sp(sm.get()).release() : nullptr);
    }
    return reinterpret_cast<skz_skottie_animation_t*>(anim.release());
#else
    (void)json; (void)len; (void)font_mgr; (void)rp; (void)builder_flags; (void)marker_ctx; (void)marker_cb;
    if (out_slot_manager) *out_slot_manager = nullptr;
    return nullptr;
#endif
}

double skz_skottie_duration(const skz_skottie_animation_t* anim) {
#ifdef SKZ_HAS_SKOTTIE
    return reinterpret_cast<const skottie::Animation*>(anim)->duration();
#else
    (void)anim; return 0.0;
#endif
}

double skz_skottie_fps(const skz_skottie_animation_t* anim) {
#ifdef SKZ_HAS_SKOTTIE
    return reinterpret_cast<const skottie::Animation*>(anim)->fps();
#else
    (void)anim; return 0.0;
#endif
}

double skz_skottie_in_point(const skz_skottie_animation_t* anim) {
#ifdef SKZ_HAS_SKOTTIE
    return reinterpret_cast<const skottie::Animation*>(anim)->inPoint();
#else
    (void)anim; return 0.0;
#endif
}

double skz_skottie_out_point(const skz_skottie_animation_t* anim) {
#ifdef SKZ_HAS_SKOTTIE
    return reinterpret_cast<const skottie::Animation*>(anim)->outPoint();
#else
    (void)anim; return 0.0;
#endif
}

skz_size_t skz_skottie_size(const skz_skottie_animation_t* anim) {
#ifdef SKZ_HAS_SKOTTIE
    return skz::fromSk(reinterpret_cast<const skottie::Animation*>(anim)->size());
#else
    (void)anim; return {0, 0};
#endif
}

void skz_skottie_seek(skz_skottie_animation_t* anim, float normalized_t) {
#ifdef SKZ_HAS_SKOTTIE
    reinterpret_cast<skottie::Animation*>(anim)->seek(normalized_t);
#else
    (void)anim; (void)normalized_t;
#endif
}

skz_rect_t skz_skottie_seek_with_invalidation(skz_skottie_animation_t* anim, float normalized_t) {
#ifdef SKZ_HAS_SKOTTIE
    sksg::InvalidationController ic;
    reinterpret_cast<skottie::Animation*>(anim)->seek(normalized_t, &ic);
    return skz::fromSk(ic.bounds());
#else
    (void)anim; (void)normalized_t;
    return {0, 0, 0, 0};
#endif
}

void skz_skottie_seek_frame(skz_skottie_animation_t* anim, double frame) {
#ifdef SKZ_HAS_SKOTTIE
    reinterpret_cast<skottie::Animation*>(anim)->seekFrame(frame);
#else
    (void)anim; (void)frame;
#endif
}

skz_rect_t skz_skottie_seek_frame_with_invalidation(skz_skottie_animation_t* anim, double frame) {
#ifdef SKZ_HAS_SKOTTIE
    sksg::InvalidationController ic;
    reinterpret_cast<skottie::Animation*>(anim)->seekFrame(frame, &ic);
    return skz::fromSk(ic.bounds());
#else
    (void)anim; (void)frame;
    return {0, 0, 0, 0};
#endif
}

void skz_skottie_seek_frame_time(skz_skottie_animation_t* anim, double seconds) {
#ifdef SKZ_HAS_SKOTTIE
    reinterpret_cast<skottie::Animation*>(anim)->seekFrameTime(seconds);
#else
    (void)anim; (void)seconds;
#endif
}

void skz_skottie_render(const skz_skottie_animation_t* anim, skz_canvas_t* canvas, const skz_rect_t* dst, uint32_t flags) {
#ifdef SKZ_HAS_SKOTTIE
    SkRect r;
    const SkRect* r_ptr = dst ? (r = skz::toSk(*dst), &r) : nullptr;
    reinterpret_cast<const skottie::Animation*>(anim)->render(
        reinterpret_cast<SkCanvas*>(canvas),
        r_ptr,
        static_cast<skottie::Animation::RenderFlags>(flags));
#else
    (void)anim; (void)canvas; (void)dst; (void)flags;
#endif
}

void skz_skottie_ref(skz_skottie_animation_t* anim) {
#ifdef SKZ_HAS_SKOTTIE
    reinterpret_cast<skottie::Animation*>(anim)->ref();
#else
    (void)anim;
#endif
}

void skz_skottie_unref(skz_skottie_animation_t* anim) {
#ifdef SKZ_HAS_SKOTTIE
    reinterpret_cast<skottie::Animation*>(anim)->unref();
#else
    (void)anim;
#endif
}

bool skz_skottie_slot_manager_set_color(skz_skottie_slot_manager_t* sm, const char* slot_id, uint32_t color) {
#ifdef SKZ_HAS_SKOTTIE
    return reinterpret_cast<skottie::SlotManager*>(sm)->setColorSlot(SkString(slot_id), color);
#else
    (void)sm; (void)slot_id; (void)color; return false;
#endif
}

bool skz_skottie_slot_manager_get_color(const skz_skottie_slot_manager_t* sm, const char* slot_id, uint32_t* out_color) {
#ifdef SKZ_HAS_SKOTTIE
    auto v = reinterpret_cast<const skottie::SlotManager*>(sm)->getColorSlot(SkString(slot_id));
    if (!v.has_value()) return false;
    if (out_color) *out_color = *v;
    return true;
#else
    (void)sm; (void)slot_id; (void)out_color; return false;
#endif
}

bool skz_skottie_slot_manager_set_scalar(skz_skottie_slot_manager_t* sm, const char* slot_id, float value) {
#ifdef SKZ_HAS_SKOTTIE
    return reinterpret_cast<skottie::SlotManager*>(sm)->setScalarSlot(SkString(slot_id), value);
#else
    (void)sm; (void)slot_id; (void)value; return false;
#endif
}

bool skz_skottie_slot_manager_get_scalar(const skz_skottie_slot_manager_t* sm, const char* slot_id, float* out_value) {
#ifdef SKZ_HAS_SKOTTIE
    auto v = reinterpret_cast<const skottie::SlotManager*>(sm)->getScalarSlot(SkString(slot_id));
    if (!v.has_value()) return false;
    if (out_value) *out_value = *v;
    return true;
#else
    (void)sm; (void)slot_id; (void)out_value; return false;
#endif
}

bool skz_skottie_slot_manager_set_vec2(skz_skottie_slot_manager_t* sm, const char* slot_id, skz_point_t value) {
#ifdef SKZ_HAS_SKOTTIE
    return reinterpret_cast<skottie::SlotManager*>(sm)->setVec2Slot(SkString(slot_id), SkV2{value.x, value.y});
#else
    (void)sm; (void)slot_id; (void)value; return false;
#endif
}

bool skz_skottie_slot_manager_get_vec2(const skz_skottie_slot_manager_t* sm, const char* slot_id, skz_point_t* out_value) {
#ifdef SKZ_HAS_SKOTTIE
    auto v = reinterpret_cast<const skottie::SlotManager*>(sm)->getVec2Slot(SkString(slot_id));
    if (!v.has_value()) return false;
    if (out_value) *out_value = {v->x, v->y};
    return true;
#else
    (void)sm; (void)slot_id; (void)out_value; return false;
#endif
}

bool skz_skottie_slot_manager_set_text_string(skz_skottie_slot_manager_t* sm, const char* slot_id, const uint8_t* utf8, size_t len) {
#ifdef SKZ_HAS_SKOTTIE
    auto* mgr = reinterpret_cast<skottie::SlotManager*>(sm);
    SkString id(slot_id);
    auto current = mgr->getTextSlot(id);
    if (!current.has_value()) return false;
    current->fText = SkString(reinterpret_cast<const char*>(utf8), len);
    return mgr->setTextSlot(id, *current);
#else
    (void)sm; (void)slot_id; (void)utf8; (void)len; return false;
#endif
}

bool skz_skottie_slot_manager_set_image(skz_skottie_slot_manager_t* sm, const char* slot_id, skz_image_t* img) {
#ifdef SKZ_HAS_SKOTTIE
    auto asset = sk_make_sp<SkzStaticImageAsset>(sk_ref_sp(reinterpret_cast<SkImage*>(img)));
    return reinterpret_cast<skottie::SlotManager*>(sm)->setImageSlot(SkString(slot_id), asset);
#else
    (void)sm; (void)slot_id; (void)img; return false;
#endif
}

void skz_skottie_slot_manager_ref(skz_skottie_slot_manager_t* sm) {
#ifdef SKZ_HAS_SKOTTIE
    reinterpret_cast<skottie::SlotManager*>(sm)->ref();
#else
    (void)sm;
#endif
}

void skz_skottie_slot_manager_unref(skz_skottie_slot_manager_t* sm) {
#ifdef SKZ_HAS_SKOTTIE
    reinterpret_cast<skottie::SlotManager*>(sm)->unref();
#else
    (void)sm;
#endif
}

}  // extern "C"
