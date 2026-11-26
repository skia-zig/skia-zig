#include "sk_internal.h"
#include "include/private/SkGainmapInfo.h"
#include "include/private/SkGainmapShader.h"

#include "include/core/SkBlender.h"
#include "include/core/SkBlurTypes.h"
#include "include/core/SkColorFilter.h"
#include "include/core/SkColorSpace.h"
#include "include/core/SkData.h"
#include "include/core/SkImage.h"
#include "include/core/SkImageFilter.h"
#include "include/core/SkMaskFilter.h"
#include "include/core/SkPaint.h"
#include "include/core/SkPath.h"
#include "include/core/SkPathBuilder.h"
#include "include/core/SkPathEffect.h"
#include "include/core/SkPicture.h"
#include "include/core/SkShader.h"
#include "include/core/SkStrokeRec.h"
#include "include/effects/Sk1DPathEffect.h"
#include "include/effects/Sk2DPathEffect.h"
#include "include/effects/SkBlenders.h"
#include "include/effects/SkBlurMaskFilter.h"
#include "include/effects/SkCornerPathEffect.h"
#include "include/effects/SkDashPathEffect.h"
#include "include/effects/SkDiscretePathEffect.h"
#include "include/effects/SkGradient.h"
#include "include/effects/SkHighContrastFilter.h"
#include "include/effects/SkImageFilters.h"
#include "include/effects/SkLumaColorFilter.h"
#include "include/effects/SkPerlinNoiseShader.h"
#include "include/effects/SkRuntimeEffect.h"
#include "include/effects/SkShaderMaskFilter.h"
#include "include/effects/SkTrimPathEffect.h"

#include <string_view>
#include <vector>

namespace {

SkGradient make_gradient(
    const skz_color4f_t* colors,
    const float* pos,
    size_t count,
    int mode,
    skz_color_space_t* cs = nullptr,
    const skz_gradient_interpolation_t* interp = nullptr) {
    SkSpan<const SkColor4f> color_span(reinterpret_cast<const SkColor4f*>(colors), count);
    SkSpan<const float> pos_span = pos ? SkSpan<const float>(pos, count) : SkSpan<const float>{};
    SkGradient::Colors gc(
        color_span,
        pos_span,
        static_cast<SkTileMode>(mode),
        sk_ref_sp(reinterpret_cast<SkColorSpace*>(cs)));
    SkGradient::Interpolation gi{};
    if (interp) {
        gi.fInPremul = interp->in_premul ? SkGradient::Interpolation::InPremul::kYes
                                         : SkGradient::Interpolation::InPremul::kNo;
        gi.fColorSpace = static_cast<SkGradient::Interpolation::ColorSpace>(interp->color_space);
        gi.fHueMethod = static_cast<SkGradient::Interpolation::HueMethod>(interp->hue_method);
    }
    return SkGradient(gc, gi);
}

SkImageFilters::CropRect make_crop(const skz_rect_t* crop) {
    if (!crop) return {};
    return SkImageFilters::CropRect(skz::toSk(*crop));
}

}  // namespace

extern "C" {

// ============================================================================
// Shader
// ============================================================================
void skz_shader_ref(skz_shader_t* s) { reinterpret_cast<SkShader*>(s)->ref(); }
void skz_shader_unref(skz_shader_t* s) { reinterpret_cast<SkShader*>(s)->unref(); }

skz_shader_t* skz_shader_make_empty(void) {
    return reinterpret_cast<skz_shader_t*>(SkShaders::Empty().release());
}

skz_shader_t* skz_shader_make_color(uint32_t color) {
    return reinterpret_cast<skz_shader_t*>(SkShaders::Color(color).release());
}

skz_shader_t* skz_shader_make_color4f(skz_color4f_t color, skz_color_space_t* cs) {
    return reinterpret_cast<skz_shader_t*>(
        SkShaders::Color(skz::toSk(color), sk_ref_sp(reinterpret_cast<SkColorSpace*>(cs))).release());
}

skz_shader_t* skz_shader_make_blend(int mode, skz_shader_t* dst, skz_shader_t* src) {
    return reinterpret_cast<skz_shader_t*>(
        SkShaders::Blend(
            static_cast<SkBlendMode>(mode),
            sk_ref_sp(reinterpret_cast<SkShader*>(dst)),
            sk_ref_sp(reinterpret_cast<SkShader*>(src))).release());
}

skz_shader_t* skz_shader_make_linear_gradient(skz_point_t p0, skz_point_t p1, const skz_color4f_t* colors, const float* pos, size_t count, int mode, const skz_matrix_t* local_matrix) {
    return skz_shader_make_linear_gradient_ex(p0, p1, colors, pos, count, mode, nullptr, nullptr, local_matrix);
}

skz_shader_t* skz_shader_make_linear_gradient_ex(skz_point_t p0, skz_point_t p1, const skz_color4f_t* colors, const float* pos, size_t count, int mode, skz_color_space_t* cs, const skz_gradient_interpolation_t* interp, const skz_matrix_t* local_matrix) {
    SkPoint pts[2] = { skz::toSk(p0), skz::toSk(p1) };
    SkMatrix m;
    const SkMatrix* m_ptr = local_matrix ? (m = skz::toSk(*local_matrix), &m) : nullptr;
    return reinterpret_cast<skz_shader_t*>(
        SkShaders::LinearGradient(pts, make_gradient(colors, pos, count, mode, cs, interp), m_ptr).release());
}

skz_shader_t* skz_shader_make_radial_gradient(skz_point_t center, float radius, const skz_color4f_t* colors, const float* pos, size_t count, int mode, const skz_matrix_t* local_matrix) {
    return skz_shader_make_radial_gradient_ex(center, radius, colors, pos, count, mode, nullptr, nullptr, local_matrix);
}

skz_shader_t* skz_shader_make_radial_gradient_ex(skz_point_t center, float radius, const skz_color4f_t* colors, const float* pos, size_t count, int mode, skz_color_space_t* cs, const skz_gradient_interpolation_t* interp, const skz_matrix_t* local_matrix) {
    SkMatrix m;
    const SkMatrix* m_ptr = local_matrix ? (m = skz::toSk(*local_matrix), &m) : nullptr;
    return reinterpret_cast<skz_shader_t*>(
        SkShaders::RadialGradient(skz::toSk(center), radius, make_gradient(colors, pos, count, mode, cs, interp), m_ptr).release());
}

skz_shader_t* skz_shader_make_two_point_conical_gradient(skz_point_t start, float start_r, skz_point_t end, float end_r, const skz_color4f_t* colors, const float* pos, size_t count, int mode, const skz_matrix_t* local_matrix) {
    return skz_shader_make_two_point_conical_gradient_ex(start, start_r, end, end_r, colors, pos, count, mode, nullptr, nullptr, local_matrix);
}

skz_shader_t* skz_shader_make_two_point_conical_gradient_ex(skz_point_t start, float start_r, skz_point_t end, float end_r, const skz_color4f_t* colors, const float* pos, size_t count, int mode, skz_color_space_t* cs, const skz_gradient_interpolation_t* interp, const skz_matrix_t* local_matrix) {
    SkMatrix m;
    const SkMatrix* m_ptr = local_matrix ? (m = skz::toSk(*local_matrix), &m) : nullptr;
    return reinterpret_cast<skz_shader_t*>(
        SkShaders::TwoPointConicalGradient(
            skz::toSk(start), start_r, skz::toSk(end), end_r,
            make_gradient(colors, pos, count, mode, cs, interp), m_ptr).release());
}

skz_shader_t* skz_shader_make_sweep_gradient(skz_point_t center, float start_angle, float end_angle, const skz_color4f_t* colors, const float* pos, size_t count, int mode, const skz_matrix_t* local_matrix) {
    return skz_shader_make_sweep_gradient_ex(center, start_angle, end_angle, colors, pos, count, mode, nullptr, nullptr, local_matrix);
}

skz_shader_t* skz_shader_make_sweep_gradient_ex(skz_point_t center, float start_angle, float end_angle, const skz_color4f_t* colors, const float* pos, size_t count, int mode, skz_color_space_t* cs, const skz_gradient_interpolation_t* interp, const skz_matrix_t* local_matrix) {
    SkMatrix m;
    const SkMatrix* m_ptr = local_matrix ? (m = skz::toSk(*local_matrix), &m) : nullptr;
    return reinterpret_cast<skz_shader_t*>(
        SkShaders::SweepGradient(
            skz::toSk(center), start_angle, end_angle,
            make_gradient(colors, pos, count, mode, cs, interp), m_ptr).release());
}

skz_shader_t* skz_shader_make_fractal_noise(float freq_x, float freq_y, int32_t octaves, float seed, const skz_isize_t* tile_size) {
    SkISize ts;
    const SkISize* ts_ptr = tile_size ? (ts = skz::toSk(*tile_size), &ts) : nullptr;
    return reinterpret_cast<skz_shader_t*>(
        SkShaders::MakeFractalNoise(freq_x, freq_y, octaves, seed, ts_ptr).release());
}

skz_shader_t* skz_shader_make_turbulence(float freq_x, float freq_y, int32_t octaves, float seed, const skz_isize_t* tile_size) {
    SkISize ts;
    const SkISize* ts_ptr = tile_size ? (ts = skz::toSk(*tile_size), &ts) : nullptr;
    return reinterpret_cast<skz_shader_t*>(
        SkShaders::MakeTurbulence(freq_x, freq_y, octaves, seed, ts_ptr).release());
}

skz_shader_t* skz_shader_with_local_matrix(const skz_shader_t* s, const skz_matrix_t* local_matrix) {
    return reinterpret_cast<skz_shader_t*>(
        reinterpret_cast<const SkShader*>(s)->makeWithLocalMatrix(skz::toSk(*local_matrix)).release());
}

// ============================================================================
// ColorFilter
// ============================================================================
void skz_color_filter_ref(skz_color_filter_t* cf) { reinterpret_cast<SkColorFilter*>(cf)->ref(); }
void skz_color_filter_unref(skz_color_filter_t* cf) { reinterpret_cast<SkColorFilter*>(cf)->unref(); }

skz_color_filter_t* skz_color_filter_make_blend(uint32_t color, int mode) {
    return reinterpret_cast<skz_color_filter_t*>(
        SkColorFilters::Blend(color, static_cast<SkBlendMode>(mode)).release());
}

skz_color_filter_t* skz_color_filter_make_blend4f(skz_color4f_t color, skz_color_space_t* cs, int mode) {
    return reinterpret_cast<skz_color_filter_t*>(
        SkColorFilters::Blend(
            skz::toSk(color),
            sk_ref_sp(reinterpret_cast<SkColorSpace*>(cs)),
            static_cast<SkBlendMode>(mode)).release());
}

skz_color_filter_t* skz_color_filter_make_matrix(const float row_major_20[20]) {
    return reinterpret_cast<skz_color_filter_t*>(SkColorFilters::Matrix(row_major_20).release());
}

skz_color_filter_t* skz_color_filter_make_hsla_matrix(const float row_major_20[20]) {
    return reinterpret_cast<skz_color_filter_t*>(SkColorFilters::HSLAMatrix(row_major_20).release());
}

skz_color_filter_t* skz_color_filter_make_compose(skz_color_filter_t* outer, skz_color_filter_t* inner) {
    return reinterpret_cast<skz_color_filter_t*>(
        SkColorFilters::Compose(
            sk_ref_sp(reinterpret_cast<SkColorFilter*>(outer)),
            sk_ref_sp(reinterpret_cast<SkColorFilter*>(inner))).release());
}

skz_color_filter_t* skz_color_filter_make_lerp(float t, skz_color_filter_t* dst, skz_color_filter_t* src) {
    return reinterpret_cast<skz_color_filter_t*>(
        SkColorFilters::Lerp(
            t,
            sk_ref_sp(reinterpret_cast<SkColorFilter*>(dst)),
            sk_ref_sp(reinterpret_cast<SkColorFilter*>(src))).release());
}

skz_color_filter_t* skz_color_filter_make_table(const uint8_t table[256]) {
    return reinterpret_cast<skz_color_filter_t*>(SkColorFilters::Table(table).release());
}

skz_color_filter_t* skz_color_filter_make_table_argb(const uint8_t* table_a, const uint8_t* table_r, const uint8_t* table_g, const uint8_t* table_b) {
    return reinterpret_cast<skz_color_filter_t*>(
        SkColorFilters::TableARGB(table_a, table_r, table_g, table_b).release());
}

skz_color_filter_t* skz_color_filter_make_lighting(uint32_t mul, uint32_t add) {
    return reinterpret_cast<skz_color_filter_t*>(SkColorFilters::Lighting(mul, add).release());
}

skz_color_filter_t* skz_color_filter_make_luma(void) {
    return reinterpret_cast<skz_color_filter_t*>(SkLumaColorFilter::Make().release());
}

skz_color_filter_t* skz_color_filter_make_srgb_to_linear(void) {
    return reinterpret_cast<skz_color_filter_t*>(SkColorFilters::SRGBToLinearGamma().release());
}

skz_color_filter_t* skz_color_filter_make_linear_to_srgb(void) {
    return reinterpret_cast<skz_color_filter_t*>(SkColorFilters::LinearToSRGBGamma().release());
}

skz_color_filter_t* skz_color_filter_make_high_contrast(const skz_high_contrast_config_t* cfg) {
    SkHighContrastConfig hc(
        cfg->grayscale,
        static_cast<SkHighContrastConfig::InvertStyle>(cfg->invert_style),
        cfg->contrast);
    return reinterpret_cast<skz_color_filter_t*>(SkHighContrastFilter::Make(hc).release());
}

// ============================================================================
// MaskFilter
// ============================================================================
void skz_mask_filter_ref(skz_mask_filter_t* mf) { reinterpret_cast<SkMaskFilter*>(mf)->ref(); }
void skz_mask_filter_unref(skz_mask_filter_t* mf) { reinterpret_cast<SkMaskFilter*>(mf)->unref(); }

skz_mask_filter_t* skz_mask_filter_make_blur(int style, float sigma, bool respect_ctm) {
    return reinterpret_cast<skz_mask_filter_t*>(
        SkMaskFilter::MakeBlur(static_cast<SkBlurStyle>(style), sigma, respect_ctm).release());
}

skz_mask_filter_t* skz_mask_filter_make_shader(skz_shader_t* shader) {
    return reinterpret_cast<skz_mask_filter_t*>(
        SkShaderMaskFilter::Make(sk_ref_sp(reinterpret_cast<SkShader*>(shader))).release());
}

// ============================================================================
// ImageFilter
// ============================================================================
void skz_image_filter_ref(skz_image_filter_t* f) { reinterpret_cast<SkImageFilter*>(f)->ref(); }
void skz_image_filter_unref(skz_image_filter_t* f) { reinterpret_cast<SkImageFilter*>(f)->unref(); }

skz_image_filter_t* skz_image_filter_make_blur(float sigma_x, float sigma_y, int tile_mode, skz_image_filter_t* input, const skz_rect_t* crop) {
    return reinterpret_cast<skz_image_filter_t*>(
        SkImageFilters::Blur(
            sigma_x, sigma_y, static_cast<SkTileMode>(tile_mode),
            sk_ref_sp(reinterpret_cast<SkImageFilter*>(input)),
            make_crop(crop)).release());
}

skz_image_filter_t* skz_image_filter_make_drop_shadow(float dx, float dy, float sigma_x, float sigma_y, uint32_t color, skz_image_filter_t* input, const skz_rect_t* crop) {
    return reinterpret_cast<skz_image_filter_t*>(
        SkImageFilters::DropShadow(
            dx, dy, sigma_x, sigma_y, color,
            sk_ref_sp(reinterpret_cast<SkImageFilter*>(input)),
            make_crop(crop)).release());
}

skz_image_filter_t* skz_image_filter_make_drop_shadow_only(float dx, float dy, float sigma_x, float sigma_y, uint32_t color, skz_image_filter_t* input, const skz_rect_t* crop) {
    return reinterpret_cast<skz_image_filter_t*>(
        SkImageFilters::DropShadowOnly(
            dx, dy, sigma_x, sigma_y, color,
            sk_ref_sp(reinterpret_cast<SkImageFilter*>(input)),
            make_crop(crop)).release());
}

skz_image_filter_t* skz_image_filter_make_offset(float dx, float dy, skz_image_filter_t* input, const skz_rect_t* crop) {
    return reinterpret_cast<skz_image_filter_t*>(
        SkImageFilters::Offset(
            dx, dy,
            sk_ref_sp(reinterpret_cast<SkImageFilter*>(input)),
            make_crop(crop)).release());
}

skz_image_filter_t* skz_image_filter_make_color_filter(skz_color_filter_t* cf, skz_image_filter_t* input, const skz_rect_t* crop) {
    return reinterpret_cast<skz_image_filter_t*>(
        SkImageFilters::ColorFilter(
            sk_ref_sp(reinterpret_cast<SkColorFilter*>(cf)),
            sk_ref_sp(reinterpret_cast<SkImageFilter*>(input)),
            make_crop(crop)).release());
}

skz_image_filter_t* skz_image_filter_make_compose(skz_image_filter_t* outer, skz_image_filter_t* inner) {
    return reinterpret_cast<skz_image_filter_t*>(
        SkImageFilters::Compose(
            sk_ref_sp(reinterpret_cast<SkImageFilter*>(outer)),
            sk_ref_sp(reinterpret_cast<SkImageFilter*>(inner))).release());
}

skz_image_filter_t* skz_image_filter_make_blend(int mode, skz_image_filter_t* bg, skz_image_filter_t* fg, const skz_rect_t* crop) {
    return reinterpret_cast<skz_image_filter_t*>(
        SkImageFilters::Blend(
            static_cast<SkBlendMode>(mode),
            sk_ref_sp(reinterpret_cast<SkImageFilter*>(bg)),
            sk_ref_sp(reinterpret_cast<SkImageFilter*>(fg)),
            make_crop(crop)).release());
}

skz_image_filter_t* skz_image_filter_make_blend_with_blender(skz_blender_t* blender, skz_image_filter_t* bg, skz_image_filter_t* fg, const skz_rect_t* crop) {
    return reinterpret_cast<skz_image_filter_t*>(
        SkImageFilters::Blend(
            sk_ref_sp(reinterpret_cast<SkBlender*>(blender)),
            sk_ref_sp(reinterpret_cast<SkImageFilter*>(bg)),
            sk_ref_sp(reinterpret_cast<SkImageFilter*>(fg)),
            make_crop(crop)).release());
}

skz_image_filter_t* skz_image_filter_make_arithmetic(float k1, float k2, float k3, float k4, bool enforce_pm, skz_image_filter_t* bg, skz_image_filter_t* fg, const skz_rect_t* crop) {
    return reinterpret_cast<skz_image_filter_t*>(
        SkImageFilters::Arithmetic(
            k1, k2, k3, k4, enforce_pm,
            sk_ref_sp(reinterpret_cast<SkImageFilter*>(bg)),
            sk_ref_sp(reinterpret_cast<SkImageFilter*>(fg)),
            make_crop(crop)).release());
}

skz_image_filter_t* skz_image_filter_make_crop(skz_rect_t rect, int tile_mode, skz_image_filter_t* input) {
    return reinterpret_cast<skz_image_filter_t*>(
        SkImageFilters::Crop(
            skz::toSk(rect),
            static_cast<SkTileMode>(tile_mode),
            sk_ref_sp(reinterpret_cast<SkImageFilter*>(input))).release());
}

skz_image_filter_t* skz_image_filter_make_displacement_map(int x_channel, int y_channel, float scale, skz_image_filter_t* displacement, skz_image_filter_t* color, const skz_rect_t* crop) {
    return reinterpret_cast<skz_image_filter_t*>(
        SkImageFilters::DisplacementMap(
            static_cast<SkColorChannel>(x_channel),
            static_cast<SkColorChannel>(y_channel),
            scale,
            sk_ref_sp(reinterpret_cast<SkImageFilter*>(displacement)),
            sk_ref_sp(reinterpret_cast<SkImageFilter*>(color)),
            make_crop(crop)).release());
}

skz_image_filter_t* skz_image_filter_make_image(skz_image_t* img, skz_rect_t src_rect, skz_rect_t dst_rect, const skz_sampling_options_t* sampling) {
    return reinterpret_cast<skz_image_filter_t*>(
        SkImageFilters::Image(
            sk_ref_sp(reinterpret_cast<SkImage*>(img)),
            skz::toSk(src_rect),
            skz::toSk(dst_rect),
            skz::toSk(*sampling)).release());
}

skz_image_filter_t* skz_image_filter_make_magnifier(skz_rect_t lens_bounds, float zoom_amount, float inset, const skz_sampling_options_t* sampling, skz_image_filter_t* input, const skz_rect_t* crop) {
    return reinterpret_cast<skz_image_filter_t*>(
        SkImageFilters::Magnifier(
            skz::toSk(lens_bounds), zoom_amount, inset,
            skz::toSk(*sampling),
            sk_ref_sp(reinterpret_cast<SkImageFilter*>(input)),
            make_crop(crop)).release());
}

skz_image_filter_t* skz_image_filter_make_matrix_convolution(skz_isize_t kernel_size, const float* kernel, float gain, float bias, skz_ipoint_t kernel_offset, int tile_mode, bool convolve_alpha, skz_image_filter_t* input, const skz_rect_t* crop) {
    return reinterpret_cast<skz_image_filter_t*>(
        SkImageFilters::MatrixConvolution(
            skz::toSk(kernel_size), kernel, gain, bias, skz::toSk(kernel_offset),
            static_cast<SkTileMode>(tile_mode), convolve_alpha,
            sk_ref_sp(reinterpret_cast<SkImageFilter*>(input)),
            make_crop(crop)).release());
}

skz_image_filter_t* skz_image_filter_make_matrix_transform(const skz_matrix_t* matrix, const skz_sampling_options_t* sampling, skz_image_filter_t* input) {
    return reinterpret_cast<skz_image_filter_t*>(
        SkImageFilters::MatrixTransform(
            skz::toSk(*matrix),
            skz::toSk(*sampling),
            sk_ref_sp(reinterpret_cast<SkImageFilter*>(input))).release());
}

skz_image_filter_t* skz_image_filter_make_merge(skz_image_filter_t* const* filters, size_t count, const skz_rect_t* crop) {
    std::vector<sk_sp<SkImageFilter>> vec;
    vec.reserve(count);
    for (size_t i = 0; i < count; ++i) {
        vec.push_back(sk_ref_sp(reinterpret_cast<SkImageFilter*>(filters[i])));
    }
    return reinterpret_cast<skz_image_filter_t*>(
        SkImageFilters::Merge(vec.data(), static_cast<int>(vec.size()), make_crop(crop)).release());
}

skz_image_filter_t* skz_image_filter_make_picture(skz_picture_t* pic, const skz_rect_t* target_rect) {
    auto sp = sk_ref_sp(reinterpret_cast<SkPicture*>(pic));
    if (target_rect) {
        return reinterpret_cast<skz_image_filter_t*>(
            SkImageFilters::Picture(std::move(sp), skz::toSk(*target_rect)).release());
    }
    return reinterpret_cast<skz_image_filter_t*>(
        SkImageFilters::Picture(std::move(sp)).release());
}

skz_image_filter_t* skz_image_filter_make_shader(skz_shader_t* shader, bool dither, const skz_rect_t* crop) {
    return reinterpret_cast<skz_image_filter_t*>(
        SkImageFilters::Shader(
            sk_ref_sp(reinterpret_cast<SkShader*>(shader)),
            dither ? SkImageFilters::Dither::kYes : SkImageFilters::Dither::kNo,
            make_crop(crop)).release());
}

skz_image_filter_t* skz_image_filter_make_tile(skz_rect_t src, skz_rect_t dst, skz_image_filter_t* input) {
    return reinterpret_cast<skz_image_filter_t*>(
        SkImageFilters::Tile(
            skz::toSk(src), skz::toSk(dst),
            sk_ref_sp(reinterpret_cast<SkImageFilter*>(input))).release());
}

skz_image_filter_t* skz_image_filter_make_dilate(float rx, float ry, skz_image_filter_t* input, const skz_rect_t* crop) {
    return reinterpret_cast<skz_image_filter_t*>(
        SkImageFilters::Dilate(
            rx, ry,
            sk_ref_sp(reinterpret_cast<SkImageFilter*>(input)),
            make_crop(crop)).release());
}

skz_image_filter_t* skz_image_filter_make_erode(float rx, float ry, skz_image_filter_t* input, const skz_rect_t* crop) {
    return reinterpret_cast<skz_image_filter_t*>(
        SkImageFilters::Erode(
            rx, ry,
            sk_ref_sp(reinterpret_cast<SkImageFilter*>(input)),
            make_crop(crop)).release());
}

skz_image_filter_t* skz_image_filter_make_distant_lit_diffuse(skz_point3_t dir, uint32_t light_color, float surface_scale, float kd, skz_image_filter_t* input, const skz_rect_t* crop) {
    return reinterpret_cast<skz_image_filter_t*>(
        SkImageFilters::DistantLitDiffuse(
            skz::toSk(dir), light_color, surface_scale, kd,
            sk_ref_sp(reinterpret_cast<SkImageFilter*>(input)), make_crop(crop)).release());
}

skz_image_filter_t* skz_image_filter_make_point_lit_diffuse(skz_point3_t loc, uint32_t light_color, float surface_scale, float kd, skz_image_filter_t* input, const skz_rect_t* crop) {
    return reinterpret_cast<skz_image_filter_t*>(
        SkImageFilters::PointLitDiffuse(
            skz::toSk(loc), light_color, surface_scale, kd,
            sk_ref_sp(reinterpret_cast<SkImageFilter*>(input)), make_crop(crop)).release());
}

skz_image_filter_t* skz_image_filter_make_spot_lit_diffuse(skz_point3_t loc, skz_point3_t target, float falloff_exp, float cutoff_angle, uint32_t light_color, float surface_scale, float kd, skz_image_filter_t* input, const skz_rect_t* crop) {
    return reinterpret_cast<skz_image_filter_t*>(
        SkImageFilters::SpotLitDiffuse(
            skz::toSk(loc), skz::toSk(target), falloff_exp, cutoff_angle, light_color, surface_scale, kd,
            sk_ref_sp(reinterpret_cast<SkImageFilter*>(input)), make_crop(crop)).release());
}

skz_image_filter_t* skz_image_filter_make_distant_lit_specular(skz_point3_t dir, uint32_t light_color, float surface_scale, float ks, float shininess, skz_image_filter_t* input, const skz_rect_t* crop) {
    return reinterpret_cast<skz_image_filter_t*>(
        SkImageFilters::DistantLitSpecular(
            skz::toSk(dir), light_color, surface_scale, ks, shininess,
            sk_ref_sp(reinterpret_cast<SkImageFilter*>(input)), make_crop(crop)).release());
}

skz_image_filter_t* skz_image_filter_make_point_lit_specular(skz_point3_t loc, uint32_t light_color, float surface_scale, float ks, float shininess, skz_image_filter_t* input, const skz_rect_t* crop) {
    return reinterpret_cast<skz_image_filter_t*>(
        SkImageFilters::PointLitSpecular(
            skz::toSk(loc), light_color, surface_scale, ks, shininess,
            sk_ref_sp(reinterpret_cast<SkImageFilter*>(input)), make_crop(crop)).release());
}

skz_image_filter_t* skz_image_filter_make_spot_lit_specular(skz_point3_t loc, skz_point3_t target, float falloff_exp, float cutoff_angle, uint32_t light_color, float surface_scale, float ks, float shininess, skz_image_filter_t* input, const skz_rect_t* crop) {
    return reinterpret_cast<skz_image_filter_t*>(
        SkImageFilters::SpotLitSpecular(
            skz::toSk(loc), skz::toSk(target), falloff_exp, cutoff_angle, light_color, surface_scale, ks, shininess,
            sk_ref_sp(reinterpret_cast<SkImageFilter*>(input)), make_crop(crop)).release());
}

skz_image_filter_t* skz_image_filter_make_runtime_shader(const skz_runtime_effect_t* effect, const void* uniforms, size_t uniform_bytes, const char* child_shader_name, float sample_radius, skz_image_filter_t* input) {
    auto sp_eff = sk_ref_sp(const_cast<SkRuntimeEffect*>(reinterpret_cast<const SkRuntimeEffect*>(effect)));
    sk_sp<SkData> udata = (uniforms && uniform_bytes > 0)
        ? SkData::MakeWithCopy(uniforms, uniform_bytes)
        : SkData::MakeZeroInitialized(sp_eff->uniformSize());
    SkRuntimeShaderBuilder builder(std::move(sp_eff), std::move(udata));
    return reinterpret_cast<skz_image_filter_t*>(
        SkImageFilters::RuntimeShader(
            builder,
            sample_radius,
            std::string_view(child_shader_name),
            sk_ref_sp(reinterpret_cast<SkImageFilter*>(input))).release());
}

// ============================================================================
// PathEffect
// ============================================================================
void skz_path_effect_ref(skz_path_effect_t* pe) { reinterpret_cast<SkPathEffect*>(pe)->ref(); }
void skz_path_effect_unref(skz_path_effect_t* pe) { reinterpret_cast<SkPathEffect*>(pe)->unref(); }

skz_path_effect_t* skz_path_effect_make_dash(const float* intervals, size_t count, float phase) {
    return reinterpret_cast<skz_path_effect_t*>(
        SkDashPathEffect::Make({intervals, count}, phase).release());
}

skz_path_effect_t* skz_path_effect_make_corner(float radius) {
    return reinterpret_cast<skz_path_effect_t*>(SkCornerPathEffect::Make(radius).release());
}

skz_path_effect_t* skz_path_effect_make_discrete(float seg_length, float dev, uint32_t seed) {
    return reinterpret_cast<skz_path_effect_t*>(
        SkDiscretePathEffect::Make(seg_length, dev, seed).release());
}

skz_path_effect_t* skz_path_effect_make_trim(float start_t, float stop_t, int mode) {
    return reinterpret_cast<skz_path_effect_t*>(
        SkTrimPathEffect::Make(start_t, stop_t, static_cast<SkTrimPathEffect::Mode>(mode)).release());
}

skz_path_effect_t* skz_path_effect_make_path_1d(const skz_path_t* path, float advance, float phase, int style) {
    return reinterpret_cast<skz_path_effect_t*>(
        SkPath1DPathEffect::Make(
            *reinterpret_cast<const SkPath*>(path), advance, phase,
            static_cast<SkPath1DPathEffect::Style>(style)).release());
}

skz_path_effect_t* skz_path_effect_make_line_2d(float width, const skz_matrix_t* matrix) {
    return reinterpret_cast<skz_path_effect_t*>(
        SkLine2DPathEffect::Make(width, skz::toSk(*matrix)).release());
}

skz_path_effect_t* skz_path_effect_make_path_2d(const skz_matrix_t* matrix, const skz_path_t* path) {
    return reinterpret_cast<skz_path_effect_t*>(
        SkPath2DPathEffect::Make(skz::toSk(*matrix), *reinterpret_cast<const SkPath*>(path)).release());
}

skz_path_effect_t* skz_path_effect_make_compose(skz_path_effect_t* outer, skz_path_effect_t* inner) {
    return reinterpret_cast<skz_path_effect_t*>(
        SkPathEffect::MakeCompose(
            sk_ref_sp(reinterpret_cast<SkPathEffect*>(outer)),
            sk_ref_sp(reinterpret_cast<SkPathEffect*>(inner))).release());
}

skz_path_effect_t* skz_path_effect_make_sum(skz_path_effect_t* first, skz_path_effect_t* second) {
    return reinterpret_cast<skz_path_effect_t*>(
        SkPathEffect::MakeSum(
            sk_ref_sp(reinterpret_cast<SkPathEffect*>(first)),
            sk_ref_sp(reinterpret_cast<SkPathEffect*>(second))).release());
}

skz_path_t* skz_path_effect_filter_path(const skz_path_effect_t* pe, const skz_path_t* src, const skz_paint_t* paint, const skz_rect_t* cull_rect, const skz_matrix_t* ctm) {
    SkPathBuilder dst;
    SkStrokeRec rec(*reinterpret_cast<const SkPaint*>(paint));
    SkRect cull{};
    const SkRect* cull_ptr = cull_rect ? (cull = skz::toSk(*cull_rect), &cull) : nullptr;
    SkMatrix m = ctm ? skz::toSk(*ctm) : SkMatrix::I();
    if (!reinterpret_cast<const SkPathEffect*>(pe)->filterPath(
            &dst, *reinterpret_cast<const SkPath*>(src), &rec, cull_ptr, m)) {
        return nullptr;
    }
    return reinterpret_cast<skz_path_t*>(new SkPath(dst.detach()));
}

// ============================================================================
// Blender
// ============================================================================
void skz_blender_ref(skz_blender_t* b) { reinterpret_cast<SkBlender*>(b)->ref(); }
void skz_blender_unref(skz_blender_t* b) { reinterpret_cast<SkBlender*>(b)->unref(); }

skz_blender_t* skz_blender_make_mode(int mode) {
    return reinterpret_cast<skz_blender_t*>(
        SkBlender::Mode(static_cast<SkBlendMode>(mode)).release());
}

skz_blender_t* skz_blender_make_arithmetic(float k1, float k2, float k3, float k4, bool enforce_pm) {
    return reinterpret_cast<skz_blender_t*>(
        SkBlenders::Arithmetic(k1, k2, k3, k4, enforce_pm).release());
}

// ============================================================================
// RuntimeEffect (SkSL)
// ============================================================================
static skz_runtime_effect_t* wrap_runtime_result(SkRuntimeEffect::Result res, skz_data_t** out_error) {
    if (res.effect) {
        if (out_error) *out_error = nullptr;
        return reinterpret_cast<skz_runtime_effect_t*>(res.effect.release());
    }
    if (out_error) {
        *out_error = reinterpret_cast<skz_data_t*>(
            SkData::MakeWithCopy(res.errorText.c_str(), res.errorText.size()).release());
    }
    return nullptr;
}

skz_runtime_effect_t* skz_runtime_effect_make_for_shader(const uint8_t* sksl, size_t len, skz_data_t** out_error) {
    SkString src(reinterpret_cast<const char*>(sksl), len);
    return wrap_runtime_result(SkRuntimeEffect::MakeForShader(src), out_error);
}

skz_runtime_effect_t* skz_runtime_effect_make_for_color_filter(const uint8_t* sksl, size_t len, skz_data_t** out_error) {
    SkString src(reinterpret_cast<const char*>(sksl), len);
    return wrap_runtime_result(SkRuntimeEffect::MakeForColorFilter(src), out_error);
}

skz_runtime_effect_t* skz_runtime_effect_make_for_blender(const uint8_t* sksl, size_t len, skz_data_t** out_error) {
    SkString src(reinterpret_cast<const char*>(sksl), len);
    return wrap_runtime_result(SkRuntimeEffect::MakeForBlender(src), out_error);
}

size_t skz_runtime_effect_uniform_size(const skz_runtime_effect_t* effect) {
    return reinterpret_cast<const SkRuntimeEffect*>(effect)->uniformSize();
}

size_t skz_runtime_effect_uniform_count(const skz_runtime_effect_t* effect) {
    return reinterpret_cast<const SkRuntimeEffect*>(effect)->uniforms().size();
}

bool skz_runtime_effect_get_uniform(const skz_runtime_effect_t* effect, size_t index, skz_runtime_uniform_info_t* out_info) {
    auto span = reinterpret_cast<const SkRuntimeEffect*>(effect)->uniforms();
    if (index >= span.size()) return false;
    const auto& u = span[index];
    out_info->name = u.name.data();
    out_info->name_len = u.name.size();
    out_info->offset = u.offset;
    out_info->type = static_cast<int>(u.type);
    out_info->count = u.count;
    out_info->flags = u.flags;
    return true;
}

size_t skz_runtime_effect_child_count(const skz_runtime_effect_t* effect) {
    return reinterpret_cast<const SkRuntimeEffect*>(effect)->children().size();
}

bool skz_runtime_effect_get_child(const skz_runtime_effect_t* effect, size_t index, skz_runtime_child_info_t* out_info) {
    auto span = reinterpret_cast<const SkRuntimeEffect*>(effect)->children();
    if (index >= span.size()) return false;
    const auto& ch = span[index];
    out_info->name = ch.name.data();
    out_info->name_len = ch.name.size();
    out_info->type = static_cast<int>(ch.type);
    out_info->index = ch.index;
    return true;
}

static std::vector<SkRuntimeEffect::ChildPtr> convert_runtime_children(const skz_runtime_child_t* children, size_t count) {
    std::vector<SkRuntimeEffect::ChildPtr> out;
    out.reserve(count);
    for (size_t i = 0; i < count; ++i) {
        switch (children[i].kind) {
            case 1:
                out.emplace_back(sk_ref_sp(reinterpret_cast<SkShader*>(children[i].ptr)));
                break;
            case 2:
                out.emplace_back(sk_ref_sp(reinterpret_cast<SkColorFilter*>(children[i].ptr)));
                break;
            case 3:
                out.emplace_back(sk_ref_sp(reinterpret_cast<SkBlender*>(children[i].ptr)));
                break;
            default:
                out.emplace_back();
                break;
        }
    }
    return out;
}

skz_shader_t* skz_runtime_effect_make_shader(const skz_runtime_effect_t* effect, const void* uniforms, size_t uniform_bytes, skz_shader_t* const* child_shaders, size_t child_count, const skz_matrix_t* local_matrix) {
    sk_sp<SkData> udata = (uniforms && uniform_bytes > 0)
        ? SkData::MakeWithCopy(uniforms, uniform_bytes)
        : SkData::MakeEmpty();
    std::vector<SkRuntimeEffect::ChildPtr> children;
    children.reserve(child_count);
    for (size_t i = 0; i < child_count; ++i) {
        children.emplace_back(sk_ref_sp(reinterpret_cast<SkShader*>(child_shaders[i])));
    }
    SkMatrix m;
    const SkMatrix* m_ptr = local_matrix ? (m = skz::toSk(*local_matrix), &m) : nullptr;
    return reinterpret_cast<skz_shader_t*>(
        reinterpret_cast<const SkRuntimeEffect*>(effect)->makeShader(
            std::move(udata),
            {children.data(), children.size()},
            m_ptr).release());
}

skz_shader_t* skz_runtime_effect_make_shader_ex(const skz_runtime_effect_t* effect, const void* uniforms, size_t uniform_bytes, const skz_runtime_child_t* children, size_t child_count, const skz_matrix_t* local_matrix) {
    sk_sp<SkData> udata = (uniforms && uniform_bytes > 0)
        ? SkData::MakeWithCopy(uniforms, uniform_bytes)
        : SkData::MakeEmpty();
    auto vec = convert_runtime_children(children, child_count);
    SkMatrix m;
    const SkMatrix* m_ptr = local_matrix ? (m = skz::toSk(*local_matrix), &m) : nullptr;
    return reinterpret_cast<skz_shader_t*>(
        reinterpret_cast<const SkRuntimeEffect*>(effect)->makeShader(
            std::move(udata),
            {vec.data(), vec.size()},
            m_ptr).release());
}

skz_color_filter_t* skz_runtime_effect_make_color_filter(const skz_runtime_effect_t* effect, const void* uniforms, size_t uniform_bytes) {
    return skz_runtime_effect_make_color_filter_ex(effect, uniforms, uniform_bytes, nullptr, 0);
}

skz_color_filter_t* skz_runtime_effect_make_color_filter_ex(const skz_runtime_effect_t* effect, const void* uniforms, size_t uniform_bytes, const skz_runtime_child_t* children, size_t child_count) {
    sk_sp<SkData> udata = (uniforms && uniform_bytes > 0)
        ? SkData::MakeWithCopy(uniforms, uniform_bytes)
        : SkData::MakeEmpty();
    auto vec = convert_runtime_children(children, child_count);
    return reinterpret_cast<skz_color_filter_t*>(
        reinterpret_cast<const SkRuntimeEffect*>(effect)->makeColorFilter(
            std::move(udata), {vec.data(), vec.size()}).release());
}

skz_blender_t* skz_runtime_effect_make_blender(const skz_runtime_effect_t* effect, const void* uniforms, size_t uniform_bytes) {
    return skz_runtime_effect_make_blender_ex(effect, uniforms, uniform_bytes, nullptr, 0);
}

skz_blender_t* skz_runtime_effect_make_blender_ex(const skz_runtime_effect_t* effect, const void* uniforms, size_t uniform_bytes, const skz_runtime_child_t* children, size_t child_count) {
    sk_sp<SkData> udata = (uniforms && uniform_bytes > 0)
        ? SkData::MakeWithCopy(uniforms, uniform_bytes)
        : SkData::MakeEmpty();
    auto vec = convert_runtime_children(children, child_count);
    return reinterpret_cast<skz_blender_t*>(
        reinterpret_cast<const SkRuntimeEffect*>(effect)->makeBlender(
            std::move(udata), {vec.data(), vec.size()}).release());
}

void skz_runtime_effect_ref(skz_runtime_effect_t* effect) {
    reinterpret_cast<SkRuntimeEffect*>(effect)->ref();
}

void skz_runtime_effect_unref(skz_runtime_effect_t* effect) {
    reinterpret_cast<SkRuntimeEffect*>(effect)->unref();
}

// ============================================================================
// HDR Gainmap (ISO 21496-1 / UltraHDR)
// ============================================================================
static SkGainmapInfo to_sk_gainmap(const skz_gainmap_info_t& g) {
    SkGainmapInfo out{};
    out.fGainmapRatioMin = skz::toSk(g.gainmap_ratio_min);
    out.fGainmapRatioMax = skz::toSk(g.gainmap_ratio_max);
    out.fGainmapGamma = skz::toSk(g.gainmap_gamma);
    out.fEpsilonSdr = skz::toSk(g.epsilon_sdr);
    out.fEpsilonHdr = skz::toSk(g.epsilon_hdr);
    out.fDisplayRatioSdr = g.display_ratio_sdr;
    out.fDisplayRatioHdr = g.display_ratio_hdr;
    out.fBaseImageType = g.base_image_type == 1 ? SkGainmapInfo::BaseImageType::kHDR : SkGainmapInfo::BaseImageType::kSDR;
    out.fType = g.type == 1 ? SkGainmapInfo::Type::kApple : SkGainmapInfo::Type::kDefault;
    out.fGainmapMathColorSpace = sk_ref_sp(reinterpret_cast<SkColorSpace*>(g.gainmap_math_color_space));
    return out;
}

skz_data_t* skz_gainmap_info_serialize(const skz_gainmap_info_t* info) {
    if (!info) return nullptr;
    SkGainmapInfo sk = to_sk_gainmap(*info);
    return reinterpret_cast<skz_data_t*>(sk.serialize().release());
}

bool skz_gainmap_info_parse(const void* data, size_t len, skz_gainmap_info_t* out_info) {
    if (!data || len == 0 || !out_info) return false;
    auto sk_data = SkData::MakeWithoutCopy(data, len);
    SkGainmapInfo parsed{};
    if (!SkGainmapInfo::Parse(sk_data.get(), parsed)) return false;
    out_info->gainmap_ratio_min = skz::fromSk(parsed.fGainmapRatioMin);
    out_info->gainmap_ratio_max = skz::fromSk(parsed.fGainmapRatioMax);
    out_info->gainmap_gamma = skz::fromSk(parsed.fGainmapGamma);
    out_info->epsilon_sdr = skz::fromSk(parsed.fEpsilonSdr);
    out_info->epsilon_hdr = skz::fromSk(parsed.fEpsilonHdr);
    out_info->display_ratio_sdr = parsed.fDisplayRatioSdr;
    out_info->display_ratio_hdr = parsed.fDisplayRatioHdr;
    out_info->base_image_type = parsed.fBaseImageType == SkGainmapInfo::BaseImageType::kHDR ? 1 : 0;
    out_info->type = parsed.fType == SkGainmapInfo::Type::kApple ? 1 : 0;
    out_info->gainmap_math_color_space = reinterpret_cast<skz_color_space_t*>(parsed.fGainmapMathColorSpace.release());
    return true;
}

bool skz_gainmap_info_is_ultrahdr_v1_compatible(const skz_gainmap_info_t* info) {
    if (!info) return false;
    return to_sk_gainmap(*info).isUltraHDRv1Compatible();
}

skz_shader_t* skz_shader_make_gainmap(
    const skz_image_t* base_img,
    skz_rect_t base_rect,
    const skz_sampling_options_t* base_sampling,
    const skz_image_t* gainmap_img,
    skz_rect_t gainmap_rect,
    const skz_sampling_options_t* gainmap_sampling,
    const skz_gainmap_info_t* info,
    skz_rect_t dst_rect,
    float dst_hdr_ratio,
    skz_color_space_t* dst_cs)
{
    if (!base_img || !gainmap_img || !info) return nullptr;
    SkSamplingOptions bs = base_sampling ? skz::toSk(*base_sampling) : SkSamplingOptions(SkFilterMode::kLinear);
    SkSamplingOptions gs = gainmap_sampling ? skz::toSk(*gainmap_sampling) : SkSamplingOptions(SkFilterMode::kLinear);
    SkGainmapInfo sk_info = to_sk_gainmap(*info);
    auto sh = dst_cs
        ? SkGainmapShader::Make(
              sk_ref_sp(reinterpret_cast<const SkImage*>(base_img)),
              skz::toSk(base_rect),
              bs,
              sk_ref_sp(reinterpret_cast<const SkImage*>(gainmap_img)),
              skz::toSk(gainmap_rect),
              gs,
              sk_info,
              skz::toSk(dst_rect),
              dst_hdr_ratio,
              sk_ref_sp(reinterpret_cast<SkColorSpace*>(dst_cs)))
        : SkGainmapShader::Make(
              sk_ref_sp(reinterpret_cast<const SkImage*>(base_img)),
              skz::toSk(base_rect),
              bs,
              sk_ref_sp(reinterpret_cast<const SkImage*>(gainmap_img)),
              skz::toSk(gainmap_rect),
              gs,
              sk_info,
              skz::toSk(dst_rect),
              dst_hdr_ratio);
    return reinterpret_cast<skz_shader_t*>(sh.release());
}

}  // extern "C"
