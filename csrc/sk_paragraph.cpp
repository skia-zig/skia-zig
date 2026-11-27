#include "sk_internal.h"

#ifdef SKZ_HAS_PARAGRAPH
#include "include/core/SkCanvas.h"
#include "include/core/SkFontMgr.h"
#include "include/core/SkPaint.h"
#include "include/core/SkString.h"
#include "include/core/SkTypeface.h"
#include "modules/skparagraph/include/FontCollection.h"
#include "modules/skparagraph/include/Paragraph.h"
#include "modules/skparagraph/include/ParagraphBuilder.h"
#include "modules/skparagraph/include/ParagraphStyle.h"
#include "modules/skparagraph/include/TextStyle.h"
#include "modules/skparagraph/include/TypefaceFontProvider.h"
#include "modules/skshaper/include/SkShaper.h"
#include "modules/skshaper/include/SkShaper_harfbuzz.h"
#include "modules/skshaper/include/SkShaper_skunicode.h"
#include "modules/skunicode/include/SkUnicode_icu.h"

#include <algorithm>
#include <vector>

namespace tl = skia::textlayout;

namespace {
skz_line_metrics_t from_line_metrics(const tl::LineMetrics& lm) {
    return {
        lm.fStartIndex,
        lm.fEndIndex,
        lm.fEndExcludingWhitespaces,
        lm.fEndIncludingNewline,
        lm.fHardBreak,
        lm.fAscent,
        lm.fDescent,
        lm.fUnscaledAscent,
        lm.fHeight,
        lm.fWidth,
        lm.fLeft,
        lm.fBaseline,
        lm.fLineNumber,
    };
}
}  // namespace
#endif

extern "C" {

skz_text_blob_t* skz_shaper_shape_to_text_blob(const uint8_t* utf8, size_t len, const skz_font_t* font, skz_font_mgr_t* font_mgr, bool left_to_right, float max_width, skz_point_t* out_end_point) {
    return skz_shaper_shape_to_text_blob_with_features(utf8, len, font, font_mgr, left_to_right, max_width, nullptr, 0, out_end_point);
}

skz_text_blob_t* skz_shaper_shape_to_text_blob_with_features(const uint8_t* utf8, size_t len, const skz_font_t* font, skz_font_mgr_t* font_mgr, bool left_to_right, float max_width, const skz_shaper_feature_t* features, size_t feature_count, skz_point_t* out_end_point) {
#ifdef SKZ_HAS_PARAGRAPH
    static_assert(sizeof(skz_shaper_feature_t) == sizeof(SkShaper::Feature));
    static_assert(offsetof(skz_shaper_feature_t, tag) == offsetof(SkShaper::Feature, tag));
    static_assert(offsetof(skz_shaper_feature_t, end) == offsetof(SkShaper::Feature, end));

    auto unicode = SkUnicodes::ICU::Make();
    if (!unicode) return nullptr;
    auto fallback = sk_ref_sp(reinterpret_cast<SkFontMgr*>(font_mgr));
    auto shaper = SkShapers::HB::ShaperDrivenWrapper(unicode, fallback);
    if (!shaper) return nullptr;

    const char* text = reinterpret_cast<const char*>(utf8);
    const SkFont& sk_font = *reinterpret_cast<const SkFont*>(font);
    auto font_iter = SkShaper::MakeFontMgrRunIterator(text, len, sk_font, fallback);
    auto bidi_iter = SkShapers::unicode::BidiRunIterator(unicode, text, len, left_to_right ? 0 : 1);
    auto script_iter = SkShapers::HB::ScriptRunIterator(text, len);
    auto lang_iter = SkShaper::MakeStdLanguageRunIterator(text, len);
    if (!font_iter || !bidi_iter || !script_iter || !lang_iter) return nullptr;

    SkTextBlobBuilderRunHandler handler(text, {0, 0});
    shaper->shape(
        text, len,
        *font_iter, *bidi_iter, *script_iter, *lang_iter,
        reinterpret_cast<const SkShaper::Feature*>(features), feature_count,
        max_width, &handler);
    if (out_end_point) {
        *out_end_point = skz::fromSk(handler.endPoint());
    }
    return reinterpret_cast<skz_text_blob_t*>(handler.makeBlob().release());
#else
    (void)utf8; (void)len; (void)font; (void)font_mgr; (void)left_to_right; (void)max_width;
    (void)features; (void)feature_count; (void)out_end_point;
    return nullptr;
#endif
}

skz_typeface_font_provider_t* skz_typeface_font_provider_new(void) {
#ifdef SKZ_HAS_PARAGRAPH
    return reinterpret_cast<skz_typeface_font_provider_t*>(sk_make_sp<tl::TypefaceFontProvider>().release());
#else
    return nullptr;
#endif
}

void skz_typeface_font_provider_register(skz_typeface_font_provider_t* provider, skz_typeface_t* tf, const char* alias) {
#ifdef SKZ_HAS_PARAGRAPH
    auto* p = reinterpret_cast<tl::TypefaceFontProvider*>(provider);
    auto sp = sk_ref_sp(reinterpret_cast<SkTypeface*>(tf));
    if (alias) {
        p->registerTypeface(std::move(sp), SkString(alias));
    } else {
        p->registerTypeface(std::move(sp));
    }
#else
    (void)provider; (void)tf; (void)alias;
#endif
}

void skz_typeface_font_provider_ref(skz_typeface_font_provider_t* provider) {
#ifdef SKZ_HAS_PARAGRAPH
    reinterpret_cast<tl::TypefaceFontProvider*>(provider)->ref();
#else
    (void)provider;
#endif
}

void skz_typeface_font_provider_unref(skz_typeface_font_provider_t* provider) {
#ifdef SKZ_HAS_PARAGRAPH
    reinterpret_cast<tl::TypefaceFontProvider*>(provider)->unref();
#else
    (void)provider;
#endif
}

skz_font_collection_t* skz_font_collection_new(void) {
#ifdef SKZ_HAS_PARAGRAPH
    return reinterpret_cast<skz_font_collection_t*>(sk_make_sp<tl::FontCollection>().release());
#else
    return nullptr;
#endif
}

void skz_font_collection_set_default_font_mgr(skz_font_collection_t* fc, skz_font_mgr_t* mgr) {
#ifdef SKZ_HAS_PARAGRAPH
    reinterpret_cast<tl::FontCollection*>(fc)->setDefaultFontManager(
        sk_ref_sp(reinterpret_cast<SkFontMgr*>(mgr)));
#else
    (void)fc; (void)mgr;
#endif
}

void skz_font_collection_set_asset_font_mgr(skz_font_collection_t* fc, skz_typeface_font_provider_t* provider) {
#ifdef SKZ_HAS_PARAGRAPH
    reinterpret_cast<tl::FontCollection*>(fc)->setAssetFontManager(
        sk_ref_sp(reinterpret_cast<SkFontMgr*>(provider)));
#else
    (void)fc; (void)provider;
#endif
}

void skz_font_collection_enable_font_fallback(skz_font_collection_t* fc, bool enabled) {
#ifdef SKZ_HAS_PARAGRAPH
    auto* col = reinterpret_cast<tl::FontCollection*>(fc);
    if (enabled) col->enableFontFallback();
    else col->disableFontFallback();
#else
    (void)fc; (void)enabled;
#endif
}

void skz_font_collection_set_paragraph_cache_enabled(skz_font_collection_t* fc, bool enabled) {
#ifdef SKZ_HAS_PARAGRAPH
    reinterpret_cast<tl::FontCollection*>(fc)->getParagraphCache()->turnOn(enabled);
#else
    (void)fc; (void)enabled;
#endif
}

void skz_font_collection_ref(skz_font_collection_t* fc) {
#ifdef SKZ_HAS_PARAGRAPH
    reinterpret_cast<tl::FontCollection*>(fc)->ref();
#else
    (void)fc;
#endif
}

void skz_font_collection_unref(skz_font_collection_t* fc) {
#ifdef SKZ_HAS_PARAGRAPH
    reinterpret_cast<tl::FontCollection*>(fc)->unref();
#else
    (void)fc;
#endif
}

skz_text_style_t* skz_text_style_new(void) {
#ifdef SKZ_HAS_PARAGRAPH
    return reinterpret_cast<skz_text_style_t*>(new tl::TextStyle());
#else
    return nullptr;
#endif
}

void skz_text_style_destroy(skz_text_style_t* ts) {
#ifdef SKZ_HAS_PARAGRAPH
    delete reinterpret_cast<tl::TextStyle*>(ts);
#else
    (void)ts;
#endif
}

void skz_text_style_set_color(skz_text_style_t* ts, uint32_t color) {
#ifdef SKZ_HAS_PARAGRAPH
    reinterpret_cast<tl::TextStyle*>(ts)->setColor(color);
#else
    (void)ts; (void)color;
#endif
}

void skz_text_style_set_font_size(skz_text_style_t* ts, float size) {
#ifdef SKZ_HAS_PARAGRAPH
    reinterpret_cast<tl::TextStyle*>(ts)->setFontSize(size);
#else
    (void)ts; (void)size;
#endif
}

void skz_text_style_set_font_style(skz_text_style_t* ts, skz_font_style_t style) {
#ifdef SKZ_HAS_PARAGRAPH
    reinterpret_cast<tl::TextStyle*>(ts)->setFontStyle(
        SkFontStyle(style.weight, style.width, static_cast<SkFontStyle::Slant>(style.slant)));
#else
    (void)ts; (void)style;
#endif
}

void skz_text_style_set_font_families(skz_text_style_t* ts, const char* const* families, size_t count) {
#ifdef SKZ_HAS_PARAGRAPH
    std::vector<SkString> vec;
    vec.reserve(count);
    for (size_t i = 0; i < count; ++i) {
        vec.emplace_back(families[i]);
    }
    reinterpret_cast<tl::TextStyle*>(ts)->setFontFamilies(std::move(vec));
#else
    (void)ts; (void)families; (void)count;
#endif
}

void skz_text_style_set_height(skz_text_style_t* ts, float height, bool override_height) {
#ifdef SKZ_HAS_PARAGRAPH
    auto* style = reinterpret_cast<tl::TextStyle*>(ts);
    style->setHeight(height);
    style->setHeightOverride(override_height);
#else
    (void)ts; (void)height; (void)override_height;
#endif
}

void skz_text_style_set_half_leading(skz_text_style_t* ts, bool half_leading) {
#ifdef SKZ_HAS_PARAGRAPH
    reinterpret_cast<tl::TextStyle*>(ts)->setHalfLeading(half_leading);
#else
    (void)ts; (void)half_leading;
#endif
}

void skz_text_style_set_baseline_shift(skz_text_style_t* ts, float shift) {
#ifdef SKZ_HAS_PARAGRAPH
    reinterpret_cast<tl::TextStyle*>(ts)->setBaselineShift(shift);
#else
    (void)ts; (void)shift;
#endif
}

void skz_text_style_set_letter_spacing(skz_text_style_t* ts, float spacing) {
#ifdef SKZ_HAS_PARAGRAPH
    reinterpret_cast<tl::TextStyle*>(ts)->setLetterSpacing(spacing);
#else
    (void)ts; (void)spacing;
#endif
}

void skz_text_style_set_word_spacing(skz_text_style_t* ts, float spacing) {
#ifdef SKZ_HAS_PARAGRAPH
    reinterpret_cast<tl::TextStyle*>(ts)->setWordSpacing(spacing);
#else
    (void)ts; (void)spacing;
#endif
}

void skz_text_style_set_locale(skz_text_style_t* ts, const char* locale) {
#ifdef SKZ_HAS_PARAGRAPH
    reinterpret_cast<tl::TextStyle*>(ts)->setLocale(SkString(locale));
#else
    (void)ts; (void)locale;
#endif
}

void skz_text_style_set_typeface(skz_text_style_t* ts, skz_typeface_t* tf) {
#ifdef SKZ_HAS_PARAGRAPH
    reinterpret_cast<tl::TextStyle*>(ts)->setTypeface(sk_ref_sp(reinterpret_cast<SkTypeface*>(tf)));
#else
    (void)ts; (void)tf;
#endif
}

void skz_text_style_set_decoration(skz_text_style_t* ts, uint32_t decoration_mask, uint32_t color, int style, float thickness_mul) {
#ifdef SKZ_HAS_PARAGRAPH
    auto* s = reinterpret_cast<tl::TextStyle*>(ts);
    s->setDecoration(static_cast<tl::TextDecoration>(decoration_mask));
    s->setDecorationColor(color);
    s->setDecorationStyle(static_cast<tl::TextDecorationStyle>(style));
    s->setDecorationThicknessMultiplier(thickness_mul);
#else
    (void)ts; (void)decoration_mask; (void)color; (void)style; (void)thickness_mul;
#endif
}

void skz_text_style_set_foreground_paint(skz_text_style_t* ts, const skz_paint_t* paint) {
#ifdef SKZ_HAS_PARAGRAPH
    reinterpret_cast<tl::TextStyle*>(ts)->setForegroundPaint(*reinterpret_cast<const SkPaint*>(paint));
#else
    (void)ts; (void)paint;
#endif
}

void skz_text_style_set_background_paint(skz_text_style_t* ts, const skz_paint_t* paint) {
#ifdef SKZ_HAS_PARAGRAPH
    reinterpret_cast<tl::TextStyle*>(ts)->setBackgroundPaint(*reinterpret_cast<const SkPaint*>(paint));
#else
    (void)ts; (void)paint;
#endif
}

void skz_text_style_add_shadow(skz_text_style_t* ts, skz_text_shadow_t shadow) {
#ifdef SKZ_HAS_PARAGRAPH
    reinterpret_cast<tl::TextStyle*>(ts)->addShadow(
        tl::TextShadow(shadow.color, skz::toSk(shadow.offset), shadow.blur_sigma));
#else
    (void)ts; (void)shadow;
#endif
}

void skz_text_style_reset_shadows(skz_text_style_t* ts) {
#ifdef SKZ_HAS_PARAGRAPH
    reinterpret_cast<tl::TextStyle*>(ts)->resetShadows();
#else
    (void)ts;
#endif
}

void skz_text_style_add_font_feature(skz_text_style_t* ts, const char* name, int32_t value) {
#ifdef SKZ_HAS_PARAGRAPH
    reinterpret_cast<tl::TextStyle*>(ts)->addFontFeature(SkString(name), value);
#else
    (void)ts; (void)name; (void)value;
#endif
}

void skz_text_style_reset_font_features(skz_text_style_t* ts) {
#ifdef SKZ_HAS_PARAGRAPH
    reinterpret_cast<tl::TextStyle*>(ts)->resetFontFeatures();
#else
    (void)ts;
#endif
}

skz_paragraph_style_t* skz_paragraph_style_new(void) {
#ifdef SKZ_HAS_PARAGRAPH
    return reinterpret_cast<skz_paragraph_style_t*>(new tl::ParagraphStyle());
#else
    return nullptr;
#endif
}

void skz_paragraph_style_destroy(skz_paragraph_style_t* ps) {
#ifdef SKZ_HAS_PARAGRAPH
    delete reinterpret_cast<tl::ParagraphStyle*>(ps);
#else
    (void)ps;
#endif
}

void skz_paragraph_style_set_text_align(skz_paragraph_style_t* ps, int text_align) {
#ifdef SKZ_HAS_PARAGRAPH
    reinterpret_cast<tl::ParagraphStyle*>(ps)->setTextAlign(static_cast<tl::TextAlign>(text_align));
#else
    (void)ps; (void)text_align;
#endif
}

void skz_paragraph_style_set_text_direction(skz_paragraph_style_t* ps, int dir) {
#ifdef SKZ_HAS_PARAGRAPH
    reinterpret_cast<tl::ParagraphStyle*>(ps)->setTextDirection(static_cast<tl::TextDirection>(dir));
#else
    (void)ps; (void)dir;
#endif
}

void skz_paragraph_style_set_max_lines(skz_paragraph_style_t* ps, size_t max_lines) {
#ifdef SKZ_HAS_PARAGRAPH
    reinterpret_cast<tl::ParagraphStyle*>(ps)->setMaxLines(max_lines);
#else
    (void)ps; (void)max_lines;
#endif
}

void skz_paragraph_style_set_ellipsis(skz_paragraph_style_t* ps, const char* ellipsis_utf8) {
#ifdef SKZ_HAS_PARAGRAPH
    reinterpret_cast<tl::ParagraphStyle*>(ps)->setEllipsis(SkString(ellipsis_utf8));
#else
    (void)ps; (void)ellipsis_utf8;
#endif
}

void skz_paragraph_style_set_height(skz_paragraph_style_t* ps, float height) {
#ifdef SKZ_HAS_PARAGRAPH
    reinterpret_cast<tl::ParagraphStyle*>(ps)->setHeight(height);
#else
    (void)ps; (void)height;
#endif
}

void skz_paragraph_style_set_text_height_behavior(skz_paragraph_style_t* ps, int behavior) {
#ifdef SKZ_HAS_PARAGRAPH
    reinterpret_cast<tl::ParagraphStyle*>(ps)->setTextHeightBehavior(static_cast<tl::TextHeightBehavior>(behavior));
#else
    (void)ps; (void)behavior;
#endif
}

void skz_paragraph_style_set_replace_tab_characters(skz_paragraph_style_t* ps, bool value) {
#ifdef SKZ_HAS_PARAGRAPH
    reinterpret_cast<tl::ParagraphStyle*>(ps)->setReplaceTabCharacters(value);
#else
    (void)ps; (void)value;
#endif
}

void skz_paragraph_style_set_text_style(skz_paragraph_style_t* ps, const skz_text_style_t* ts) {
#ifdef SKZ_HAS_PARAGRAPH
    reinterpret_cast<tl::ParagraphStyle*>(ps)->setTextStyle(*reinterpret_cast<const tl::TextStyle*>(ts));
#else
    (void)ps; (void)ts;
#endif
}

void skz_paragraph_style_set_strut_style(skz_paragraph_style_t* ps, const skz_strut_style_t* strut) {
#ifdef SKZ_HAS_PARAGRAPH
    tl::StrutStyle ss;
    if (strut->families && strut->family_count > 0) {
        std::vector<SkString> fams;
        fams.reserve(strut->family_count);
        for (size_t i = 0; i < strut->family_count; ++i) {
            fams.emplace_back(strut->families[i]);
        }
        ss.setFontFamilies(std::move(fams));
    }
    ss.setFontStyle(SkFontStyle(strut->font_style.weight, strut->font_style.width, static_cast<SkFontStyle::Slant>(strut->font_style.slant)));
    ss.setFontSize(strut->font_size);
    ss.setHeight(strut->height);
    ss.setLeading(strut->leading);
    ss.setStrutEnabled(strut->enabled);
    ss.setForceStrutHeight(strut->force_height);
    ss.setHeightOverride(strut->height_override);
    ss.setHalfLeading(strut->half_leading);
    reinterpret_cast<tl::ParagraphStyle*>(ps)->setStrutStyle(std::move(ss));
#else
    (void)ps; (void)strut;
#endif
}

skz_paragraph_builder_t* skz_paragraph_builder_new(const skz_paragraph_style_t* ps, skz_font_collection_t* fc) {
#ifdef SKZ_HAS_PARAGRAPH
    auto unicode = SkUnicodes::ICU::Make();
    if (!unicode) return nullptr;
    auto builder = tl::ParagraphBuilder::make(
        *reinterpret_cast<const tl::ParagraphStyle*>(ps),
        sk_ref_sp(reinterpret_cast<tl::FontCollection*>(fc)),
        std::move(unicode));
    return reinterpret_cast<skz_paragraph_builder_t*>(builder.release());
#else
    (void)ps; (void)fc;
    return nullptr;
#endif
}

void skz_paragraph_builder_destroy(skz_paragraph_builder_t* pb) {
#ifdef SKZ_HAS_PARAGRAPH
    delete reinterpret_cast<tl::ParagraphBuilder*>(pb);
#else
    (void)pb;
#endif
}

void skz_paragraph_builder_push_style(skz_paragraph_builder_t* pb, const skz_text_style_t* ts) {
#ifdef SKZ_HAS_PARAGRAPH
    reinterpret_cast<tl::ParagraphBuilder*>(pb)->pushStyle(*reinterpret_cast<const tl::TextStyle*>(ts));
#else
    (void)pb; (void)ts;
#endif
}

void skz_paragraph_builder_pop(skz_paragraph_builder_t* pb) {
#ifdef SKZ_HAS_PARAGRAPH
    reinterpret_cast<tl::ParagraphBuilder*>(pb)->pop();
#else
    (void)pb;
#endif
}

void skz_paragraph_builder_add_text(skz_paragraph_builder_t* pb, const uint8_t* utf8, size_t len) {
#ifdef SKZ_HAS_PARAGRAPH
    reinterpret_cast<tl::ParagraphBuilder*>(pb)->addText(reinterpret_cast<const char*>(utf8), len);
#else
    (void)pb; (void)utf8; (void)len;
#endif
}

void skz_paragraph_builder_add_placeholder(skz_paragraph_builder_t* pb, const skz_placeholder_style_t* ph) {
#ifdef SKZ_HAS_PARAGRAPH
    tl::PlaceholderStyle style(
        ph->width,
        ph->height,
        static_cast<tl::PlaceholderAlignment>(ph->alignment),
        static_cast<tl::TextBaseline>(ph->baseline),
        ph->baseline_offset);
    reinterpret_cast<tl::ParagraphBuilder*>(pb)->addPlaceholder(style);
#else
    (void)pb; (void)ph;
#endif
}

void skz_paragraph_builder_reset(skz_paragraph_builder_t* pb) {
#ifdef SKZ_HAS_PARAGRAPH
    reinterpret_cast<tl::ParagraphBuilder*>(pb)->Reset();
#else
    (void)pb;
#endif
}

skz_paragraph_t* skz_paragraph_builder_build(skz_paragraph_builder_t* pb) {
#ifdef SKZ_HAS_PARAGRAPH
    return reinterpret_cast<skz_paragraph_t*>(
        reinterpret_cast<tl::ParagraphBuilder*>(pb)->Build().release());
#else
    (void)pb;
    return nullptr;
#endif
}

void skz_paragraph_destroy(skz_paragraph_t* p) {
#ifdef SKZ_HAS_PARAGRAPH
    delete reinterpret_cast<tl::Paragraph*>(p);
#else
    (void)p;
#endif
}

void skz_paragraph_layout(skz_paragraph_t* p, float width) {
#ifdef SKZ_HAS_PARAGRAPH
    reinterpret_cast<tl::Paragraph*>(p)->layout(width);
#else
    (void)p; (void)width;
#endif
}

void skz_paragraph_paint(skz_paragraph_t* p, skz_canvas_t* canvas, float x, float y) {
#ifdef SKZ_HAS_PARAGRAPH
    reinterpret_cast<tl::Paragraph*>(p)->paint(reinterpret_cast<SkCanvas*>(canvas), x, y);
#else
    (void)p; (void)canvas; (void)x; (void)y;
#endif
}

float skz_paragraph_get_max_width(skz_paragraph_t* p) {
#ifdef SKZ_HAS_PARAGRAPH
    return reinterpret_cast<tl::Paragraph*>(p)->getMaxWidth();
#else
    (void)p; return 0;
#endif
}

float skz_paragraph_get_height(skz_paragraph_t* p) {
#ifdef SKZ_HAS_PARAGRAPH
    return reinterpret_cast<tl::Paragraph*>(p)->getHeight();
#else
    (void)p; return 0;
#endif
}

float skz_paragraph_get_min_intrinsic_width(skz_paragraph_t* p) {
#ifdef SKZ_HAS_PARAGRAPH
    return reinterpret_cast<tl::Paragraph*>(p)->getMinIntrinsicWidth();
#else
    (void)p; return 0;
#endif
}

float skz_paragraph_get_max_intrinsic_width(skz_paragraph_t* p) {
#ifdef SKZ_HAS_PARAGRAPH
    return reinterpret_cast<tl::Paragraph*>(p)->getMaxIntrinsicWidth();
#else
    (void)p; return 0;
#endif
}

float skz_paragraph_get_alphabetic_baseline(skz_paragraph_t* p) {
#ifdef SKZ_HAS_PARAGRAPH
    return reinterpret_cast<tl::Paragraph*>(p)->getAlphabeticBaseline();
#else
    (void)p; return 0;
#endif
}

float skz_paragraph_get_ideographic_baseline(skz_paragraph_t* p) {
#ifdef SKZ_HAS_PARAGRAPH
    return reinterpret_cast<tl::Paragraph*>(p)->getIdeographicBaseline();
#else
    (void)p; return 0;
#endif
}

float skz_paragraph_get_longest_line(skz_paragraph_t* p) {
#ifdef SKZ_HAS_PARAGRAPH
    return reinterpret_cast<tl::Paragraph*>(p)->getLongestLine();
#else
    (void)p; return 0;
#endif
}

bool skz_paragraph_did_exceed_max_lines(skz_paragraph_t* p) {
#ifdef SKZ_HAS_PARAGRAPH
    return reinterpret_cast<tl::Paragraph*>(p)->didExceedMaxLines();
#else
    (void)p; return false;
#endif
}

size_t skz_paragraph_line_number(skz_paragraph_t* p) {
#ifdef SKZ_HAS_PARAGRAPH
    return reinterpret_cast<tl::Paragraph*>(p)->lineNumber();
#else
    (void)p; return 0;
#endif
}

int32_t skz_paragraph_unresolved_glyphs(skz_paragraph_t* p) {
#ifdef SKZ_HAS_PARAGRAPH
    return reinterpret_cast<tl::Paragraph*>(p)->unresolvedGlyphs();
#else
    (void)p; return -1;
#endif
}

void skz_paragraph_mark_dirty(skz_paragraph_t* p) {
#ifdef SKZ_HAS_PARAGRAPH
    reinterpret_cast<tl::Paragraph*>(p)->markDirty();
#else
    (void)p;
#endif
}

void skz_paragraph_update_text_align(skz_paragraph_t* p, int text_align) {
#ifdef SKZ_HAS_PARAGRAPH
    reinterpret_cast<tl::Paragraph*>(p)->updateTextAlign(static_cast<tl::TextAlign>(text_align));
#else
    (void)p; (void)text_align;
#endif
}

void skz_paragraph_update_font_size(skz_paragraph_t* p, size_t from, size_t to, float font_size) {
#ifdef SKZ_HAS_PARAGRAPH
    reinterpret_cast<tl::Paragraph*>(p)->updateFontSize(from, to, font_size);
#else
    (void)p; (void)from; (void)to; (void)font_size;
#endif
}

void skz_paragraph_update_foreground_paint(skz_paragraph_t* p, size_t from, size_t to, const skz_paint_t* paint) {
#ifdef SKZ_HAS_PARAGRAPH
    reinterpret_cast<tl::Paragraph*>(p)->updateForegroundPaint(from, to, *reinterpret_cast<const SkPaint*>(paint));
#else
    (void)p; (void)from; (void)to; (void)paint;
#endif
}

void skz_paragraph_update_background_paint(skz_paragraph_t* p, size_t from, size_t to, const skz_paint_t* paint) {
#ifdef SKZ_HAS_PARAGRAPH
    reinterpret_cast<tl::Paragraph*>(p)->updateBackgroundPaint(from, to, *reinterpret_cast<const SkPaint*>(paint));
#else
    (void)p; (void)from; (void)to; (void)paint;
#endif
}

skz_position_with_affinity_t skz_paragraph_get_glyph_position_at_coordinate(skz_paragraph_t* p, float dx, float dy) {
#ifdef SKZ_HAS_PARAGRAPH
    auto r = reinterpret_cast<tl::Paragraph*>(p)->getGlyphPositionAtCoordinate(dx, dy);
    return { r.position, static_cast<int>(r.affinity) };
#else
    (void)p; (void)dx; (void)dy;
    return { 0, 0 };
#endif
}

skz_text_range_t skz_paragraph_get_word_boundary(skz_paragraph_t* p, uint32_t offset) {
#ifdef SKZ_HAS_PARAGRAPH
    auto r = reinterpret_cast<tl::Paragraph*>(p)->getWordBoundary(offset);
    return { r.start, r.end };
#else
    (void)p; (void)offset;
    return { 0, 0 };
#endif
}

size_t skz_paragraph_get_rects_for_range(skz_paragraph_t* p, uint32_t start, uint32_t end, int height_style, int width_style, skz_text_box_t* out_boxes, size_t capacity) {
#ifdef SKZ_HAS_PARAGRAPH
    auto boxes = reinterpret_cast<tl::Paragraph*>(p)->getRectsForRange(
        start, end,
        static_cast<tl::RectHeightStyle>(height_style),
        static_cast<tl::RectWidthStyle>(width_style));
    if (out_boxes && capacity > 0) {
        const size_t n = std::min(boxes.size(), capacity);
        for (size_t i = 0; i < n; ++i) {
            out_boxes[i] = { skz::fromSk(boxes[i].rect), static_cast<int>(boxes[i].direction) };
        }
    }
    return boxes.size();
#else
    (void)p; (void)start; (void)end; (void)height_style; (void)width_style; (void)out_boxes; (void)capacity;
    return 0;
#endif
}

size_t skz_paragraph_get_rects_for_placeholders(skz_paragraph_t* p, skz_text_box_t* out_boxes, size_t capacity) {
#ifdef SKZ_HAS_PARAGRAPH
    auto boxes = reinterpret_cast<tl::Paragraph*>(p)->getRectsForPlaceholders();
    if (out_boxes && capacity > 0) {
        const size_t n = std::min(boxes.size(), capacity);
        for (size_t i = 0; i < n; ++i) {
            out_boxes[i] = { skz::fromSk(boxes[i].rect), static_cast<int>(boxes[i].direction) };
        }
    }
    return boxes.size();
#else
    (void)p; (void)out_boxes; (void)capacity;
    return 0;
#endif
}

size_t skz_paragraph_get_line_metrics(skz_paragraph_t* p, skz_line_metrics_t* out_metrics, size_t capacity) {
#ifdef SKZ_HAS_PARAGRAPH
    std::vector<tl::LineMetrics> vec;
    reinterpret_cast<tl::Paragraph*>(p)->getLineMetrics(vec);
    if (out_metrics && capacity > 0) {
        const size_t n = std::min(vec.size(), capacity);
        for (size_t i = 0; i < n; ++i) {
            out_metrics[i] = from_line_metrics(vec[i]);
        }
    }
    return vec.size();
#else
    (void)p; (void)out_metrics; (void)capacity;
    return 0;
#endif
}

bool skz_paragraph_get_line_metrics_at(const skz_paragraph_t* p, int32_t line_number, skz_line_metrics_t* out_metrics) {
#ifdef SKZ_HAS_PARAGRAPH
    tl::LineMetrics lm;
    if (!reinterpret_cast<const tl::Paragraph*>(p)->getLineMetricsAt(line_number, &lm)) {
        return false;
    }
    if (out_metrics) *out_metrics = from_line_metrics(lm);
    return true;
#else
    (void)p; (void)line_number; (void)out_metrics;
    return false;
#endif
}

int32_t skz_paragraph_get_line_number_at(const skz_paragraph_t* p, size_t utf8_index) {
#ifdef SKZ_HAS_PARAGRAPH
    return reinterpret_cast<const tl::Paragraph*>(p)->getLineNumberAt(utf8_index);
#else
    (void)p; (void)utf8_index;
    return -1;
#endif
}

skz_path_t* skz_paragraph_get_line_path(skz_paragraph_t* p, int32_t line_number, int32_t* out_unconvertible_count) {
#ifdef SKZ_HAS_PARAGRAPH
    SkPath path;
    int missing = reinterpret_cast<tl::Paragraph*>(p)->getPath(line_number, &path);
    if (out_unconvertible_count) *out_unconvertible_count = missing;
    return reinterpret_cast<skz_path_t*>(new SkPath(std::move(path)));
#else
    (void)p; (void)line_number;
    if (out_unconvertible_count) *out_unconvertible_count = 0;
    return nullptr;
#endif
}

skz_text_range_t skz_paragraph_get_actual_text_range(const skz_paragraph_t* p, int32_t line_number, bool include_spaces) {
#ifdef SKZ_HAS_PARAGRAPH
    auto r = reinterpret_cast<const tl::Paragraph*>(p)->getActualTextRange(line_number, include_spaces);
    return { r.start, r.end };
#else
    (void)p; (void)line_number; (void)include_spaces;
    return { 0, 0 };
#endif
}

bool skz_paragraph_get_glyph_cluster_at(skz_paragraph_t* p, size_t utf8_index, skz_glyph_cluster_info_t* out_info) {
#ifdef SKZ_HAS_PARAGRAPH
    tl::Paragraph::GlyphClusterInfo info;
    if (!reinterpret_cast<tl::Paragraph*>(p)->getGlyphClusterAt(utf8_index, &info)) return false;
    if (out_info) {
        *out_info = {
            skz::fromSk(info.fBounds),
            { info.fClusterTextRange.start, info.fClusterTextRange.end },
            static_cast<int>(info.fGlyphClusterPosition),
        };
    }
    return true;
#else
    (void)p; (void)utf8_index; (void)out_info;
    return false;
#endif
}

bool skz_paragraph_get_closest_glyph_cluster_at(skz_paragraph_t* p, float dx, float dy, skz_glyph_cluster_info_t* out_info) {
#ifdef SKZ_HAS_PARAGRAPH
    tl::Paragraph::GlyphClusterInfo info;
    if (!reinterpret_cast<tl::Paragraph*>(p)->getClosestGlyphClusterAt(dx, dy, &info)) return false;
    if (out_info) {
        *out_info = {
            skz::fromSk(info.fBounds),
            { info.fClusterTextRange.start, info.fClusterTextRange.end },
            static_cast<int>(info.fGlyphClusterPosition),
        };
    }
    return true;
#else
    (void)p; (void)dx; (void)dy; (void)out_info;
    return false;
#endif
}

void skz_paragraph_visit(skz_paragraph_t* p, void* ctx, skz_paragraph_visitor_fn cb) {
#ifdef SKZ_HAS_PARAGRAPH
    if (!cb) return;
    reinterpret_cast<tl::Paragraph*>(p)->visit([ctx, cb](int line_number, const tl::Paragraph::VisitorInfo* info) {
        if (!info) {
            cb(ctx, line_number, nullptr);
            return;
        }
        skz_paragraph_visitor_info_t out{
            skz::fromSk(info->origin),
            info->advanceX,
            info->count,
            info->glyphs,
            reinterpret_cast<const skz_point_t*>(info->positions),
            info->utf8Starts,
            info->flags,
        };
        cb(ctx, line_number, &out);
    });
#else
    (void)p; (void)ctx; (void)cb;
#endif
}

}  // extern "C"
