#include "sk_internal.h"

#include "include/core/SkBlender.h"
#include "include/core/SkColorFilter.h"
#include "include/core/SkColorSpace.h"
#include "include/core/SkImageFilter.h"
#include "include/core/SkMaskFilter.h"
#include "include/core/SkPaint.h"
#include "include/core/SkPath.h"
#include "include/core/SkPathBuilder.h"
#include "include/core/SkPathEffect.h"
#include "include/core/SkPathUtils.h"
#include "include/core/SkShader.h"

extern "C" {

skz_paint_t* skz_paint_new(void) {
    return reinterpret_cast<skz_paint_t*>(new SkPaint());
}

skz_paint_t* skz_paint_clone(const skz_paint_t* paint) {
    return reinterpret_cast<skz_paint_t*>(new SkPaint(*reinterpret_cast<const SkPaint*>(paint)));
}

void skz_paint_destroy(skz_paint_t* paint) {
    delete reinterpret_cast<SkPaint*>(paint);
}

void skz_paint_reset(skz_paint_t* paint) {
    reinterpret_cast<SkPaint*>(paint)->reset();
}

bool skz_paint_is_anti_alias(const skz_paint_t* paint) {
    return reinterpret_cast<const SkPaint*>(paint)->isAntiAlias();
}

void skz_paint_set_anti_alias(skz_paint_t* paint, bool aa) {
    reinterpret_cast<SkPaint*>(paint)->setAntiAlias(aa);
}

bool skz_paint_is_dither(const skz_paint_t* paint) {
    return reinterpret_cast<const SkPaint*>(paint)->isDither();
}

void skz_paint_set_dither(skz_paint_t* paint, bool dither) {
    reinterpret_cast<SkPaint*>(paint)->setDither(dither);
}

int skz_paint_get_style(const skz_paint_t* paint) {
    return static_cast<int>(reinterpret_cast<const SkPaint*>(paint)->getStyle());
}

void skz_paint_set_style(skz_paint_t* paint, int style) {
    reinterpret_cast<SkPaint*>(paint)->setStyle(static_cast<SkPaint::Style>(style));
}

uint32_t skz_paint_get_color(const skz_paint_t* paint) {
    return reinterpret_cast<const SkPaint*>(paint)->getColor();
}

void skz_paint_set_color(skz_paint_t* paint, uint32_t color) {
    reinterpret_cast<SkPaint*>(paint)->setColor(color);
}

skz_color4f_t skz_paint_get_color4f(const skz_paint_t* paint) {
    return skz::fromSk(reinterpret_cast<const SkPaint*>(paint)->getColor4f());
}

void skz_paint_set_color4f(skz_paint_t* paint, skz_color4f_t color, skz_color_space_t* cs) {
    reinterpret_cast<SkPaint*>(paint)->setColor(
        skz::toSk(color),
        reinterpret_cast<SkColorSpace*>(cs));
}

float skz_paint_get_alphaf(const skz_paint_t* paint) {
    return reinterpret_cast<const SkPaint*>(paint)->getAlphaf();
}

void skz_paint_set_alphaf(skz_paint_t* paint, float alpha) {
    reinterpret_cast<SkPaint*>(paint)->setAlphaf(alpha);
}

float skz_paint_get_stroke_width(const skz_paint_t* paint) {
    return reinterpret_cast<const SkPaint*>(paint)->getStrokeWidth();
}

void skz_paint_set_stroke_width(skz_paint_t* paint, float width) {
    reinterpret_cast<SkPaint*>(paint)->setStrokeWidth(width);
}

float skz_paint_get_stroke_miter(const skz_paint_t* paint) {
    return reinterpret_cast<const SkPaint*>(paint)->getStrokeMiter();
}

void skz_paint_set_stroke_miter(skz_paint_t* paint, float miter) {
    reinterpret_cast<SkPaint*>(paint)->setStrokeMiter(miter);
}

int skz_paint_get_stroke_cap(const skz_paint_t* paint) {
    return static_cast<int>(reinterpret_cast<const SkPaint*>(paint)->getStrokeCap());
}

void skz_paint_set_stroke_cap(skz_paint_t* paint, int cap) {
    reinterpret_cast<SkPaint*>(paint)->setStrokeCap(static_cast<SkPaint::Cap>(cap));
}

int skz_paint_get_stroke_join(const skz_paint_t* paint) {
    return static_cast<int>(reinterpret_cast<const SkPaint*>(paint)->getStrokeJoin());
}

void skz_paint_set_stroke_join(skz_paint_t* paint, int join) {
    reinterpret_cast<SkPaint*>(paint)->setStrokeJoin(static_cast<SkPaint::Join>(join));
}

int skz_paint_get_blend_mode(const skz_paint_t* paint) {
    auto opt = reinterpret_cast<const SkPaint*>(paint)->asBlendMode();
    return static_cast<int>(opt.value_or(SkBlendMode::kSrcOver));
}

void skz_paint_set_blend_mode(skz_paint_t* paint, int mode) {
    reinterpret_cast<SkPaint*>(paint)->setBlendMode(static_cast<SkBlendMode>(mode));
}

void skz_paint_set_shader(skz_paint_t* paint, skz_shader_t* shader) {
    reinterpret_cast<SkPaint*>(paint)->setShader(
        sk_ref_sp(reinterpret_cast<SkShader*>(shader)));
}

void skz_paint_set_color_filter(skz_paint_t* paint, skz_color_filter_t* filter) {
    reinterpret_cast<SkPaint*>(paint)->setColorFilter(
        sk_ref_sp(reinterpret_cast<SkColorFilter*>(filter)));
}

void skz_paint_set_mask_filter(skz_paint_t* paint, skz_mask_filter_t* filter) {
    reinterpret_cast<SkPaint*>(paint)->setMaskFilter(
        sk_ref_sp(reinterpret_cast<SkMaskFilter*>(filter)));
}

void skz_paint_set_image_filter(skz_paint_t* paint, skz_image_filter_t* filter) {
    reinterpret_cast<SkPaint*>(paint)->setImageFilter(
        sk_ref_sp(reinterpret_cast<SkImageFilter*>(filter)));
}

void skz_paint_set_path_effect(skz_paint_t* paint, skz_path_effect_t* effect) {
    reinterpret_cast<SkPaint*>(paint)->setPathEffect(
        sk_ref_sp(reinterpret_cast<SkPathEffect*>(effect)));
}

void skz_paint_set_blender(skz_paint_t* paint, skz_blender_t* blender) {
    reinterpret_cast<SkPaint*>(paint)->setBlender(
        sk_ref_sp(reinterpret_cast<SkBlender*>(blender)));
}

skz_path_t* skz_paint_get_fill_path(const skz_paint_t* paint, const skz_path_t* src) {
    SkPathBuilder builder;
    if (!skpathutils::FillPathWithPaint(
            *reinterpret_cast<const SkPath*>(src),
            *reinterpret_cast<const SkPaint*>(paint),
            &builder)) {
        return nullptr;
    }
    return reinterpret_cast<skz_path_t*>(new SkPath(builder.detach()));
}

}  // extern "C"
