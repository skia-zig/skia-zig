#ifndef SKIA_ZIG_INTERNAL_H
#define SKIA_ZIG_INTERNAL_H

#include "include/skia_c.h"

#include "include/core/SkColor.h"
#include "include/core/SkColorSpace.h"
#include "include/core/SkImageInfo.h"
#include "include/core/SkM44.h"
#include "include/core/SkMatrix.h"
#include "include/core/SkPoint.h"
#include "include/core/SkPoint3.h"
#include "include/core/SkRRect.h"
#include "include/core/SkRSXform.h"
#include "include/core/SkRect.h"
#include "include/core/SkSamplingOptions.h"
#include "include/core/SkSize.h"
#include "include/core/SkSurfaceProps.h"

#include <cstddef>
#include <type_traits>

// Compile-time ABI layout verification against upstream Skia types.
static_assert(kGray_8_SkColorType == 14);
static_assert(kRGBA_F16_SkColorType == 16);
static_assert(kRGBA_F32_SkColorType == 18);
static_assert(kR8_unorm_SkColorType == 28);
static_assert(sizeof(skz_ipoint_t) == sizeof(SkIPoint));
static_assert(offsetof(skz_ipoint_t, x) == offsetof(SkIPoint, fX));
static_assert(offsetof(skz_ipoint_t, y) == offsetof(SkIPoint, fY));

static_assert(sizeof(skz_point_t) == sizeof(SkPoint));
static_assert(offsetof(skz_point_t, x) == offsetof(SkPoint, fX));
static_assert(offsetof(skz_point_t, y) == offsetof(SkPoint, fY));

static_assert(sizeof(skz_point3_t) == sizeof(SkPoint3));
static_assert(offsetof(skz_point3_t, x) == offsetof(SkPoint3, fX));
static_assert(offsetof(skz_point3_t, y) == offsetof(SkPoint3, fY));
static_assert(offsetof(skz_point3_t, z) == offsetof(SkPoint3, fZ));

static_assert(sizeof(skz_isize_t) == sizeof(SkISize));
static_assert(offsetof(skz_isize_t, width) == offsetof(SkISize, fWidth));
static_assert(offsetof(skz_isize_t, height) == offsetof(SkISize, fHeight));

static_assert(sizeof(skz_size_t) == sizeof(SkSize));
static_assert(offsetof(skz_size_t, width) == offsetof(SkSize, fWidth));
static_assert(offsetof(skz_size_t, height) == offsetof(SkSize, fHeight));

static_assert(sizeof(skz_irect_t) == sizeof(SkIRect));
static_assert(offsetof(skz_irect_t, left) == offsetof(SkIRect, fLeft));
static_assert(offsetof(skz_irect_t, top) == offsetof(SkIRect, fTop));
static_assert(offsetof(skz_irect_t, right) == offsetof(SkIRect, fRight));
static_assert(offsetof(skz_irect_t, bottom) == offsetof(SkIRect, fBottom));

static_assert(sizeof(skz_rect_t) == sizeof(SkRect));
static_assert(offsetof(skz_rect_t, left) == offsetof(SkRect, fLeft));
static_assert(offsetof(skz_rect_t, top) == offsetof(SkRect, fTop));
static_assert(offsetof(skz_rect_t, right) == offsetof(SkRect, fRight));
static_assert(offsetof(skz_rect_t, bottom) == offsetof(SkRect, fBottom));

static_assert(sizeof(skz_rsxform_t) == sizeof(SkRSXform));
static_assert(sizeof(skz_color4f_t) == sizeof(SkColor4f));
static_assert(offsetof(skz_color4f_t, r) == offsetof(SkColor4f, fR));
static_assert(offsetof(skz_color4f_t, g) == offsetof(SkColor4f, fG));
static_assert(offsetof(skz_color4f_t, b) == offsetof(SkColor4f, fB));
static_assert(offsetof(skz_color4f_t, a) == offsetof(SkColor4f, fA));

namespace skz {

inline SkPoint toSk(skz_point_t p) { return {p.x, p.y}; }
inline skz_point_t fromSk(SkPoint p) { return {p.fX, p.fY}; }

inline SkIPoint toSk(skz_ipoint_t p) { return {p.x, p.y}; }
inline skz_ipoint_t fromSk(SkIPoint p) { return {p.fX, p.fY}; }

inline SkPoint3 toSk(skz_point3_t p) { return {p.x, p.y, p.z}; }
inline skz_point3_t fromSk(SkPoint3 p) { return {p.fX, p.fY, p.fZ}; }

inline SkISize toSk(skz_isize_t s) { return {s.width, s.height}; }
inline skz_isize_t fromSk(SkISize s) { return {s.fWidth, s.fHeight}; }

inline SkSize toSk(skz_size_t s) { return {s.width, s.height}; }
inline skz_size_t fromSk(SkSize s) { return {s.fWidth, s.fHeight}; }

inline SkIRect toSk(skz_irect_t r) { return SkIRect::MakeLTRB(r.left, r.top, r.right, r.bottom); }
inline skz_irect_t fromSk(SkIRect r) { return {r.fLeft, r.fTop, r.fRight, r.fBottom}; }

inline SkRect toSk(skz_rect_t r) { return SkRect::MakeLTRB(r.left, r.top, r.right, r.bottom); }
inline skz_rect_t fromSk(SkRect r) { return {r.fLeft, r.fTop, r.fRight, r.fBottom}; }

inline SkRRect toSk(const skz_rrect_t& r) {
    SkVector radii[4] = {
        {r.radii[0].x, r.radii[0].y},
        {r.radii[1].x, r.radii[1].y},
        {r.radii[2].x, r.radii[2].y},
        {r.radii[3].x, r.radii[3].y},
    };
    SkRRect out;
    out.setRectRadii(toSk(r.rect), radii);
    return out;
}

inline skz_rrect_t fromSk(const SkRRect& r) {
    skz_rrect_t out{};
    out.rect = fromSk(r.rect());
    out.radii[0] = fromSk(r.radii(SkRRect::kUpperLeft_Corner));
    out.radii[1] = fromSk(r.radii(SkRRect::kUpperRight_Corner));
    out.radii[2] = fromSk(r.radii(SkRRect::kLowerRight_Corner));
    out.radii[3] = fromSk(r.radii(SkRRect::kLowerLeft_Corner));
    return out;
}

inline SkMatrix toSk(const skz_matrix_t& m) {
    SkMatrix out;
    out.set9(m.mat);
    return out;
}

inline skz_matrix_t fromSk(const SkMatrix& m) {
    skz_matrix_t out{};
    m.get9(out.mat);
    return out;
}

inline SkM44 toSk(const skz_m44_t& m) {
    return SkM44::ColMajor(m.col);
}

inline skz_m44_t fromSk(const SkM44& m) {
    skz_m44_t out{};
    m.getColMajor(out.col);
    return out;
}

inline SkColor4f toSk(skz_color4f_t c) { return {c.r, c.g, c.b, c.a}; }
inline skz_color4f_t fromSk(SkColor4f c) { return {c.fR, c.fG, c.fB, c.fA}; }

inline SkImageInfo toSk(const skz_image_info_t& info) {
    return SkImageInfo::Make(
        info.width,
        info.height,
        static_cast<SkColorType>(info.color_type),
        static_cast<SkAlphaType>(info.alpha_type),
        sk_ref_sp(reinterpret_cast<SkColorSpace*>(info.color_space)));
}

inline SkSamplingOptions toSk(const skz_sampling_options_t& s) {
    if (s.max_aniso > 0) {
        return SkSamplingOptions::Aniso(s.max_aniso);
    }
    if (s.use_cubic) {
        return SkSamplingOptions(SkCubicResampler{s.cubic_b, s.cubic_c});
    }
    return SkSamplingOptions(
        static_cast<SkFilterMode>(s.filter),
        static_cast<SkMipmapMode>(s.mipmap));
}

inline SkSurfaceProps toSk(const skz_surface_props_t& p) {
    return SkSurfaceProps(p.flags, static_cast<SkPixelGeometry>(p.pixel_geometry));
}

}  // namespace skz

#endif // SKIA_ZIG_INTERNAL_H
