#include "sk_internal.h"
#include "include/core/SkBlender.h"
#include "include/core/SkMesh.h"

#include "include/core/SkAnnotation.h"
#include "include/core/SkBitmap.h"
#include "include/core/SkCanvas.h"
#include "include/core/SkData.h"
#include "include/core/SkFont.h"
#include "include/core/SkImage.h"
#include "include/core/SkImageFilter.h"
#include "include/core/SkPaint.h"
#include "include/core/SkPath.h"
#include "include/core/SkPicture.h"
#include "include/core/SkRegion.h"
#include "include/core/SkShader.h"
#include "include/core/SkSurface.h"
#include "include/core/SkSurfaceProps.h"
#include "include/core/SkTextBlob.h"
#include "include/core/SkVertices.h"
#include "include/utils/SkShadowUtils.h"

extern "C" {

// ============================================================================
// Surface
// ============================================================================
skz_surface_t* skz_surface_make_raster(const skz_image_info_t* info, size_t row_bytes, const skz_surface_props_t* props) {
    SkSurfaceProps sp;
    const SkSurfaceProps* sp_ptr = nullptr;
    if (props) {
        sp = SkSurfaceProps(props->flags, static_cast<SkPixelGeometry>(props->pixel_geometry));
        sp_ptr = &sp;
    }
    return reinterpret_cast<skz_surface_t*>(
        SkSurfaces::Raster(skz::toSk(*info), row_bytes, sp_ptr).release());
}

skz_surface_t* skz_surface_make_raster_direct(const skz_image_info_t* info, void* pixels, size_t row_bytes, const skz_surface_props_t* props) {
    SkSurfaceProps sp;
    const SkSurfaceProps* sp_ptr = nullptr;
    if (props) {
        sp = SkSurfaceProps(props->flags, static_cast<SkPixelGeometry>(props->pixel_geometry));
        sp_ptr = &sp;
    }
    return reinterpret_cast<skz_surface_t*>(
        SkSurfaces::WrapPixels(skz::toSk(*info), pixels, row_bytes, sp_ptr).release());
}

skz_surface_t* skz_surface_make_raster_n32_premul(int32_t width, int32_t height) {
    return reinterpret_cast<skz_surface_t*>(
        SkSurfaces::Raster(SkImageInfo::MakeN32Premul(width, height)).release());
}

void skz_surface_ref(skz_surface_t* surface) {
    reinterpret_cast<SkSurface*>(surface)->ref();
}

void skz_surface_unref(skz_surface_t* surface) {
    reinterpret_cast<SkSurface*>(surface)->unref();
}

int32_t skz_surface_width(const skz_surface_t* surface) {
    return reinterpret_cast<const SkSurface*>(surface)->width();
}

int32_t skz_surface_height(const skz_surface_t* surface) {
    return reinterpret_cast<const SkSurface*>(surface)->height();
}

skz_canvas_t* skz_surface_get_canvas(skz_surface_t* surface) {
    return reinterpret_cast<skz_canvas_t*>(reinterpret_cast<SkSurface*>(surface)->getCanvas());
}

skz_image_t* skz_surface_make_image_snapshot(skz_surface_t* surface) {
    return reinterpret_cast<skz_image_t*>(
        reinterpret_cast<SkSurface*>(surface)->makeImageSnapshot().release());
}

skz_image_t* skz_surface_make_image_snapshot_bounds(skz_surface_t* surface, skz_irect_t bounds) {
    return reinterpret_cast<skz_image_t*>(
        reinterpret_cast<SkSurface*>(surface)->makeImageSnapshot(skz::toSk(bounds)).release());
}

bool skz_surface_read_pixels(skz_surface_t* surface, const skz_image_info_t* dst_info, void* dst_pixels, size_t dst_row_bytes, int32_t src_x, int32_t src_y) {
    return reinterpret_cast<SkSurface*>(surface)->readPixels(
        skz::toSk(*dst_info), dst_pixels, dst_row_bytes, src_x, src_y);
}

void skz_surface_write_pixels(skz_surface_t* surface, const skz_image_info_t* src_info, const void* src_pixels, size_t src_row_bytes, int32_t dst_x, int32_t dst_y) {
    SkPixmap pm(skz::toSk(*src_info), src_pixels, src_row_bytes);
    reinterpret_cast<SkSurface*>(surface)->writePixels(pm, dst_x, dst_y);
}

namespace {
struct AsyncReadContext {
    void* user_ctx;
    skz_async_read_pixels_fn cb;
};

void async_read_trampoline(SkSurface::ReadPixelsContext raw_ctx, std::unique_ptr<const SkSurface::AsyncReadResult> result) {
    std::unique_ptr<AsyncReadContext> ctx(static_cast<AsyncReadContext*>(raw_ctx));
    if (!ctx->cb) return;
    if (!result) {
        ctx->cb(ctx->user_ctx, 0, nullptr, nullptr);
        return;
    }
    const int n = result->count();
    const void* ptrs[4] = {};
    size_t rows[4] = {};
    for (int i = 0; i < n && i < 4; ++i) {
        ptrs[i] = result->data(i);
        rows[i] = result->rowBytes(i);
    }
    ctx->cb(ctx->user_ctx, n, ptrs, rows);
}
}  // namespace

void skz_surface_async_rescale_and_read_pixels(skz_surface_t* surface, const skz_image_info_t* dst_info, skz_irect_t src_rect, int rescale_gamma, int rescale_mode, void* ctx, skz_async_read_pixels_fn cb) {
    auto* wrapper = new AsyncReadContext{ ctx, cb };
    reinterpret_cast<SkSurface*>(surface)->asyncRescaleAndReadPixels(
        skz::toSk(*dst_info),
        skz::toSk(src_rect),
        static_cast<SkSurface::RescaleGamma>(rescale_gamma != 0),
        static_cast<SkSurface::RescaleMode>(rescale_mode),
        async_read_trampoline,
        wrapper);
}

void skz_surface_async_rescale_and_read_pixels_yuv420(skz_surface_t* surface, int yuv_color_space, skz_color_space_t* dst_cs, skz_irect_t src_rect, skz_isize_t dst_size, int rescale_gamma, int rescale_mode, void* ctx, skz_async_read_pixels_fn cb) {
    auto* wrapper = new AsyncReadContext{ ctx, cb };
    reinterpret_cast<SkSurface*>(surface)->asyncRescaleAndReadPixelsYUV420(
        static_cast<SkYUVColorSpace>(yuv_color_space),
        sk_ref_sp(reinterpret_cast<SkColorSpace*>(dst_cs)),
        skz::toSk(src_rect),
        skz::toSk(dst_size),
        static_cast<SkSurface::RescaleGamma>(rescale_gamma != 0),
        static_cast<SkSurface::RescaleMode>(rescale_mode),
        async_read_trampoline,
        wrapper);
}

// ============================================================================
// Canvas
// ============================================================================
int32_t skz_canvas_save(skz_canvas_t* canvas) {
    return reinterpret_cast<SkCanvas*>(canvas)->save();
}

int32_t skz_canvas_save_layer(skz_canvas_t* canvas, const skz_rect_t* bounds, const skz_paint_t* paint) {
    SkRect r;
    const SkRect* r_ptr = nullptr;
    if (bounds) {
        r = skz::toSk(*bounds);
        r_ptr = &r;
    }
    return reinterpret_cast<SkCanvas*>(canvas)->saveLayer(
        r_ptr, reinterpret_cast<const SkPaint*>(paint));
}

int32_t skz_canvas_save_layer_alpha(skz_canvas_t* canvas, const skz_rect_t* bounds, uint8_t alpha) {
    SkRect r;
    const SkRect* r_ptr = nullptr;
    if (bounds) {
        r = skz::toSk(*bounds);
        r_ptr = &r;
    }
    return reinterpret_cast<SkCanvas*>(canvas)->saveLayerAlpha(r_ptr, alpha);
}

int32_t skz_canvas_save_layer_backdrop(skz_canvas_t* canvas, const skz_rect_t* bounds, const skz_paint_t* paint, const skz_image_filter_t* backdrop) {
    return skz_canvas_save_layer_rec(canvas, bounds, paint, backdrop, 0);
}

int32_t skz_canvas_save_layer_rec(skz_canvas_t* canvas, const skz_rect_t* bounds, const skz_paint_t* paint, const skz_image_filter_t* backdrop, uint32_t flags) {
    SkRect r;
    const SkRect* r_ptr = nullptr;
    if (bounds) {
        r = skz::toSk(*bounds);
        r_ptr = &r;
    }
    SkCanvas::SaveLayerRec rec(
        r_ptr,
        reinterpret_cast<const SkPaint*>(paint),
        reinterpret_cast<const SkImageFilter*>(backdrop),
        flags);
    return reinterpret_cast<SkCanvas*>(canvas)->saveLayer(rec);
}

void skz_canvas_restore(skz_canvas_t* canvas) {
    reinterpret_cast<SkCanvas*>(canvas)->restore();
}

void skz_canvas_restore_to_count(skz_canvas_t* canvas, int32_t count) {
    reinterpret_cast<SkCanvas*>(canvas)->restoreToCount(count);
}

int32_t skz_canvas_get_save_count(const skz_canvas_t* canvas) {
    return reinterpret_cast<const SkCanvas*>(canvas)->getSaveCount();
}

void skz_canvas_translate(skz_canvas_t* canvas, float dx, float dy) {
    reinterpret_cast<SkCanvas*>(canvas)->translate(dx, dy);
}

void skz_canvas_scale(skz_canvas_t* canvas, float sx, float sy) {
    reinterpret_cast<SkCanvas*>(canvas)->scale(sx, sy);
}

void skz_canvas_rotate(skz_canvas_t* canvas, float degrees) {
    reinterpret_cast<SkCanvas*>(canvas)->rotate(degrees);
}

void skz_canvas_rotate_at(skz_canvas_t* canvas, float degrees, float px, float py) {
    reinterpret_cast<SkCanvas*>(canvas)->rotate(degrees, px, py);
}

void skz_canvas_skew(skz_canvas_t* canvas, float sx, float sy) {
    reinterpret_cast<SkCanvas*>(canvas)->skew(sx, sy);
}

void skz_canvas_concat(skz_canvas_t* canvas, const skz_matrix_t* matrix) {
    reinterpret_cast<SkCanvas*>(canvas)->concat(skz::toSk(*matrix));
}

void skz_canvas_concat_m44(skz_canvas_t* canvas, const skz_m44_t* m44) {
    reinterpret_cast<SkCanvas*>(canvas)->concat(skz::toSk(*m44));
}

void skz_canvas_set_matrix(skz_canvas_t* canvas, const skz_matrix_t* matrix) {
    reinterpret_cast<SkCanvas*>(canvas)->setMatrix(skz::toSk(*matrix));
}

void skz_canvas_reset_matrix(skz_canvas_t* canvas) {
    reinterpret_cast<SkCanvas*>(canvas)->resetMatrix();
}

skz_matrix_t skz_canvas_get_total_matrix(const skz_canvas_t* canvas) {
    return skz::fromSk(reinterpret_cast<const SkCanvas*>(canvas)->getTotalMatrix());
}

void skz_canvas_clip_rect(skz_canvas_t* canvas, skz_rect_t rect, int op, bool aa) {
    reinterpret_cast<SkCanvas*>(canvas)->clipRect(skz::toSk(rect), static_cast<SkClipOp>(op), aa);
}

void skz_canvas_clip_rrect(skz_canvas_t* canvas, const skz_rrect_t* rrect, int op, bool aa) {
    reinterpret_cast<SkCanvas*>(canvas)->clipRRect(skz::toSk(*rrect), static_cast<SkClipOp>(op), aa);
}

void skz_canvas_clip_path(skz_canvas_t* canvas, const skz_path_t* path, int op, bool aa) {
    reinterpret_cast<SkCanvas*>(canvas)->clipPath(
        *reinterpret_cast<const SkPath*>(path), static_cast<SkClipOp>(op), aa);
}

void skz_canvas_clip_region(skz_canvas_t* canvas, const skz_region_t* region, int op) {
    reinterpret_cast<SkCanvas*>(canvas)->clipRegion(
        *reinterpret_cast<const SkRegion*>(region), static_cast<SkClipOp>(op));
}

skz_rect_t skz_canvas_get_local_clip_bounds(const skz_canvas_t* canvas) {
    return skz::fromSk(reinterpret_cast<const SkCanvas*>(canvas)->getLocalClipBounds());
}

skz_irect_t skz_canvas_get_device_clip_bounds(const skz_canvas_t* canvas) {
    return skz::fromSk(reinterpret_cast<const SkCanvas*>(canvas)->getDeviceClipBounds());
}

bool skz_canvas_is_clip_empty(const skz_canvas_t* canvas) {
    return reinterpret_cast<const SkCanvas*>(canvas)->isClipEmpty();
}

bool skz_canvas_is_clip_rect(const skz_canvas_t* canvas) {
    return reinterpret_cast<const SkCanvas*>(canvas)->isClipRect();
}

bool skz_canvas_quick_reject_rect(const skz_canvas_t* canvas, skz_rect_t rect) {
    return reinterpret_cast<const SkCanvas*>(canvas)->quickReject(skz::toSk(rect));
}

bool skz_canvas_quick_reject_path(const skz_canvas_t* canvas, const skz_path_t* path) {
    return reinterpret_cast<const SkCanvas*>(canvas)->quickReject(
        *reinterpret_cast<const SkPath*>(path));
}

void skz_canvas_clear(skz_canvas_t* canvas, uint32_t color) {
    reinterpret_cast<SkCanvas*>(canvas)->clear(color);
}

void skz_canvas_clear_color4f(skz_canvas_t* canvas, skz_color4f_t color) {
    reinterpret_cast<SkCanvas*>(canvas)->clear(skz::toSk(color));
}

void skz_canvas_draw_color(skz_canvas_t* canvas, uint32_t color, int mode) {
    reinterpret_cast<SkCanvas*>(canvas)->drawColor(color, static_cast<SkBlendMode>(mode));
}

void skz_canvas_draw_paint(skz_canvas_t* canvas, const skz_paint_t* paint) {
    reinterpret_cast<SkCanvas*>(canvas)->drawPaint(*reinterpret_cast<const SkPaint*>(paint));
}

void skz_canvas_draw_point(skz_canvas_t* canvas, float x, float y, const skz_paint_t* paint) {
    reinterpret_cast<SkCanvas*>(canvas)->drawPoint(x, y, *reinterpret_cast<const SkPaint*>(paint));
}

void skz_canvas_draw_points(skz_canvas_t* canvas, int mode, size_t count, const skz_point_t* pts, const skz_paint_t* paint) {
    reinterpret_cast<SkCanvas*>(canvas)->drawPoints(
        static_cast<SkCanvas::PointMode>(mode),
        {reinterpret_cast<const SkPoint*>(pts), count},
        *reinterpret_cast<const SkPaint*>(paint));
}

void skz_canvas_draw_line(skz_canvas_t* canvas, float x0, float y0, float x1, float y1, const skz_paint_t* paint) {
    reinterpret_cast<SkCanvas*>(canvas)->drawLine(x0, y0, x1, y1, *reinterpret_cast<const SkPaint*>(paint));
}

void skz_canvas_draw_rect(skz_canvas_t* canvas, skz_rect_t rect, const skz_paint_t* paint) {
    reinterpret_cast<SkCanvas*>(canvas)->drawRect(skz::toSk(rect), *reinterpret_cast<const SkPaint*>(paint));
}

void skz_canvas_draw_irect(skz_canvas_t* canvas, skz_irect_t rect, const skz_paint_t* paint) {
    reinterpret_cast<SkCanvas*>(canvas)->drawIRect(skz::toSk(rect), *reinterpret_cast<const SkPaint*>(paint));
}

void skz_canvas_draw_region(skz_canvas_t* canvas, const skz_region_t* region, const skz_paint_t* paint) {
    reinterpret_cast<SkCanvas*>(canvas)->drawRegion(
        *reinterpret_cast<const SkRegion*>(region), *reinterpret_cast<const SkPaint*>(paint));
}

void skz_canvas_draw_oval(skz_canvas_t* canvas, skz_rect_t oval, const skz_paint_t* paint) {
    reinterpret_cast<SkCanvas*>(canvas)->drawOval(skz::toSk(oval), *reinterpret_cast<const SkPaint*>(paint));
}

void skz_canvas_draw_rrect(skz_canvas_t* canvas, const skz_rrect_t* rrect, const skz_paint_t* paint) {
    reinterpret_cast<SkCanvas*>(canvas)->drawRRect(skz::toSk(*rrect), *reinterpret_cast<const SkPaint*>(paint));
}

void skz_canvas_draw_drrect(skz_canvas_t* canvas, const skz_rrect_t* outer, const skz_rrect_t* inner, const skz_paint_t* paint) {
    reinterpret_cast<SkCanvas*>(canvas)->drawDRRect(
        skz::toSk(*outer), skz::toSk(*inner), *reinterpret_cast<const SkPaint*>(paint));
}

void skz_canvas_draw_circle(skz_canvas_t* canvas, float cx, float cy, float radius, const skz_paint_t* paint) {
    reinterpret_cast<SkCanvas*>(canvas)->drawCircle(cx, cy, radius, *reinterpret_cast<const SkPaint*>(paint));
}

void skz_canvas_draw_arc(skz_canvas_t* canvas, skz_rect_t oval, float start_deg, float sweep_deg, bool use_center, const skz_paint_t* paint) {
    reinterpret_cast<SkCanvas*>(canvas)->drawArc(
        skz::toSk(oval), start_deg, sweep_deg, use_center, *reinterpret_cast<const SkPaint*>(paint));
}

void skz_canvas_draw_round_rect(skz_canvas_t* canvas, skz_rect_t rect, float rx, float ry, const skz_paint_t* paint) {
    reinterpret_cast<SkCanvas*>(canvas)->drawRoundRect(
        skz::toSk(rect), rx, ry, *reinterpret_cast<const SkPaint*>(paint));
}

void skz_canvas_draw_path(skz_canvas_t* canvas, const skz_path_t* path, const skz_paint_t* paint) {
    reinterpret_cast<SkCanvas*>(canvas)->drawPath(
        *reinterpret_cast<const SkPath*>(path), *reinterpret_cast<const SkPaint*>(paint));
}

void skz_canvas_draw_image(skz_canvas_t* canvas, const skz_image_t* img, float left, float top, const skz_sampling_options_t* sampling, const skz_paint_t* paint) {
    reinterpret_cast<SkCanvas*>(canvas)->drawImage(
        reinterpret_cast<const SkImage*>(img),
        left,
        top,
        skz::toSk(*sampling),
        reinterpret_cast<const SkPaint*>(paint));
}

void skz_canvas_draw_image_rect(skz_canvas_t* canvas, const skz_image_t* img, const skz_rect_t* src, skz_rect_t dst, const skz_sampling_options_t* sampling, const skz_paint_t* paint, int constraint) {
    if (src) {
        reinterpret_cast<SkCanvas*>(canvas)->drawImageRect(
            reinterpret_cast<const SkImage*>(img),
            skz::toSk(*src),
            skz::toSk(dst),
            skz::toSk(*sampling),
            reinterpret_cast<const SkPaint*>(paint),
            static_cast<SkCanvas::SrcRectConstraint>(constraint));
    } else {
        reinterpret_cast<SkCanvas*>(canvas)->drawImageRect(
            reinterpret_cast<const SkImage*>(img),
            skz::toSk(dst),
            skz::toSk(*sampling),
            reinterpret_cast<const SkPaint*>(paint));
    }
}

void skz_canvas_draw_simple_text(skz_canvas_t* canvas, const void* text, size_t byte_len, int encoding, float x, float y, const skz_font_t* font, const skz_paint_t* paint) {
    reinterpret_cast<SkCanvas*>(canvas)->drawSimpleText(
        text,
        byte_len,
        static_cast<SkTextEncoding>(encoding),
        x,
        y,
        *reinterpret_cast<const SkFont*>(font),
        *reinterpret_cast<const SkPaint*>(paint));
}

void skz_canvas_draw_glyphs(skz_canvas_t* canvas, size_t count, const uint16_t* glyphs, const skz_point_t* positions, skz_point_t origin, const skz_font_t* font, const skz_paint_t* paint) {
    reinterpret_cast<SkCanvas*>(canvas)->drawGlyphs(
        {glyphs, count},
        {reinterpret_cast<const SkPoint*>(positions), count},
        skz::toSk(origin),
        *reinterpret_cast<const SkFont*>(font),
        *reinterpret_cast<const SkPaint*>(paint));
}

void skz_canvas_draw_text_blob(skz_canvas_t* canvas, const skz_text_blob_t* blob, float x, float y, const skz_paint_t* paint) {
    reinterpret_cast<SkCanvas*>(canvas)->drawTextBlob(
        reinterpret_cast<const SkTextBlob*>(blob),
        x,
        y,
        *reinterpret_cast<const SkPaint*>(paint));
}

void skz_canvas_draw_picture(skz_canvas_t* canvas, const skz_picture_t* pic, const skz_matrix_t* matrix, const skz_paint_t* paint) {
    SkMatrix m;
    const SkMatrix* m_ptr = nullptr;
    if (matrix) {
        m = skz::toSk(*matrix);
        m_ptr = &m;
    }
    reinterpret_cast<SkCanvas*>(canvas)->drawPicture(
        reinterpret_cast<const SkPicture*>(pic),
        m_ptr,
        reinterpret_cast<const SkPaint*>(paint));
}

void skz_canvas_draw_vertices(skz_canvas_t* canvas, const skz_vertices_t* vertices, int mode, const skz_paint_t* paint) {
    reinterpret_cast<SkCanvas*>(canvas)->drawVertices(
        reinterpret_cast<const SkVertices*>(vertices),
        static_cast<SkBlendMode>(mode),
        *reinterpret_cast<const SkPaint*>(paint));
}

skz_owned_canvas_t* skz_canvas_new_from_bitmap(const skz_bitmap_t* bm) {
    return reinterpret_cast<skz_owned_canvas_t*>(
        new SkCanvas(*reinterpret_cast<const SkBitmap*>(bm)));
}

skz_canvas_t* skz_owned_canvas_as_canvas(skz_owned_canvas_t* oc) {
    return reinterpret_cast<skz_canvas_t*>(oc);
}

void skz_owned_canvas_destroy(skz_owned_canvas_t* oc) {
    delete reinterpret_cast<SkCanvas*>(oc);
}

skz_isize_t skz_canvas_get_base_layer_size(const skz_canvas_t* canvas) {
    return skz::fromSk(reinterpret_cast<const SkCanvas*>(canvas)->getBaseLayerSize());
}

void skz_canvas_clip_shader(skz_canvas_t* canvas, skz_shader_t* shader, int op) {
    reinterpret_cast<SkCanvas*>(canvas)->clipShader(
        sk_ref_sp(reinterpret_cast<SkShader*>(shader)),
        static_cast<SkClipOp>(op));
}

void skz_canvas_draw_image_nine(skz_canvas_t* canvas, const skz_image_t* img, skz_irect_t center, skz_rect_t dst, int filter_mode, const skz_paint_t* paint) {
    reinterpret_cast<SkCanvas*>(canvas)->drawImageNine(
        reinterpret_cast<const SkImage*>(img),
        skz::toSk(center),
        skz::toSk(dst),
        static_cast<SkFilterMode>(filter_mode),
        reinterpret_cast<const SkPaint*>(paint));
}

void skz_canvas_draw_image_lattice(skz_canvas_t* canvas, const skz_image_t* img, const skz_lattice_t* lattice, skz_rect_t dst, int filter_mode, const skz_paint_t* paint) {
    SkCanvas::Lattice sk_lat{};
    SkIRect bounds{};
    sk_lat.fXDivs = lattice->x_divs;
    sk_lat.fYDivs = lattice->y_divs;
    sk_lat.fRectTypes = reinterpret_cast<const SkCanvas::Lattice::RectType*>(lattice->rect_types);
    sk_lat.fXCount = lattice->x_count;
    sk_lat.fYCount = lattice->y_count;
    if (lattice->bounds) {
        bounds = skz::toSk(*lattice->bounds);
        sk_lat.fBounds = &bounds;
    }
    sk_lat.fColors = lattice->colors;
    reinterpret_cast<SkCanvas*>(canvas)->drawImageLattice(
        reinterpret_cast<const SkImage*>(img),
        sk_lat,
        skz::toSk(dst),
        static_cast<SkFilterMode>(filter_mode),
        reinterpret_cast<const SkPaint*>(paint));
}

void skz_canvas_draw_atlas(skz_canvas_t* canvas, const skz_image_t* atlas, const skz_rsxform_t* xforms, const skz_rect_t* tex, const uint32_t* colors, size_t count, int mode, const skz_sampling_options_t* sampling, const skz_rect_t* cull_rect, const skz_paint_t* paint) {
    SkRect cull{};
    const SkRect* cull_ptr = cull_rect ? (cull = skz::toSk(*cull_rect), &cull) : nullptr;
    SkSpan<const SkColor> color_span = colors ? SkSpan<const SkColor>(colors, count) : SkSpan<const SkColor>{};
    reinterpret_cast<SkCanvas*>(canvas)->drawAtlas(
        reinterpret_cast<const SkImage*>(atlas),
        {reinterpret_cast<const SkRSXform*>(xforms), count},
        {reinterpret_cast<const SkRect*>(tex), count},
        color_span,
        static_cast<SkBlendMode>(mode),
        skz::toSk(*sampling),
        cull_ptr,
        reinterpret_cast<const SkPaint*>(paint));
}

void skz_canvas_draw_patch(skz_canvas_t* canvas, const skz_point_t cubics[12], const uint32_t* colors_4, const skz_point_t* tex_4, int mode, const skz_paint_t* paint) {
    reinterpret_cast<SkCanvas*>(canvas)->drawPatch(
        reinterpret_cast<const SkPoint*>(cubics),
        colors_4,
        reinterpret_cast<const SkPoint*>(tex_4),
        static_cast<SkBlendMode>(mode),
        *reinterpret_cast<const SkPaint*>(paint));
}

static sk_sp<SkData> make_nul_terminated_data(const char* str, size_t len) {
    auto data = SkData::MakeUninitialized(len + 1);
    if (len > 0) {
        memcpy(data->writable_data(), str, len);
    }
    static_cast<char*>(data->writable_data())[len] = '\0';
    return data;
}

void skz_canvas_annotate_url(skz_canvas_t* canvas, skz_rect_t rect, const char* url, size_t url_len) {
    auto data = make_nul_terminated_data(url, url_len);
    SkAnnotateRectWithURL(reinterpret_cast<SkCanvas*>(canvas), skz::toSk(rect), data.get());
}

void skz_canvas_annotate_named_destination(skz_canvas_t* canvas, skz_point_t pt, const char* name, size_t name_len) {
    auto data = make_nul_terminated_data(name, name_len);
    SkAnnotateNamedDestination(reinterpret_cast<SkCanvas*>(canvas), skz::toSk(pt), data.get());
}

void skz_canvas_annotate_link_to_destination(skz_canvas_t* canvas, skz_rect_t rect, const char* name, size_t name_len) {
    auto data = make_nul_terminated_data(name, name_len);
    SkAnnotateLinkToDestination(reinterpret_cast<SkCanvas*>(canvas), skz::toSk(rect), data.get());
}

void skz_canvas_draw_shadow(skz_canvas_t* canvas, const skz_path_t* path, skz_point3_t z_plane_params, skz_point3_t light_pos, float light_radius, uint32_t ambient_color, uint32_t spot_color, uint32_t flags) {
    SkShadowUtils::DrawShadow(
        reinterpret_cast<SkCanvas*>(canvas),
        *reinterpret_cast<const SkPath*>(path),
        skz::toSk(z_plane_params),
        skz::toSk(light_pos),
        light_radius,
        ambient_color,
        spot_color,
        flags);
}

void skz_shadow_compute_tonal_colors(uint32_t in_ambient, uint32_t in_spot, uint32_t* out_ambient, uint32_t* out_spot) {
    SkColor a = 0, s = 0;
    SkShadowUtils::ComputeTonalColors(in_ambient, in_spot, &a, &s);
    if (out_ambient) *out_ambient = a;
    if (out_spot) *out_spot = s;
}

skz_surface_t* skz_surface_make_surface(skz_surface_t* surface, const skz_image_info_t* info) {
    return reinterpret_cast<skz_surface_t*>(
        reinterpret_cast<SkSurface*>(surface)->makeSurface(skz::toSk(*info)).release());
}

void skz_canvas_draw_mesh(skz_canvas_t* canvas, const skz_mesh_t* mesh, skz_blender_t* blender, const skz_paint_t* paint) {
    if (!mesh) return;
    reinterpret_cast<SkCanvas*>(canvas)->drawMesh(
        *reinterpret_cast<const SkMesh*>(mesh),
        sk_ref_sp(reinterpret_cast<SkBlender*>(blender)),
        *reinterpret_cast<const SkPaint*>(paint));
}

}  // extern "C"
