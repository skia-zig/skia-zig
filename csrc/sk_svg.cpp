#include "sk_internal.h"

#ifdef SKZ_HAS_SVG
#include "include/core/SkCanvas.h"
#include "include/core/SkData.h"
#include "include/core/SkFontMgr.h"
#include "include/core/SkStream.h"
#include "include/svg/SkSVGCanvas.h"
#ifdef SKZ_HAS_CODECS
#include "include/encode/SkPngEncoder.h"
#endif
#include "modules/skresources/include/SkResources.h"
#include "modules/skshaper/include/SkShaper_factory.h"
#ifdef SKZ_HAS_PARAGRAPH
#include "modules/skshaper/include/SkShaper_harfbuzz.h"
#include "modules/skshaper/include/SkShaper_skunicode.h"
#include "modules/skunicode/include/SkUnicode_icu.h"
#endif
#include "modules/svg/include/SkSVGDOM.h"
#include "modules/svg/include/SkSVGRenderContext.h"
#include "modules/svg/include/SkSVGSVG.h"

#include <string>
#include <unordered_map>

namespace {
class SkzMemoryResourceProvider final : public skresources::ResourceProvider {
public:
    void add(const char* name, sk_sp<SkData> data) {
        if (name && data) fEntries[std::string(name)] = std::move(data);
    }

    sk_sp<SkData> load(const char resource_path[], const char resource_name[]) const override {
        if (resource_name) {
            auto it = fEntries.find(resource_name);
            if (it != fEntries.end()) return it->second;
            if (resource_path && resource_path[0] != '\0') {
                std::string full = std::string(resource_path) + "/" + resource_name;
                auto it2 = fEntries.find(full);
                if (it2 != fEntries.end()) return it2->second;
            }
        }
        return nullptr;
    }

    sk_sp<skresources::ImageAsset> loadImageAsset(const char resource_path[], const char resource_name[], const char resource_id[]) const override {
        auto data = this->load(resource_path, resource_name);
        if (!data && resource_id) data = this->load(resource_path, resource_id);
        if (!data) return nullptr;
        return skresources::MultiFrameImageAsset::Make(std::move(data));
    }

private:
    std::unordered_map<std::string, sk_sp<SkData>> fEntries;
};

#ifdef SKZ_HAS_PARAGRAPH
class SkzHarfbuzzShaperFactory final : public SkShapers::Factory {
public:
    explicit SkzHarfbuzzShaperFactory(sk_sp<SkUnicode> unicode) : fUnicode(std::move(unicode)) {}

    std::unique_ptr<SkShaper> makeShaper(sk_sp<SkFontMgr> fallback) override {
        return SkShapers::HB::ShaperDrivenWrapper(fUnicode, std::move(fallback));
    }

    std::unique_ptr<SkShaper::BiDiRunIterator> makeBidiRunIterator(const char* utf8, size_t utf8Bytes, uint8_t bidiLevel) override {
        return SkShapers::unicode::BidiRunIterator(fUnicode, utf8, utf8Bytes, bidiLevel);
    }

    std::unique_ptr<SkShaper::ScriptRunIterator> makeScriptRunIterator(const char* utf8, size_t utf8Bytes, SkFourByteTag script) override {
        return SkShapers::HB::ScriptRunIterator(utf8, utf8Bytes, script);
    }

    SkUnicode* getUnicode() override { return fUnicode.get(); }

private:
    sk_sp<SkUnicode> fUnicode;
};
#endif

sk_sp<SkShapers::Factory> make_best_shaping_factory() {
#ifdef SKZ_HAS_PARAGRAPH
    if (auto uc = SkUnicodes::ICU::Make()) {
        return sk_make_sp<SkzHarfbuzzShaperFactory>(std::move(uc));
    }
#endif
    return SkShapers::Primitive::Factory();
}
}  // namespace
#endif

extern "C" {

skz_resource_provider_t* skz_resource_provider_make_file(const char* base_dir, bool predecode) {
#ifdef SKZ_HAS_SVG
    return reinterpret_cast<skz_resource_provider_t*>(
        skresources::FileResourceProvider::Make(
            SkString(base_dir ? base_dir : ""),
            predecode ? skresources::ImageDecodeStrategy::kPreDecode
                      : skresources::ImageDecodeStrategy::kLazyDecode).release());
#else
    (void)base_dir; (void)predecode; return nullptr;
#endif
}

skz_resource_provider_t* skz_resource_provider_make_data_uri(skz_resource_provider_t* inner, bool predecode, skz_font_mgr_t* font_mgr) {
#ifdef SKZ_HAS_SVG
    return reinterpret_cast<skz_resource_provider_t*>(
        skresources::DataURIResourceProviderProxy::Make(
            sk_ref_sp(reinterpret_cast<skresources::ResourceProvider*>(inner)),
            predecode ? skresources::ImageDecodeStrategy::kPreDecode
                      : skresources::ImageDecodeStrategy::kLazyDecode,
            sk_ref_sp(reinterpret_cast<const SkFontMgr*>(font_mgr))).release());
#else
    (void)inner; (void)predecode; (void)font_mgr; return nullptr;
#endif
}

skz_resource_provider_t* skz_resource_provider_make_caching(skz_resource_provider_t* inner) {
#ifdef SKZ_HAS_SVG
    return reinterpret_cast<skz_resource_provider_t*>(
        skresources::CachingResourceProvider::Make(
            sk_ref_sp(reinterpret_cast<skresources::ResourceProvider*>(inner))).release());
#else
    (void)inner; return nullptr;
#endif
}

skz_resource_provider_t* skz_resource_provider_make_memory(void) {
#ifdef SKZ_HAS_SVG
    return reinterpret_cast<skz_resource_provider_t*>(sk_make_sp<SkzMemoryResourceProvider>().release());
#else
    return nullptr;
#endif
}

void skz_resource_provider_memory_add(skz_resource_provider_t* rp, const char* name, skz_data_t* data) {
#ifdef SKZ_HAS_SVG
    reinterpret_cast<SkzMemoryResourceProvider*>(rp)->add(name, sk_ref_sp(reinterpret_cast<SkData*>(data)));
#else
    (void)rp; (void)name; (void)data;
#endif
}

void skz_resource_provider_ref(skz_resource_provider_t* rp) {
#ifdef SKZ_HAS_SVG
    reinterpret_cast<skresources::ResourceProvider*>(rp)->ref();
#else
    (void)rp;
#endif
}

void skz_resource_provider_unref(skz_resource_provider_t* rp) {
#ifdef SKZ_HAS_SVG
    reinterpret_cast<skresources::ResourceProvider*>(rp)->unref();
#else
    (void)rp;
#endif
}

skz_svg_dom_t* skz_svg_dom_make_from_bytes(const uint8_t* xml, size_t len, skz_font_mgr_t* font_mgr) {
    return skz_svg_dom_make_from_bytes_with_resources(xml, len, font_mgr, nullptr);
}

skz_svg_dom_t* skz_svg_dom_make_from_bytes_with_resources(const uint8_t* xml, size_t len, skz_font_mgr_t* font_mgr, skz_resource_provider_t* rp) {
#ifdef SKZ_HAS_SVG
    SkSVGDOM::Builder builder;
    if (font_mgr) {
        builder.setFontManager(sk_ref_sp(reinterpret_cast<SkFontMgr*>(font_mgr)));
    }
    if (rp) {
        builder.setResourceProvider(sk_ref_sp(reinterpret_cast<skresources::ResourceProvider*>(rp)));
    }
    builder.setTextShapingFactory(make_best_shaping_factory());
    SkMemoryStream stream(xml, len, /*copyData=*/false);
    return reinterpret_cast<skz_svg_dom_t*>(builder.make(stream).release());
#else
    (void)xml; (void)len; (void)font_mgr; (void)rp;
    return nullptr;
#endif
}

void skz_svg_dom_set_container_size(skz_svg_dom_t* dom, float width, float height) {
#ifdef SKZ_HAS_SVG
    reinterpret_cast<SkSVGDOM*>(dom)->setContainerSize({width, height});
#else
    (void)dom; (void)width; (void)height;
#endif
}

skz_size_t skz_svg_dom_get_container_size(const skz_svg_dom_t* dom) {
#ifdef SKZ_HAS_SVG
    return skz::fromSk(reinterpret_cast<const SkSVGDOM*>(dom)->containerSize());
#else
    (void)dom; return {0, 0};
#endif
}

skz_size_t skz_svg_dom_intrinsic_size(const skz_svg_dom_t* dom, skz_size_t viewport, float dpi) {
#ifdef SKZ_HAS_SVG
    const auto* root = reinterpret_cast<const SkSVGDOM*>(dom)->getRoot();
    if (!root) return {0, 0};
    SkSVGLengthContext lctx(skz::toSk(viewport), dpi);
    return skz::fromSk(root->intrinsicSize(lctx));
#else
    (void)dom; (void)viewport; (void)dpi; return {0, 0};
#endif
}

bool skz_svg_dom_has_node_by_id(skz_svg_dom_t* dom, const char* id) {
#ifdef SKZ_HAS_SVG
    return reinterpret_cast<SkSVGDOM*>(dom)->findNodeById(id) != nullptr;
#else
    (void)dom; (void)id; return false;
#endif
}

void skz_svg_dom_render(const skz_svg_dom_t* dom, skz_canvas_t* canvas) {
#ifdef SKZ_HAS_SVG
    reinterpret_cast<const SkSVGDOM*>(dom)->render(reinterpret_cast<SkCanvas*>(canvas));
#else
    (void)dom; (void)canvas;
#endif
}

void skz_svg_dom_render_node(const skz_svg_dom_t* dom, skz_canvas_t* canvas, const char* id) {
#ifdef SKZ_HAS_SVG
    SkSVGPresentationContext pctx;
    reinterpret_cast<const SkSVGDOM*>(dom)->renderNode(reinterpret_cast<SkCanvas*>(canvas), pctx, id);
#else
    (void)dom; (void)canvas; (void)id;
#endif
}

void skz_svg_dom_ref(skz_svg_dom_t* dom) {
#ifdef SKZ_HAS_SVG
    reinterpret_cast<SkSVGDOM*>(dom)->ref();
#else
    (void)dom;
#endif
}

void skz_svg_dom_unref(skz_svg_dom_t* dom) {
#ifdef SKZ_HAS_SVG
    reinterpret_cast<SkSVGDOM*>(dom)->unref();
#else
    (void)dom;
#endif
}

skz_svg_canvas_t* skz_svg_canvas_make(skz_rect_t bounds, skz_dynamic_wstream_t* wstream, uint32_t flags) {
#ifdef SKZ_HAS_SVG
    SkSVGCanvas::Options opts;
    opts.flags = static_cast<SkSVGCanvas::Flags>(flags);
#ifdef SKZ_HAS_CODECS
    opts.pngEncoder = [](SkWStream* dst, const SkPixmap& src) -> bool {
        return SkPngEncoder::Encode(dst, src, SkPngEncoder::Options{});
    };
#endif
    return reinterpret_cast<skz_svg_canvas_t*>(
        SkSVGCanvas::Make(
            skz::toSk(bounds),
            reinterpret_cast<SkDynamicMemoryWStream*>(wstream),
            opts).release());
#else
    (void)bounds; (void)wstream; (void)flags;
    return nullptr;
#endif
}

skz_canvas_t* skz_svg_canvas_as_canvas(skz_svg_canvas_t* svg_canvas) {
    return reinterpret_cast<skz_canvas_t*>(svg_canvas);
}

void skz_svg_canvas_destroy(skz_svg_canvas_t* svg_canvas) {
#ifdef SKZ_HAS_SVG
    delete reinterpret_cast<SkCanvas*>(svg_canvas);
#else
    (void)svg_canvas;
#endif
}

}  // extern "C"
