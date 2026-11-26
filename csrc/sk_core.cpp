#include "sk_internal.h"

#include "include/core/SkColorSpace.h"
#include "include/core/SkData.h"
#include "include/core/SkGraphics.h"
#include "include/core/SkPath.h"
#include "include/core/SkRegion.h"
#include "include/core/SkStream.h"
#include "modules/skcms/skcms.h"

extern "C" {

// ============================================================================
// Graphics global caches
// ============================================================================
void skz_graphics_init(void) { SkGraphics::Init(); }
size_t skz_graphics_get_font_cache_limit(void) { return SkGraphics::GetFontCacheLimit(); }
size_t skz_graphics_set_font_cache_limit(size_t bytes) { return SkGraphics::SetFontCacheLimit(bytes); }
size_t skz_graphics_get_font_cache_used(void) { return SkGraphics::GetFontCacheUsed(); }
void skz_graphics_purge_font_cache(void) { SkGraphics::PurgeFontCache(); }
size_t skz_graphics_get_resource_cache_total_byte_limit(void) { return SkGraphics::GetResourceCacheTotalByteLimit(); }
size_t skz_graphics_set_resource_cache_total_byte_limit(size_t new_limit) { return SkGraphics::SetResourceCacheTotalByteLimit(new_limit); }
size_t skz_graphics_get_resource_cache_total_bytes_used(void) { return SkGraphics::GetResourceCacheTotalBytesUsed(); }
void skz_graphics_purge_resource_cache(void) { SkGraphics::PurgeResourceCache(); }
void skz_graphics_purge_all_caches(void) { SkGraphics::PurgeAllCaches(); }

// ============================================================================
// ColorSpace
// ============================================================================
skz_color_space_t* skz_color_space_make_srgb(void) {
    return reinterpret_cast<skz_color_space_t*>(SkColorSpace::MakeSRGB().release());
}

skz_color_space_t* skz_color_space_make_srgb_linear(void) {
    return reinterpret_cast<skz_color_space_t*>(SkColorSpace::MakeSRGBLinear().release());
}

skz_color_space_t* skz_color_space_make_display_p3(void) {
    return reinterpret_cast<skz_color_space_t*>(
        SkColorSpace::MakeRGB(SkNamedTransferFn::kSRGB, SkNamedGamut::kDisplayP3).release());
}

skz_color_space_t* skz_color_space_make_rec2020(void) {
    return reinterpret_cast<skz_color_space_t*>(
        SkColorSpace::MakeRGB(SkNamedTransferFn::kRec2020, SkNamedGamut::kRec2020).release());
}

skz_color_space_t* skz_color_space_make_rgb(const skz_transfer_fn_t* transfer_fn, const float gamut_3x3[9]) {
    skcms_TransferFunction tf = {
        transfer_fn->g, transfer_fn->a, transfer_fn->b, transfer_fn->c,
        transfer_fn->d, transfer_fn->e, transfer_fn->f
    };
    skcms_Matrix3x3 m = {{
        { gamut_3x3[0], gamut_3x3[1], gamut_3x3[2] },
        { gamut_3x3[3], gamut_3x3[4], gamut_3x3[5] },
        { gamut_3x3[6], gamut_3x3[7], gamut_3x3[8] },
    }};
    return reinterpret_cast<skz_color_space_t*>(SkColorSpace::MakeRGB(tf, m).release());
}

skz_color_space_t* skz_color_space_make_icc(const void* data, size_t len) {
    skcms_ICCProfile profile{};
    if (!skcms_Parse(data, len, &profile)) return nullptr;
    return reinterpret_cast<skz_color_space_t*>(SkColorSpace::Make(profile).release());
}

skz_color_space_t* skz_color_space_make_linear_gamma(const skz_color_space_t* cs) {
    return reinterpret_cast<skz_color_space_t*>(
        reinterpret_cast<const SkColorSpace*>(cs)->makeLinearGamma().release());
}

skz_color_space_t* skz_color_space_make_srgb_gamma(const skz_color_space_t* cs) {
    return reinterpret_cast<skz_color_space_t*>(
        reinterpret_cast<const SkColorSpace*>(cs)->makeSRGBGamma().release());
}

bool skz_color_space_is_srgb(const skz_color_space_t* cs) {
    return reinterpret_cast<const SkColorSpace*>(cs)->isSRGB();
}

bool skz_color_space_gamma_close_to_srgb(const skz_color_space_t* cs) {
    return reinterpret_cast<const SkColorSpace*>(cs)->gammaCloseToSRGB();
}

bool skz_color_space_gamma_is_linear(const skz_color_space_t* cs) {
    return reinterpret_cast<const SkColorSpace*>(cs)->gammaIsLinear();
}

bool skz_color_space_equals(const skz_color_space_t* a, const skz_color_space_t* b) {
    return SkColorSpace::Equals(
        reinterpret_cast<const SkColorSpace*>(a),
        reinterpret_cast<const SkColorSpace*>(b));
}

void skz_color_space_ref(skz_color_space_t* cs) {
    reinterpret_cast<SkColorSpace*>(cs)->ref();
}

void skz_color_space_unref(skz_color_space_t* cs) {
    reinterpret_cast<SkColorSpace*>(cs)->unref();
}

// ============================================================================
// Data & Streams
// ============================================================================
skz_data_t* skz_data_new_empty(void) {
    return reinterpret_cast<skz_data_t*>(SkData::MakeEmpty().release());
}

skz_data_t* skz_data_new_with_copy(const void* data, size_t len) {
    return reinterpret_cast<skz_data_t*>(SkData::MakeWithCopy(data, len).release());
}

skz_data_t* skz_data_new_from_file(const char* path) {
    return reinterpret_cast<skz_data_t*>(SkData::MakeFromFileName(path).release());
}

size_t skz_data_size(const skz_data_t* data) {
    return reinterpret_cast<const SkData*>(data)->size();
}

const uint8_t* skz_data_bytes(const skz_data_t* data) {
    return reinterpret_cast<const SkData*>(data)->bytes();
}

void skz_data_ref(skz_data_t* data) {
    reinterpret_cast<SkData*>(data)->ref();
}

void skz_data_unref(skz_data_t* data) {
    reinterpret_cast<SkData*>(data)->unref();
}

skz_memory_stream_t* skz_memory_stream_new_with_copy(const void* data, size_t len) {
    return reinterpret_cast<skz_memory_stream_t*>(SkMemoryStream::MakeCopy(data, len).release());
}

skz_memory_stream_t* skz_memory_stream_new_from_data(skz_data_t* data) {
    return reinterpret_cast<skz_memory_stream_t*>(
        SkMemoryStream::Make(sk_ref_sp(reinterpret_cast<SkData*>(data))).release());
}

void skz_memory_stream_destroy(skz_memory_stream_t* stream) {
    delete reinterpret_cast<SkMemoryStream*>(stream);
}

size_t skz_memory_stream_get_length(const skz_memory_stream_t* stream) {
    return reinterpret_cast<const SkMemoryStream*>(stream)->getLength();
}

size_t skz_memory_stream_get_position(const skz_memory_stream_t* stream) {
    return reinterpret_cast<const SkMemoryStream*>(stream)->getPosition();
}

size_t skz_memory_stream_read(skz_memory_stream_t* stream, void* buf, size_t size) {
    return reinterpret_cast<SkMemoryStream*>(stream)->read(buf, size);
}

bool skz_memory_stream_rewind(skz_memory_stream_t* stream) {
    return reinterpret_cast<SkMemoryStream*>(stream)->rewind();
}

skz_dynamic_wstream_t* skz_dynamic_wstream_new(void) {
    return reinterpret_cast<skz_dynamic_wstream_t*>(new SkDynamicMemoryWStream());
}

void skz_dynamic_wstream_destroy(skz_dynamic_wstream_t* stream) {
    delete reinterpret_cast<SkDynamicMemoryWStream*>(stream);
}

bool skz_dynamic_wstream_write(skz_dynamic_wstream_t* stream, const void* data, size_t len) {
    return reinterpret_cast<SkDynamicMemoryWStream*>(stream)->write(data, len);
}

size_t skz_dynamic_wstream_bytes_written(const skz_dynamic_wstream_t* stream) {
    return reinterpret_cast<const SkDynamicMemoryWStream*>(stream)->bytesWritten();
}

skz_data_t* skz_dynamic_wstream_detach_as_data(skz_dynamic_wstream_t* stream) {
    return reinterpret_cast<skz_data_t*>(
        reinterpret_cast<SkDynamicMemoryWStream*>(stream)->detachAsData().release());
}

void skz_dynamic_wstream_copy_to(const skz_dynamic_wstream_t* stream, void* dst) {
    reinterpret_cast<const SkDynamicMemoryWStream*>(stream)->copyTo(dst);
}

void skz_dynamic_wstream_reset(skz_dynamic_wstream_t* stream) {
    reinterpret_cast<SkDynamicMemoryWStream*>(stream)->reset();
}

// ============================================================================
// Region
// ============================================================================
skz_region_t* skz_region_new(void) {
    return reinterpret_cast<skz_region_t*>(new SkRegion());
}

void skz_region_destroy(skz_region_t* r) {
    delete reinterpret_cast<SkRegion*>(r);
}

bool skz_region_is_empty(const skz_region_t* r) {
    return reinterpret_cast<const SkRegion*>(r)->isEmpty();
}

bool skz_region_is_rect(const skz_region_t* r) {
    return reinterpret_cast<const SkRegion*>(r)->isRect();
}

bool skz_region_is_complex(const skz_region_t* r) {
    return reinterpret_cast<const SkRegion*>(r)->isComplex();
}

skz_irect_t skz_region_get_bounds(const skz_region_t* r) {
    return skz::fromSk(reinterpret_cast<const SkRegion*>(r)->getBounds());
}

bool skz_region_set_empty(skz_region_t* r) {
    return reinterpret_cast<SkRegion*>(r)->setEmpty();
}

bool skz_region_set_rect(skz_region_t* r, skz_irect_t rect) {
    return reinterpret_cast<SkRegion*>(r)->setRect(skz::toSk(rect));
}

bool skz_region_set_path(skz_region_t* r, const skz_path_t* path, const skz_region_t* clip) {
    return reinterpret_cast<SkRegion*>(r)->setPath(
        *reinterpret_cast<const SkPath*>(path),
        *reinterpret_cast<const SkRegion*>(clip));
}

bool skz_region_contains_point(const skz_region_t* r, int32_t x, int32_t y) {
    return reinterpret_cast<const SkRegion*>(r)->contains(x, y);
}

bool skz_region_op_rect(skz_region_t* r, skz_irect_t rect, int op) {
    return reinterpret_cast<SkRegion*>(r)->op(skz::toSk(rect), static_cast<SkRegion::Op>(op));
}

bool skz_region_op_region(skz_region_t* r, const skz_region_t* other, int op) {
    return reinterpret_cast<SkRegion*>(r)->op(
        *reinterpret_cast<const SkRegion*>(other),
        static_cast<SkRegion::Op>(op));
}

skz_path_t* skz_region_get_boundary_path(const skz_region_t* r) {
    SkPath path = reinterpret_cast<const SkRegion*>(r)->getBoundaryPath();
    return reinterpret_cast<skz_path_t*>(new SkPath(std::move(path)));
}

}  // extern "C"
