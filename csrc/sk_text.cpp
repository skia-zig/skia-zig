#include "sk_internal.h"

#include "include/core/SkData.h"
#include "include/core/SkFont.h"
#include "include/core/SkFontArguments.h"
#include "include/core/SkFontMetrics.h"
#include "include/core/SkFontMgr.h"
#include "include/core/SkFontParameters.h"
#include "include/core/SkFontStyle.h"
#include "include/core/SkPaint.h"
#include "include/core/SkPath.h"
#include "include/core/SkStream.h"
#include "include/core/SkString.h"
#include "include/core/SkTextBlob.h"
#include "include/core/SkTypeface.h"

#include <vector>

#if defined(__APPLE__)
#include "include/ports/SkFontMgr_mac_ct.h"
#elif defined(__linux__)
#include "include/ports/SkFontMgr_fontconfig.h"
#include "include/ports/SkFontMgr_empty.h"
#include "include/ports/SkFontScanner_FreeType.h"
#elif defined(_WIN32)
#include "include/ports/SkTypeface_win.h"
#endif

#include <cstring>

static_assert(sizeof(skz_font_metrics_t) == sizeof(SkFontMetrics));
static_assert(offsetof(skz_font_metrics_t, flags) == offsetof(SkFontMetrics, fFlags));
static_assert(offsetof(skz_font_metrics_t, top) == offsetof(SkFontMetrics, fTop));
static_assert(offsetof(skz_font_metrics_t, ascent) == offsetof(SkFontMetrics, fAscent));
static_assert(offsetof(skz_font_metrics_t, descent) == offsetof(SkFontMetrics, fDescent));
static_assert(offsetof(skz_font_metrics_t, strikeout_position) == offsetof(SkFontMetrics, fStrikeoutPosition));
static_assert(sizeof(skz_variation_coordinate_t) == sizeof(SkFontArguments::VariationPosition::Coordinate));
static_assert(offsetof(skz_variation_coordinate_t, axis) == offsetof(SkFontArguments::VariationPosition::Coordinate, axis));
static_assert(offsetof(skz_variation_coordinate_t, value) == offsetof(SkFontArguments::VariationPosition::Coordinate, value));
static_assert(sizeof(skz_text_blob_run_buffer_t) == sizeof(SkTextBlobBuilder::RunBuffer));
static_assert(offsetof(skz_text_blob_run_buffer_t, glyphs) == offsetof(SkTextBlobBuilder::RunBuffer, glyphs));
static_assert(offsetof(skz_text_blob_run_buffer_t, pos) == offsetof(SkTextBlobBuilder::RunBuffer, pos));

namespace {

SkFontStyle to_sk_font_style(skz_font_style_t s) {
    return SkFontStyle(s.weight, s.width, static_cast<SkFontStyle::Slant>(s.slant));
}

skz_font_style_t from_sk_font_style(SkFontStyle s) {
    return { s.weight(), s.width(), static_cast<int>(s.slant()) };
}

}  // namespace

extern "C" {

// ============================================================================
// FontMgr
// ============================================================================
skz_font_mgr_t* skz_font_mgr_new_default(void) {
#if defined(__APPLE__)
    return reinterpret_cast<skz_font_mgr_t*>(SkFontMgr_New_CoreText(nullptr).release());
#elif defined(__linux__)
    auto mgr = SkFontMgr_New_FontConfig(nullptr, SkFontScanner_Make_FreeType());
    if (!mgr) mgr = SkFontMgr_New_Custom_Empty();
    return reinterpret_cast<skz_font_mgr_t*>(mgr.release());
#elif defined(_WIN32)
    return reinterpret_cast<skz_font_mgr_t*>(SkFontMgr_New_DirectWrite().release());
#else
    return nullptr;
#endif
}

int32_t skz_font_mgr_count_families(const skz_font_mgr_t* mgr) {
    return reinterpret_cast<const SkFontMgr*>(mgr)->countFamilies();
}

skz_data_t* skz_font_mgr_get_family_name(const skz_font_mgr_t* mgr, int32_t index) {
    SkString name;
    reinterpret_cast<const SkFontMgr*>(mgr)->getFamilyName(index, &name);
    return reinterpret_cast<skz_data_t*>(SkData::MakeWithCopy(name.c_str(), name.size()).release());
}

skz_font_style_set_t* skz_font_mgr_create_style_set(const skz_font_mgr_t* mgr, int32_t index) {
    return reinterpret_cast<skz_font_style_set_t*>(
        reinterpret_cast<const SkFontMgr*>(mgr)->createStyleSet(index).release());
}

skz_font_style_set_t* skz_font_mgr_match_family(const skz_font_mgr_t* mgr, const char* family_name) {
    return reinterpret_cast<skz_font_style_set_t*>(
        reinterpret_cast<const SkFontMgr*>(mgr)->matchFamily(family_name).release());
}

skz_typeface_t* skz_font_mgr_match_family_style(const skz_font_mgr_t* mgr, const char* family_name, skz_font_style_t style) {
    return reinterpret_cast<skz_typeface_t*>(
        reinterpret_cast<const SkFontMgr*>(mgr)->matchFamilyStyle(family_name, to_sk_font_style(style)).release());
}

skz_typeface_t* skz_font_mgr_match_family_style_character(const skz_font_mgr_t* mgr, const char* family_name, skz_font_style_t style, const char* const* bcp47, int32_t bcp47_count, int32_t character) {
    return reinterpret_cast<skz_typeface_t*>(
        reinterpret_cast<const SkFontMgr*>(mgr)->matchFamilyStyleCharacter(
            family_name, to_sk_font_style(style),
            const_cast<const char**>(bcp47), bcp47_count, character).release());
}

skz_typeface_t* skz_font_mgr_make_from_data(const skz_font_mgr_t* mgr, skz_data_t* data, int32_t ttc_index) {
    return reinterpret_cast<skz_typeface_t*>(
        reinterpret_cast<const SkFontMgr*>(mgr)->makeFromData(
            sk_ref_sp(reinterpret_cast<SkData*>(data)), ttc_index).release());
}

skz_typeface_t* skz_font_mgr_make_from_file(const skz_font_mgr_t* mgr, const char* path, int32_t ttc_index) {
    return reinterpret_cast<skz_typeface_t*>(
        reinterpret_cast<const SkFontMgr*>(mgr)->makeFromFile(path, ttc_index).release());
}

void skz_font_mgr_ref(skz_font_mgr_t* mgr) { reinterpret_cast<SkFontMgr*>(mgr)->ref(); }
void skz_font_mgr_unref(skz_font_mgr_t* mgr) { reinterpret_cast<SkFontMgr*>(mgr)->unref(); }

// ============================================================================
// FontStyleSet
// ============================================================================
int32_t skz_font_style_set_count(skz_font_style_set_t* set) {
    return reinterpret_cast<SkFontStyleSet*>(set)->count();
}

void skz_font_style_set_get_style(skz_font_style_set_t* set, int32_t index, skz_font_style_t* out_style, skz_data_t** out_name) {
    SkFontStyle fs;
    SkString name;
    reinterpret_cast<SkFontStyleSet*>(set)->getStyle(index, out_style ? &fs : nullptr, out_name ? &name : nullptr);
    if (out_style) *out_style = from_sk_font_style(fs);
    if (out_name) {
        *out_name = reinterpret_cast<skz_data_t*>(SkData::MakeWithCopy(name.c_str(), name.size()).release());
    }
}

skz_typeface_t* skz_font_style_set_create_typeface(skz_font_style_set_t* set, int32_t index) {
    return reinterpret_cast<skz_typeface_t*>(
        reinterpret_cast<SkFontStyleSet*>(set)->createTypeface(index).release());
}

skz_typeface_t* skz_font_style_set_match_style(skz_font_style_set_t* set, skz_font_style_t pattern) {
    return reinterpret_cast<skz_typeface_t*>(
        reinterpret_cast<SkFontStyleSet*>(set)->matchStyle(to_sk_font_style(pattern)).release());
}

void skz_font_style_set_ref(skz_font_style_set_t* set) { reinterpret_cast<SkFontStyleSet*>(set)->ref(); }
void skz_font_style_set_unref(skz_font_style_set_t* set) { reinterpret_cast<SkFontStyleSet*>(set)->unref(); }

// ============================================================================
// Typeface
// ============================================================================
skz_font_style_t skz_typeface_get_font_style(const skz_typeface_t* tf) {
    return from_sk_font_style(reinterpret_cast<const SkTypeface*>(tf)->fontStyle());
}

bool skz_typeface_is_bold(const skz_typeface_t* tf) {
    return reinterpret_cast<const SkTypeface*>(tf)->isBold();
}

bool skz_typeface_is_italic(const skz_typeface_t* tf) {
    return reinterpret_cast<const SkTypeface*>(tf)->isItalic();
}

bool skz_typeface_is_fixed_pitch(const skz_typeface_t* tf) {
    return reinterpret_cast<const SkTypeface*>(tf)->isFixedPitch();
}

int32_t skz_typeface_count_glyphs(const skz_typeface_t* tf) {
    return reinterpret_cast<const SkTypeface*>(tf)->countGlyphs();
}

int32_t skz_typeface_get_units_per_em(const skz_typeface_t* tf) {
    return reinterpret_cast<const SkTypeface*>(tf)->getUnitsPerEm();
}

skz_data_t* skz_typeface_get_family_name(const skz_typeface_t* tf) {
    SkString name;
    reinterpret_cast<const SkTypeface*>(tf)->getFamilyName(&name);
    return reinterpret_cast<skz_data_t*>(SkData::MakeWithCopy(name.c_str(), name.size()).release());
}

uint32_t skz_typeface_unique_id(const skz_typeface_t* tf) {
    return reinterpret_cast<const SkTypeface*>(tf)->uniqueID();
}

skz_typeface_t* skz_typeface_make_clone_variations(const skz_typeface_t* tf, const skz_variation_coordinate_t* coords, size_t count) {
    SkFontArguments args;
    SkFontArguments::VariationPosition pos{
        reinterpret_cast<const SkFontArguments::VariationPosition::Coordinate*>(coords),
        static_cast<int>(count)
    };
    args.setVariationDesignPosition(pos);
    return reinterpret_cast<skz_typeface_t*>(
        reinterpret_cast<const SkTypeface*>(tf)->makeClone(args).release());
}

int32_t skz_typeface_get_variation_design_parameters(const skz_typeface_t* tf, skz_variation_axis_t* out_axes, size_t count) {
    const auto* face = reinterpret_cast<const SkTypeface*>(tf);
    if (!out_axes || count == 0) {
        return face->getVariationDesignParameters({});
    }
    std::vector<SkFontParameters::Variation::Axis> axes(count);
    int n = face->getVariationDesignParameters({axes.data(), axes.size()});
    if (n > 0) {
        const size_t copy_n = std::min(static_cast<size_t>(n), count);
        for (size_t i = 0; i < copy_n; ++i) {
            out_axes[i] = { axes[i].tag, axes[i].min, axes[i].def, axes[i].max, axes[i].isHidden() };
        }
    }
    return n;
}

skz_data_t* skz_typeface_get_postscript_name(const skz_typeface_t* tf) {
    SkString name;
    if (!reinterpret_cast<const SkTypeface*>(tf)->getPostScriptName(&name)) return nullptr;
    return reinterpret_cast<skz_data_t*>(SkData::MakeWithCopy(name.c_str(), name.size()).release());
}

bool skz_typeface_get_kerning_pair_adjustments(const skz_typeface_t* tf, const uint16_t* glyphs, size_t glyph_count, int32_t* out_adjustments, size_t adj_count) {
    return reinterpret_cast<const SkTypeface*>(tf)->getKerningPairAdjustments(
        {glyphs, glyph_count}, {out_adjustments, adj_count});
}

skz_data_t* skz_typeface_serialize(const skz_typeface_t* tf, int behavior) {
    return reinterpret_cast<skz_data_t*>(
        reinterpret_cast<const SkTypeface*>(tf)->serialize(
            static_cast<SkTypeface::SerializeBehavior>(behavior)).release());
}

skz_typeface_t* skz_typeface_deserialize(const void* data, size_t len, skz_font_mgr_t* last_resort_mgr) {
    SkMemoryStream stream(data, len, /*copyData=*/false);
    return reinterpret_cast<skz_typeface_t*>(
        SkTypeface::MakeDeserialize(&stream, sk_ref_sp(reinterpret_cast<SkFontMgr*>(last_resort_mgr))).release());
}

int32_t skz_typeface_count_tables(const skz_typeface_t* tf) {
    return reinterpret_cast<const SkTypeface*>(tf)->countTables();
}

int32_t skz_typeface_read_table_tags(const skz_typeface_t* tf, uint32_t* tags, size_t count) {
    return reinterpret_cast<const SkTypeface*>(tf)->readTableTags({tags, count});
}

skz_data_t* skz_typeface_copy_table_data(const skz_typeface_t* tf, uint32_t tag) {
    return reinterpret_cast<skz_data_t*>(
        reinterpret_cast<const SkTypeface*>(tf)->copyTableData(tag).release());
}

void skz_typeface_ref(skz_typeface_t* tf) { reinterpret_cast<SkTypeface*>(tf)->ref(); }
void skz_typeface_unref(skz_typeface_t* tf) { reinterpret_cast<SkTypeface*>(tf)->unref(); }

// ============================================================================
// Font
// ============================================================================
skz_font_t* skz_font_new(skz_typeface_t* tf, float size, float scale_x, float skew_x) {
    return reinterpret_cast<skz_font_t*>(
        new SkFont(sk_ref_sp(reinterpret_cast<SkTypeface*>(tf)), size, scale_x, skew_x));
}

skz_font_t* skz_font_clone(const skz_font_t* font) {
    return reinterpret_cast<skz_font_t*>(new SkFont(*reinterpret_cast<const SkFont*>(font)));
}

void skz_font_destroy(skz_font_t* font) {
    delete reinterpret_cast<SkFont*>(font);
}

float skz_font_get_size(const skz_font_t* font) {
    return reinterpret_cast<const SkFont*>(font)->getSize();
}

void skz_font_set_size(skz_font_t* font, float size) {
    reinterpret_cast<SkFont*>(font)->setSize(size);
}

void skz_font_set_edging(skz_font_t* font, int edging) {
    reinterpret_cast<SkFont*>(font)->setEdging(static_cast<SkFont::Edging>(edging));
}

void skz_font_set_hinting(skz_font_t* font, int hinting) {
    reinterpret_cast<SkFont*>(font)->setHinting(static_cast<SkFontHinting>(hinting));
}

void skz_font_set_subpixel(skz_font_t* font, bool subpixel) {
    reinterpret_cast<SkFont*>(font)->setSubpixel(subpixel);
}

void skz_font_set_embolden(skz_font_t* font, bool embolden) {
    reinterpret_cast<SkFont*>(font)->setEmbolden(embolden);
}

float skz_font_get_metrics(const skz_font_t* font, skz_font_metrics_t* out_metrics) {
    SkFontMetrics m{};
    float spacing = reinterpret_cast<const SkFont*>(font)->getMetrics(&m);
    if (out_metrics) {
        std::memcpy(out_metrics, &m, sizeof(SkFontMetrics));
    }
    return spacing;
}

float skz_font_get_spacing(const skz_font_t* font) {
    return reinterpret_cast<const SkFont*>(font)->getSpacing();
}

uint16_t skz_font_unichar_to_glyph(const skz_font_t* font, int32_t unichar) {
    return reinterpret_cast<const SkFont*>(font)->unicharToGlyph(unichar);
}

void skz_font_unichars_to_glyphs(const skz_font_t* font, const int32_t* unichars, size_t count, uint16_t* out_glyphs) {
    reinterpret_cast<const SkFont*>(font)->unicharsToGlyphs({unichars, count}, {out_glyphs, count});
}

size_t skz_font_text_to_glyphs(const skz_font_t* font, const void* text, size_t byte_len, int encoding, uint16_t* glyphs, size_t max_glyph_count) {
    return reinterpret_cast<const SkFont*>(font)->textToGlyphs(
        text,
        byte_len,
        static_cast<SkTextEncoding>(encoding),
        {glyphs, max_glyph_count});
}

float skz_font_measure_text(const skz_font_t* font, const void* text, size_t byte_len, int encoding, skz_rect_t* bounds, const skz_paint_t* paint) {
    SkRect r{};
    float adv = reinterpret_cast<const SkFont*>(font)->measureText(
        text,
        byte_len,
        static_cast<SkTextEncoding>(encoding),
        bounds ? &r : nullptr,
        reinterpret_cast<const SkPaint*>(paint));
    if (bounds) *bounds = skz::fromSk(r);
    return adv;
}

void skz_font_get_widths(const skz_font_t* font, const uint16_t* glyphs, size_t count, float* widths) {
    reinterpret_cast<const SkFont*>(font)->getWidths({glyphs, count}, {widths, count});
}

void skz_font_get_bounds(const skz_font_t* font, const uint16_t* glyphs, size_t count, skz_rect_t* bounds, const skz_paint_t* paint) {
    reinterpret_cast<const SkFont*>(font)->getBounds(
        {glyphs, count},
        {reinterpret_cast<SkRect*>(bounds), count},
        reinterpret_cast<const SkPaint*>(paint));
}

void skz_font_get_pos(const skz_font_t* font, const uint16_t* glyphs, size_t count, skz_point_t* out_pos, skz_point_t origin) {
    reinterpret_cast<const SkFont*>(font)->getPos(
        {glyphs, count},
        {reinterpret_cast<SkPoint*>(out_pos), count},
        skz::toSk(origin));
}

void skz_font_get_xpos(const skz_font_t* font, const uint16_t* glyphs, size_t count, float* out_xpos, float origin) {
    reinterpret_cast<const SkFont*>(font)->getXPos({glyphs, count}, {out_xpos, count}, origin);
}

skz_path_t* skz_font_get_path(const skz_font_t* font, uint16_t glyph) {
    auto opt = reinterpret_cast<const SkFont*>(font)->getPath(glyph);
    if (!opt.has_value()) return nullptr;
    return reinterpret_cast<skz_path_t*>(new SkPath(std::move(*opt)));
}

// ============================================================================
// TextBlob & TextBlobBuilder
// ============================================================================
skz_text_blob_t* skz_text_blob_make_from_text(const void* text, size_t byte_len, const skz_font_t* font, int encoding) {
    return reinterpret_cast<skz_text_blob_t*>(
        SkTextBlob::MakeFromText(
            text, byte_len, *reinterpret_cast<const SkFont*>(font),
            static_cast<SkTextEncoding>(encoding)).release());
}

skz_text_blob_t* skz_text_blob_make_from_pos_text(const void* text, size_t byte_len, const skz_point_t* pos, size_t pos_count, const skz_font_t* font, int encoding) {
    return reinterpret_cast<skz_text_blob_t*>(
        SkTextBlob::MakeFromPosText(
            text, byte_len, {reinterpret_cast<const SkPoint*>(pos), pos_count},
            *reinterpret_cast<const SkFont*>(font),
            static_cast<SkTextEncoding>(encoding)).release());
}

skz_rect_t skz_text_blob_bounds(const skz_text_blob_t* blob) {
    return skz::fromSk(reinterpret_cast<const SkTextBlob*>(blob)->bounds());
}

uint32_t skz_text_blob_unique_id(const skz_text_blob_t* blob) {
    return reinterpret_cast<const SkTextBlob*>(blob)->uniqueID();
}

void skz_text_blob_ref(skz_text_blob_t* blob) { reinterpret_cast<SkTextBlob*>(blob)->ref(); }
void skz_text_blob_unref(skz_text_blob_t* blob) { reinterpret_cast<SkTextBlob*>(blob)->unref(); }

skz_text_blob_builder_t* skz_text_blob_builder_new(void) {
    return reinterpret_cast<skz_text_blob_builder_t*>(new SkTextBlobBuilder());
}

void skz_text_blob_builder_destroy(skz_text_blob_builder_t* builder) {
    delete reinterpret_cast<SkTextBlobBuilder*>(builder);
}

skz_text_blob_t* skz_text_blob_builder_make(skz_text_blob_builder_t* builder) {
    return reinterpret_cast<skz_text_blob_t*>(
        reinterpret_cast<SkTextBlobBuilder*>(builder)->make().release());
}

skz_text_blob_run_buffer_t skz_text_blob_builder_alloc_run(skz_text_blob_builder_t* builder, const skz_font_t* font, int32_t count, float x, float y, const skz_rect_t* bounds) {
    SkRect r = bounds ? skz::toSk(*bounds) : SkRect::MakeEmpty();
    const auto& rb = reinterpret_cast<SkTextBlobBuilder*>(builder)->allocRun(
        *reinterpret_cast<const SkFont*>(font), count, x, y, bounds ? &r : nullptr);
    return { rb.glyphs, rb.pos, rb.utf8text, rb.clusters };
}

skz_text_blob_run_buffer_t skz_text_blob_builder_alloc_run_pos_h(skz_text_blob_builder_t* builder, const skz_font_t* font, int32_t count, float y, const skz_rect_t* bounds) {
    SkRect r = bounds ? skz::toSk(*bounds) : SkRect::MakeEmpty();
    const auto& rb = reinterpret_cast<SkTextBlobBuilder*>(builder)->allocRunPosH(
        *reinterpret_cast<const SkFont*>(font), count, y, bounds ? &r : nullptr);
    return { rb.glyphs, rb.pos, rb.utf8text, rb.clusters };
}

skz_text_blob_run_buffer_t skz_text_blob_builder_alloc_run_pos(skz_text_blob_builder_t* builder, const skz_font_t* font, int32_t count, const skz_rect_t* bounds) {
    SkRect r = bounds ? skz::toSk(*bounds) : SkRect::MakeEmpty();
    const auto& rb = reinterpret_cast<SkTextBlobBuilder*>(builder)->allocRunPos(
        *reinterpret_cast<const SkFont*>(font), count, bounds ? &r : nullptr);
    return { rb.glyphs, rb.pos, rb.utf8text, rb.clusters };
}

skz_text_blob_run_buffer_t skz_text_blob_builder_alloc_run_rsxform(skz_text_blob_builder_t* builder, const skz_font_t* font, int32_t count) {
    const auto& rb = reinterpret_cast<SkTextBlobBuilder*>(builder)->allocRunRSXform(
        *reinterpret_cast<const SkFont*>(font), count);
    return { rb.glyphs, rb.pos, rb.utf8text, rb.clusters };
}

}  // extern "C"
