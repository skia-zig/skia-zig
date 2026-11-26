#include "sk_internal.h"

#include "include/core/SkContourMeasure.h"
#include "include/core/SkData.h"
#include "include/core/SkPaint.h"
#include "include/core/SkPath.h"
#include "include/core/SkPathBuilder.h"
#include "include/core/SkPathIter.h"
#include "include/core/SkPathMeasure.h"
#include "include/core/SkPathUtils.h"
#include "include/core/SkString.h"
#include "include/pathops/SkPathOps.h"
#include "include/utils/SkParsePath.h"

extern "C" {

// ============================================================================
// PathBuilder
// ============================================================================
skz_path_builder_t* skz_path_builder_new(void) {
    return reinterpret_cast<skz_path_builder_t*>(new SkPathBuilder());
}

void skz_path_builder_destroy(skz_path_builder_t* b) {
    delete reinterpret_cast<SkPathBuilder*>(b);
}

void skz_path_builder_reset(skz_path_builder_t* b) {
    reinterpret_cast<SkPathBuilder*>(b)->reset();
}

void skz_path_builder_set_fill_type(skz_path_builder_t* b, int fill_type) {
    reinterpret_cast<SkPathBuilder*>(b)->setFillType(static_cast<SkPathFillType>(fill_type));
}

void skz_path_builder_move_to(skz_path_builder_t* b, float x, float y) {
    reinterpret_cast<SkPathBuilder*>(b)->moveTo(x, y);
}

void skz_path_builder_rmove_to(skz_path_builder_t* b, float dx, float dy) {
    reinterpret_cast<SkPathBuilder*>(b)->rMoveTo(dx, dy);
}

void skz_path_builder_line_to(skz_path_builder_t* b, float x, float y) {
    reinterpret_cast<SkPathBuilder*>(b)->lineTo(x, y);
}

void skz_path_builder_rline_to(skz_path_builder_t* b, float dx, float dy) {
    reinterpret_cast<SkPathBuilder*>(b)->rLineTo(dx, dy);
}

void skz_path_builder_quad_to(skz_path_builder_t* b, float x1, float y1, float x2, float y2) {
    reinterpret_cast<SkPathBuilder*>(b)->quadTo(x1, y1, x2, y2);
}

void skz_path_builder_rquad_to(skz_path_builder_t* b, float dx1, float dy1, float dx2, float dy2) {
    reinterpret_cast<SkPathBuilder*>(b)->rQuadTo(dx1, dy1, dx2, dy2);
}

void skz_path_builder_conic_to(skz_path_builder_t* b, float x1, float y1, float x2, float y2, float w) {
    reinterpret_cast<SkPathBuilder*>(b)->conicTo(x1, y1, x2, y2, w);
}

void skz_path_builder_cubic_to(skz_path_builder_t* b, float x1, float y1, float x2, float y2, float x3, float y3) {
    reinterpret_cast<SkPathBuilder*>(b)->cubicTo(x1, y1, x2, y2, x3, y3);
}

void skz_path_builder_rcubic_to(skz_path_builder_t* b, float dx1, float dy1, float dx2, float dy2, float dx3, float dy3) {
    reinterpret_cast<SkPathBuilder*>(b)->rCubicTo(dx1, dy1, dx2, dy2, dx3, dy3);
}

void skz_path_builder_arc_to_oval(skz_path_builder_t* b, skz_rect_t oval, float start_deg, float sweep_deg, bool force_move_to) {
    reinterpret_cast<SkPathBuilder*>(b)->arcTo(skz::toSk(oval), start_deg, sweep_deg, force_move_to);
}

void skz_path_builder_arc_to_rotated(skz_path_builder_t* b, float rx, float ry, float x_axis_rotate, int large_arc, int sweep, float x, float y) {
    reinterpret_cast<SkPathBuilder*>(b)->arcTo(
        {rx, ry},
        x_axis_rotate,
        static_cast<SkPathBuilder::ArcSize>(large_arc),
        static_cast<SkPathDirection>(sweep),
        {x, y});
}

void skz_path_builder_close(skz_path_builder_t* b) {
    reinterpret_cast<SkPathBuilder*>(b)->close();
}

void skz_path_builder_add_rect(skz_path_builder_t* b, skz_rect_t rect, int dir) {
    reinterpret_cast<SkPathBuilder*>(b)->addRect(skz::toSk(rect), static_cast<SkPathDirection>(dir));
}

void skz_path_builder_add_oval(skz_path_builder_t* b, skz_rect_t oval, int dir) {
    reinterpret_cast<SkPathBuilder*>(b)->addOval(skz::toSk(oval), static_cast<SkPathDirection>(dir));
}

void skz_path_builder_add_circle(skz_path_builder_t* b, float x, float y, float radius, int dir) {
    reinterpret_cast<SkPathBuilder*>(b)->addCircle(x, y, radius, static_cast<SkPathDirection>(dir));
}

void skz_path_builder_add_rrect(skz_path_builder_t* b, const skz_rrect_t* rrect, int dir) {
    reinterpret_cast<SkPathBuilder*>(b)->addRRect(skz::toSk(*rrect), static_cast<SkPathDirection>(dir));
}

void skz_path_builder_add_arc(skz_path_builder_t* b, skz_rect_t oval, float start_deg, float sweep_deg) {
    reinterpret_cast<SkPathBuilder*>(b)->addArc(skz::toSk(oval), start_deg, sweep_deg);
}

void skz_path_builder_add_polygon(skz_path_builder_t* b, const skz_point_t* pts, size_t count, bool is_closed) {
    reinterpret_cast<SkPathBuilder*>(b)->addPolygon(
        {reinterpret_cast<const SkPoint*>(pts), count},
        is_closed);
}

void skz_path_builder_add_path(skz_path_builder_t* b, const skz_path_t* path) {
    reinterpret_cast<SkPathBuilder*>(b)->addPath(*reinterpret_cast<const SkPath*>(path));
}

void skz_path_builder_offset(skz_path_builder_t* b, float dx, float dy) {
    reinterpret_cast<SkPathBuilder*>(b)->offset(dx, dy);
}

void skz_path_builder_transform(skz_path_builder_t* b, const skz_matrix_t* matrix) {
    reinterpret_cast<SkPathBuilder*>(b)->transform(skz::toSk(*matrix));
}

skz_path_t* skz_path_builder_snapshot(const skz_path_builder_t* b) {
    return reinterpret_cast<skz_path_t*>(
        new SkPath(reinterpret_cast<const SkPathBuilder*>(b)->snapshot()));
}

skz_path_t* skz_path_builder_detach(skz_path_builder_t* b) {
    return reinterpret_cast<skz_path_t*>(
        new SkPath(reinterpret_cast<SkPathBuilder*>(b)->detach()));
}

// ============================================================================
// Path & PathOps
// ============================================================================
skz_path_t* skz_path_new_empty(void) {
    return reinterpret_cast<skz_path_t*>(new SkPath());
}

skz_path_t* skz_path_clone(const skz_path_t* path) {
    return reinterpret_cast<skz_path_t*>(new SkPath(*reinterpret_cast<const SkPath*>(path)));
}

void skz_path_destroy(skz_path_t* path) {
    delete reinterpret_cast<SkPath*>(path);
}

skz_path_t* skz_path_from_svg_string(const char* str) {
    auto opt = SkParsePath::FromSVGString(str);
    if (!opt.has_value()) return nullptr;
    return reinterpret_cast<skz_path_t*>(new SkPath(std::move(*opt)));
}

skz_data_t* skz_path_to_svg_string(const skz_path_t* path) {
    SkString s = SkParsePath::ToSVGString(*reinterpret_cast<const SkPath*>(path));
    return reinterpret_cast<skz_data_t*>(SkData::MakeWithCopy(s.c_str(), s.size()).release());
}

bool skz_path_is_empty(const skz_path_t* path) {
    return reinterpret_cast<const SkPath*>(path)->isEmpty();
}

int32_t skz_path_count_points(const skz_path_t* path) {
    return reinterpret_cast<const SkPath*>(path)->countPoints();
}

int32_t skz_path_count_verbs(const skz_path_t* path) {
    return reinterpret_cast<const SkPath*>(path)->countVerbs();
}

int skz_path_get_fill_type(const skz_path_t* path) {
    return static_cast<int>(reinterpret_cast<const SkPath*>(path)->getFillType());
}

skz_rect_t skz_path_get_bounds(const skz_path_t* path) {
    return skz::fromSk(reinterpret_cast<const SkPath*>(path)->getBounds());
}

skz_rect_t skz_path_compute_tight_bounds(const skz_path_t* path) {
    return skz::fromSk(reinterpret_cast<const SkPath*>(path)->computeTightBounds());
}

bool skz_path_contains(const skz_path_t* path, float x, float y) {
    return reinterpret_cast<const SkPath*>(path)->contains(x, y);
}

skz_path_t* skz_path_make_transform(const skz_path_t* path, const skz_matrix_t* matrix) {
    return reinterpret_cast<skz_path_t*>(
        new SkPath(reinterpret_cast<const SkPath*>(path)->makeTransform(skz::toSk(*matrix))));
}

skz_path_t* skz_path_make_offset(const skz_path_t* path, float dx, float dy) {
    return reinterpret_cast<skz_path_t*>(
        new SkPath(reinterpret_cast<const SkPath*>(path)->makeOffset(dx, dy)));
}

bool skz_path_is_convex(const skz_path_t* path) {
    return reinterpret_cast<const SkPath*>(path)->isConvex();
}

bool skz_path_is_finite(const skz_path_t* path) {
    return reinterpret_cast<const SkPath*>(path)->isFinite();
}

bool skz_path_is_rect(const skz_path_t* path, skz_rect_t* out_rect) {
    SkRect r{};
    if (!reinterpret_cast<const SkPath*>(path)->isRect(out_rect ? &r : nullptr)) return false;
    if (out_rect) *out_rect = skz::fromSk(r);
    return true;
}

bool skz_path_is_oval(const skz_path_t* path, skz_rect_t* out_bounds) {
    SkRect r{};
    if (!reinterpret_cast<const SkPath*>(path)->isOval(out_bounds ? &r : nullptr)) return false;
    if (out_bounds) *out_bounds = skz::fromSk(r);
    return true;
}

bool skz_path_is_rrect(const skz_path_t* path, skz_rrect_t* out_rrect) {
    SkRRect rr;
    if (!reinterpret_cast<const SkPath*>(path)->isRRect(out_rrect ? &rr : nullptr)) return false;
    if (out_rrect) *out_rrect = skz::fromSk(rr);
    return true;
}

bool skz_path_is_interpolatable(const skz_path_t* path, const skz_path_t* compare) {
    return reinterpret_cast<const SkPath*>(path)->isInterpolatable(
        *reinterpret_cast<const SkPath*>(compare));
}

skz_path_t* skz_path_interpolate(const skz_path_t* path, const skz_path_t* ending, float weight) {
    SkPath out;
    if (!reinterpret_cast<const SkPath*>(path)->interpolate(
            *reinterpret_cast<const SkPath*>(ending), weight, &out)) {
        return nullptr;
    }
    return reinterpret_cast<skz_path_t*>(new SkPath(std::move(out)));
}

skz_data_t* skz_path_serialize(const skz_path_t* path) {
    return reinterpret_cast<skz_data_t*>(
        reinterpret_cast<const SkPath*>(path)->serialize().release());
}

skz_path_t* skz_path_deserialize(const void* data, size_t len) {
    auto opt = SkPath::ReadFromMemory(data, len);
    if (!opt.has_value()) return nullptr;
    return reinterpret_cast<skz_path_t*>(new SkPath(std::move(*opt)));
}

struct SkzPathIterWrap {
    SkPath path_copy;
    SkPathIter iter;
    explicit SkzPathIterWrap(const SkPath& p) : path_copy(p), iter(path_copy.iter()) {}
};

skz_path_iter_t* skz_path_iter_new(const skz_path_t* path) {
    return reinterpret_cast<skz_path_iter_t*>(
        new SkzPathIterWrap(*reinterpret_cast<const SkPath*>(path)));
}

void skz_path_iter_destroy(skz_path_iter_t* it) {
    delete reinterpret_cast<SkzPathIterWrap*>(it);
}

bool skz_path_iter_next(skz_path_iter_t* it, skz_path_iter_rec_t* out_rec) {
    auto rec = reinterpret_cast<SkzPathIterWrap*>(it)->iter.next();
    if (!rec.has_value()) return false;
    out_rec->verb = static_cast<int>(rec->fVerb);
    out_rec->conic_weight = (rec->fVerb == SkPathVerb::kConic) ? rec->conicWeight() : 0.0f;
    size_t n = rec->fPoints.size();
    if (n > 4) n = 4;
    out_rec->point_count = static_cast<uint8_t>(n);
    for (size_t i = 0; i < n; ++i) {
        out_rec->pts[i] = skz::fromSk(rec->fPoints[i]);
    }
    for (size_t i = n; i < 4; ++i) {
        out_rec->pts[i] = {0, 0};
    }
    return true;
}

skz_contour_measure_iter_t* skz_contour_measure_iter_new(const skz_path_t* path, bool force_closed, float res_scale) {
    return reinterpret_cast<skz_contour_measure_iter_t*>(
        new SkContourMeasureIter(*reinterpret_cast<const SkPath*>(path), force_closed, res_scale));
}

void skz_contour_measure_iter_destroy(skz_contour_measure_iter_t* it) {
    delete reinterpret_cast<SkContourMeasureIter*>(it);
}

skz_contour_measure_t* skz_contour_measure_iter_next(skz_contour_measure_iter_t* it) {
    return reinterpret_cast<skz_contour_measure_t*>(
        reinterpret_cast<SkContourMeasureIter*>(it)->next().release());
}

void skz_contour_measure_ref(skz_contour_measure_t* cm) {
    reinterpret_cast<SkContourMeasure*>(cm)->ref();
}

void skz_contour_measure_unref(skz_contour_measure_t* cm) {
    reinterpret_cast<SkContourMeasure*>(cm)->unref();
}

float skz_contour_measure_length(const skz_contour_measure_t* cm) {
    return reinterpret_cast<const SkContourMeasure*>(cm)->length();
}

bool skz_contour_measure_is_closed(const skz_contour_measure_t* cm) {
    return reinterpret_cast<const SkContourMeasure*>(cm)->isClosed();
}

bool skz_contour_measure_get_pos_tan(const skz_contour_measure_t* cm, float distance, skz_point_t* pos, skz_point_t* tan) {
    SkPoint p{}, t{};
    if (!reinterpret_cast<const SkContourMeasure*>(cm)->getPosTan(distance, &p, &t)) return false;
    if (pos) *pos = skz::fromSk(p);
    if (tan) *tan = skz::fromSk(t);
    return true;
}

bool skz_contour_measure_get_matrix(const skz_contour_measure_t* cm, float distance, skz_matrix_t* matrix, uint32_t flags) {
    SkMatrix m;
    if (!reinterpret_cast<const SkContourMeasure*>(cm)->getMatrix(
            distance, &m, static_cast<SkContourMeasure::MatrixFlags>(flags))) {
        return false;
    }
    if (matrix) *matrix = skz::fromSk(m);
    return true;
}

skz_path_t* skz_contour_measure_get_segment(const skz_contour_measure_t* cm, float start_d, float stop_d, bool start_with_move_to) {
    SkPathBuilder builder;
    if (!reinterpret_cast<const SkContourMeasure*>(cm)->getSegment(start_d, stop_d, &builder, start_with_move_to)) {
        return nullptr;
    }
    return reinterpret_cast<skz_path_t*>(new SkPath(builder.detach()));
}

skz_path_t* skz_path_op(const skz_path_t* one, const skz_path_t* two, int op) {
    SkPath out;
    if (!Op(*reinterpret_cast<const SkPath*>(one),
            *reinterpret_cast<const SkPath*>(two),
            static_cast<SkPathOp>(op),
            &out)) {
        return nullptr;
    }
    return reinterpret_cast<skz_path_t*>(new SkPath(std::move(out)));
}

skz_path_t* skz_path_simplify(const skz_path_t* path) {
    SkPath out;
    if (!Simplify(*reinterpret_cast<const SkPath*>(path), &out)) {
        return nullptr;
    }
    return reinterpret_cast<skz_path_t*>(new SkPath(std::move(out)));
}

skz_path_t* skz_path_as_winding(const skz_path_t* path) {
    SkPath out;
    if (!AsWinding(*reinterpret_cast<const SkPath*>(path), &out)) {
        return nullptr;
    }
    return reinterpret_cast<skz_path_t*>(new SkPath(std::move(out)));
}

skz_path_t* skz_path_fill_with_paint(const skz_path_t* src, const skz_paint_t* paint, const skz_rect_t* cull_rect, const skz_matrix_t* ctm, bool* out_is_fill) {
    SkPathBuilder dst;
    SkRect cull{};
    const SkRect* cull_ptr = cull_rect ? (cull = skz::toSk(*cull_rect), &cull) : nullptr;
    SkMatrix m = ctm ? skz::toSk(*ctm) : SkMatrix::I();
    bool is_fill = skpathutils::FillPathWithPaint(
        *reinterpret_cast<const SkPath*>(src),
        *reinterpret_cast<const SkPaint*>(paint),
        &dst, cull_ptr, m);
    if (out_is_fill) *out_is_fill = is_fill;
    return reinterpret_cast<skz_path_t*>(new SkPath(dst.detach()));
}

// ============================================================================
// OpBuilder & PathMeasure
// ============================================================================
skz_op_builder_t* skz_op_builder_new(void) {
    return reinterpret_cast<skz_op_builder_t*>(new SkOpBuilder());
}

void skz_op_builder_destroy(skz_op_builder_t* b) {
    delete reinterpret_cast<SkOpBuilder*>(b);
}

void skz_op_builder_add(skz_op_builder_t* b, const skz_path_t* path, int op) {
    reinterpret_cast<SkOpBuilder*>(b)->add(
        *reinterpret_cast<const SkPath*>(path),
        static_cast<SkPathOp>(op));
}

skz_path_t* skz_op_builder_resolve(skz_op_builder_t* b) {
    SkPath out;
    if (!reinterpret_cast<SkOpBuilder*>(b)->resolve(&out)) {
        return nullptr;
    }
    return reinterpret_cast<skz_path_t*>(new SkPath(std::move(out)));
}

skz_path_measure_t* skz_path_measure_new(const skz_path_t* path, bool force_closed, float res_scale) {
    return reinterpret_cast<skz_path_measure_t*>(
        new SkPathMeasure(*reinterpret_cast<const SkPath*>(path), force_closed, res_scale));
}

void skz_path_measure_destroy(skz_path_measure_t* m) {
    delete reinterpret_cast<SkPathMeasure*>(m);
}

float skz_path_measure_get_length(skz_path_measure_t* m) {
    return reinterpret_cast<SkPathMeasure*>(m)->getLength();
}

bool skz_path_measure_get_pos_tan(skz_path_measure_t* m, float distance, skz_point_t* pos, skz_point_t* tan) {
    SkPoint p{}, t{};
    if (!reinterpret_cast<SkPathMeasure*>(m)->getPosTan(distance, &p, &t)) {
        return false;
    }
    if (pos) *pos = skz::fromSk(p);
    if (tan) *tan = skz::fromSk(t);
    return true;
}

skz_path_t* skz_path_measure_get_segment(skz_path_measure_t* m, float start_d, float stop_d, bool start_with_move_to) {
    SkPathBuilder builder;
    if (!reinterpret_cast<SkPathMeasure*>(m)->getSegment(start_d, stop_d, &builder, start_with_move_to)) {
        return nullptr;
    }
    return reinterpret_cast<skz_path_t*>(new SkPath(builder.detach()));
}

bool skz_path_measure_is_closed(skz_path_measure_t* m) {
    return reinterpret_cast<SkPathMeasure*>(m)->isClosed();
}

bool skz_path_measure_next_contour(skz_path_measure_t* m) {
    return reinterpret_cast<SkPathMeasure*>(m)->nextContour();
}

}  // extern "C"
