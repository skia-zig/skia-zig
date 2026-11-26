#include "sk_internal.h"

#ifdef SKZ_HAS_PDF
#include "include/core/SkCanvas.h"
#include "include/core/SkDocument.h"
#include "include/core/SkStream.h"
#include "include/docs/SkPDFDocument.h"
#ifdef SKZ_HAS_CODECS
#include "include/docs/SkPDFJpegHelpers.h"
#endif

static_assert(sizeof(skz_pdf_date_time_t) == sizeof(SkPDF::DateTime));
static_assert(offsetof(skz_pdf_date_time_t, time_zone_minutes) == offsetof(SkPDF::DateTime, fTimeZoneMinutes));
static_assert(offsetof(skz_pdf_date_time_t, year) == offsetof(SkPDF::DateTime, fYear));
static_assert(offsetof(skz_pdf_date_time_t, second) == offsetof(SkPDF::DateTime, fSecond));
#endif

extern "C" {

skz_pdf_structure_element_t* skz_pdf_structure_element_new(const char* type_string, int32_t node_id) {
#ifdef SKZ_HAS_PDF
    auto node = new SkPDF::StructureElementNode();
    if (type_string) node->fTypeString = type_string;
    node->fNodeId = node_id;
    return reinterpret_cast<skz_pdf_structure_element_t*>(node);
#else
    (void)type_string; (void)node_id;
    return nullptr;
#endif
}

void skz_pdf_structure_element_destroy(skz_pdf_structure_element_t* node) {
#ifdef SKZ_HAS_PDF
    delete reinterpret_cast<SkPDF::StructureElementNode*>(node);
#else
    (void)node;
#endif
}

void skz_pdf_structure_element_set_alt(skz_pdf_structure_element_t* node, const char* alt) {
#ifdef SKZ_HAS_PDF
    reinterpret_cast<SkPDF::StructureElementNode*>(node)->fAlt = alt ? alt : "";
#else
    (void)node; (void)alt;
#endif
}

void skz_pdf_structure_element_set_lang(skz_pdf_structure_element_t* node, const char* lang) {
#ifdef SKZ_HAS_PDF
    reinterpret_cast<SkPDF::StructureElementNode*>(node)->fLang = lang ? lang : "";
#else
    (void)node; (void)lang;
#endif
}

void skz_pdf_structure_element_append_child(skz_pdf_structure_element_t* parent, skz_pdf_structure_element_t* child) {
#ifdef SKZ_HAS_PDF
    if (!child) return;
    reinterpret_cast<SkPDF::StructureElementNode*>(parent)->fChildVector.emplace_back(
        reinterpret_cast<SkPDF::StructureElementNode*>(child));
#else
    (void)parent; (void)child;
#endif
}

void skz_pdf_structure_element_attr_int(skz_pdf_structure_element_t* node, const char* owner, const char* name, int32_t value) {
#ifdef SKZ_HAS_PDF
    reinterpret_cast<SkPDF::StructureElementNode*>(node)->fAttributes.appendInt(owner, name, value);
#else
    (void)node; (void)owner; (void)name; (void)value;
#endif
}

void skz_pdf_structure_element_attr_float(skz_pdf_structure_element_t* node, const char* owner, const char* name, float value) {
#ifdef SKZ_HAS_PDF
    reinterpret_cast<SkPDF::StructureElementNode*>(node)->fAttributes.appendFloat(owner, name, value);
#else
    (void)node; (void)owner; (void)name; (void)value;
#endif
}

void skz_pdf_structure_element_attr_name(skz_pdf_structure_element_t* node, const char* owner, const char* name, const char* value) {
#ifdef SKZ_HAS_PDF
    reinterpret_cast<SkPDF::StructureElementNode*>(node)->fAttributes.appendName(owner, name, value);
#else
    (void)node; (void)owner; (void)name; (void)value;
#endif
}

void skz_pdf_structure_element_attr_text(skz_pdf_structure_element_t* node, const char* owner, const char* name, const char* value) {
#ifdef SKZ_HAS_PDF
    reinterpret_cast<SkPDF::StructureElementNode*>(node)->fAttributes.appendTextString(owner, name, SkString(value));
#else
    (void)node; (void)owner; (void)name; (void)value;
#endif
}

void skz_pdf_structure_element_attr_float_array(skz_pdf_structure_element_t* node, const char* owner, const char* name, const float* values, size_t count) {
#ifdef SKZ_HAS_PDF
    reinterpret_cast<SkPDF::StructureElementNode*>(node)->fAttributes.appendFloatArray(owner, name, {values, count});
#else
    (void)node; (void)owner; (void)name; (void)values; (void)count;
#endif
}

void skz_pdf_structure_element_attr_node_id_array(skz_pdf_structure_element_t* node, const char* owner, const char* name, const int32_t* ids, size_t count) {
#ifdef SKZ_HAS_PDF
    reinterpret_cast<SkPDF::StructureElementNode*>(node)->fAttributes.appendNodeIdArray(owner, name, {ids, count});
#else
    (void)node; (void)owner; (void)name; (void)ids; (void)count;
#endif
}

skz_document_t* skz_pdf_make_document(skz_dynamic_wstream_t* wstream, const skz_pdf_metadata_t* metadata) {
#ifdef SKZ_HAS_PDF
    SkPDF::Metadata meta;
#ifdef SKZ_HAS_CODECS
    meta.jpegDecoder = SkPDF::JPEG::Decode;
    meta.jpegEncoder = SkPDF::JPEG::Encode;
#endif
    if (metadata) {
        if (metadata->title) meta.fTitle = metadata->title;
        if (metadata->author) meta.fAuthor = metadata->author;
        if (metadata->subject) meta.fSubject = metadata->subject;
        if (metadata->keywords) meta.fKeywords = metadata->keywords;
        if (metadata->creator) meta.fCreator = metadata->creator;
        if (metadata->producer) meta.fProducer = metadata->producer;
        if (metadata->lang) meta.fLang = metadata->lang;
        meta.fCreation = {
            metadata->creation.time_zone_minutes,
            metadata->creation.year,
            metadata->creation.month,
            metadata->creation.day_of_week,
            metadata->creation.day,
            metadata->creation.hour,
            metadata->creation.minute,
            metadata->creation.second,
        };
        meta.fModified = {
            metadata->modified.time_zone_minutes,
            metadata->modified.year,
            metadata->modified.month,
            metadata->modified.day_of_week,
            metadata->modified.day,
            metadata->modified.hour,
            metadata->modified.minute,
            metadata->modified.second,
        };
        meta.fRasterDPI = metadata->raster_dpi;
        meta.fPDFA = metadata->pdfa;
        meta.fEncodingQuality = metadata->encoding_quality;
        meta.fCompressionLevel = static_cast<SkPDF::Metadata::CompressionLevel>(metadata->compression_level);
        meta.fStructureElementTreeRoot = reinterpret_cast<SkPDF::StructureElementNode*>(metadata->structure_tree_root);
        meta.fOutline = static_cast<SkPDF::Metadata::Outline>(metadata->outline);
    }
    return reinterpret_cast<skz_document_t*>(
        SkPDF::MakeDocument(reinterpret_cast<SkDynamicMemoryWStream*>(wstream), meta).release());
#else
    (void)wstream; (void)metadata;
    return nullptr;
#endif
}

void skz_pdf_set_node_id(skz_canvas_t* canvas, int32_t node_id) {
#ifdef SKZ_HAS_PDF
    SkPDF::SetNodeId(reinterpret_cast<SkCanvas*>(canvas), node_id);
#else
    (void)canvas; (void)node_id;
#endif
}

skz_canvas_t* skz_document_begin_page(skz_document_t* doc, float width, float height, const skz_rect_t* content) {
#ifdef SKZ_HAS_PDF
    SkRect r;
    const SkRect* r_ptr = content ? (r = skz::toSk(*content), &r) : nullptr;
    return reinterpret_cast<skz_canvas_t*>(
        reinterpret_cast<SkDocument*>(doc)->beginPage(width, height, r_ptr));
#else
    (void)doc; (void)width; (void)height; (void)content;
    return nullptr;
#endif
}

void skz_document_end_page(skz_document_t* doc) {
#ifdef SKZ_HAS_PDF
    reinterpret_cast<SkDocument*>(doc)->endPage();
#else
    (void)doc;
#endif
}

void skz_document_close(skz_document_t* doc) {
#ifdef SKZ_HAS_PDF
    reinterpret_cast<SkDocument*>(doc)->close();
#else
    (void)doc;
#endif
}

void skz_document_abort(skz_document_t* doc) {
#ifdef SKZ_HAS_PDF
    reinterpret_cast<SkDocument*>(doc)->abort();
#else
    (void)doc;
#endif
}

void skz_document_unref(skz_document_t* doc) {
#ifdef SKZ_HAS_PDF
    reinterpret_cast<SkDocument*>(doc)->unref();
#else
    (void)doc;
#endif
}

}  // extern "C"
