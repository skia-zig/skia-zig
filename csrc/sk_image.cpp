#include "sk_internal.h"

#include "include/codec/SkBmpDecoder.h"
#include "include/codec/SkCodec.h"
#include "include/codec/SkGifDecoder.h"
#include "include/codec/SkIcoDecoder.h"
#include "include/codec/SkJpegDecoder.h"
#include "include/codec/SkPngDecoder.h"
#include "include/codec/SkWebpDecoder.h"
#include "include/core/SkBitmap.h"
#include "include/core/SkData.h"
#include "include/core/SkImage.h"
#include "include/core/SkPixmap.h"
#include "include/core/SkShader.h"
#include "include/core/SkStream.h"
#include "include/encode/SkJpegEncoder.h"
#include "include/encode/SkPngEncoder.h"
#include "include/encode/SkWebpEncoder.h"
#include "include/gpu/ganesh/GrDirectContext.h"

#include <mutex>
#include <vector>

namespace {

void ensure_codecs_registered() {
    static std::once_flag once;
    std::call_once(once, []() {
#ifdef SKZ_HAS_CODECS
        SkCodecs::Register(SkPngDecoder::Decoder());
        SkCodecs::Register(SkJpegDecoder::Decoder());
        SkCodecs::Register(SkWebpDecoder::Decoder());
#endif
        SkCodecs::Register(SkGifDecoder::Decoder());
        SkCodecs::Register(SkBmpDecoder::Decoder());
        SkCodecs::Register(SkIcoDecoder::Decoder());
    });
}

}  // namespace

extern "C" {

// ============================================================================
// Image
// ============================================================================
skz_image_t* skz_image_from_raster_copy(const skz_image_info_t* info, const void* pixels, size_t row_bytes) {
    SkPixmap pm(skz::toSk(*info), pixels, row_bytes);
    return reinterpret_cast<skz_image_t*>(SkImages::RasterFromPixmapCopy(pm).release());
}

skz_image_t* skz_image_from_encoded(skz_data_t* data) {
    ensure_codecs_registered();
    auto codec = SkCodec::MakeFromData(sk_ref_sp(reinterpret_cast<SkData*>(data)));
    if (!codec) return nullptr;
    auto [img, res] = codec->getImage();
    if (res != SkCodec::kSuccess) return nullptr;
    return reinterpret_cast<skz_image_t*>(img.release());
}

int32_t skz_image_width(const skz_image_t* img) {
    return reinterpret_cast<const SkImage*>(img)->width();
}

int32_t skz_image_height(const skz_image_t* img) {
    return reinterpret_cast<const SkImage*>(img)->height();
}

uint32_t skz_image_unique_id(const skz_image_t* img) {
    return reinterpret_cast<const SkImage*>(img)->uniqueID();
}

bool skz_image_is_texture_backed(const skz_image_t* img) {
    return reinterpret_cast<const SkImage*>(img)->isTextureBacked();
}

bool skz_image_read_pixels(const skz_image_t* img, skz_direct_context_t* ctx, const skz_image_info_t* dst_info, void* dst_pixels, size_t dst_row_bytes, int32_t src_x, int32_t src_y) {
    return reinterpret_cast<const SkImage*>(img)->readPixels(
        reinterpret_cast<GrDirectContext*>(ctx),
        skz::toSk(*dst_info),
        dst_pixels,
        dst_row_bytes,
        src_x,
        src_y);
}

skz_image_t* skz_image_make_subset(const skz_image_t* img, skz_irect_t subset) {
    return reinterpret_cast<skz_image_t*>(
        reinterpret_cast<const SkImage*>(img)->makeSubset(
            static_cast<SkRecorder*>(nullptr), skz::toSk(subset), {}).release());
}

skz_image_t* skz_image_make_raster_image(const skz_image_t* img, skz_direct_context_t* ctx) {
    return reinterpret_cast<skz_image_t*>(
        reinterpret_cast<const SkImage*>(img)->makeRasterImage(
            reinterpret_cast<GrDirectContext*>(ctx)).release());
}

skz_image_t* skz_image_make_non_texture_image(const skz_image_t* img, skz_direct_context_t* ctx) {
    return reinterpret_cast<skz_image_t*>(
        reinterpret_cast<const SkImage*>(img)->makeNonTextureImage(
            reinterpret_cast<GrDirectContext*>(ctx)).release());
}

skz_image_t* skz_image_make_with_filter(const skz_image_t* img, const skz_image_filter_t* filter, skz_irect_t subset, skz_irect_t clip_bounds, skz_irect_t* out_subset, skz_ipoint_t* out_offset) {
    SkIRect os{};
    SkIPoint oo{};
    auto res = SkImages::MakeWithFilter(
        sk_ref_sp(const_cast<SkImage*>(reinterpret_cast<const SkImage*>(img))),
        reinterpret_cast<const SkImageFilter*>(filter),
        skz::toSk(subset),
        skz::toSk(clip_bounds),
        &os,
        &oo);
    if (!res) return nullptr;
    if (out_subset) *out_subset = skz::fromSk(os);
    if (out_offset) *out_offset = skz::fromSk(oo);
    return reinterpret_cast<skz_image_t*>(res.release());
}

bool skz_pixmap_scale_pixels(const skz_image_info_t* src_info, const void* src_pixels, size_t src_row_bytes, const skz_image_info_t* dst_info, void* dst_pixels, size_t dst_row_bytes, const skz_sampling_options_t* sampling) {
    SkPixmap src(skz::toSk(*src_info), src_pixels, src_row_bytes);
    SkPixmap dst(skz::toSk(*dst_info), dst_pixels, dst_row_bytes);
    return src.scalePixels(dst, skz::toSk(*sampling));
}

skz_shader_t* skz_image_make_shader(const skz_image_t* img, int tmx, int tmy, const skz_sampling_options_t* sampling, const skz_matrix_t* local_matrix) {
    SkMatrix m;
    const SkMatrix* m_ptr = nullptr;
    if (local_matrix) {
        m = skz::toSk(*local_matrix);
        m_ptr = &m;
    }
    return reinterpret_cast<skz_shader_t*>(
        reinterpret_cast<const SkImage*>(img)->makeShader(
            static_cast<SkTileMode>(tmx),
            static_cast<SkTileMode>(tmy),
            skz::toSk(*sampling),
            m_ptr).release());
}

void skz_image_ref(skz_image_t* img) {
    reinterpret_cast<SkImage*>(img)->ref();
}

void skz_image_unref(skz_image_t* img) {
    reinterpret_cast<SkImage*>(img)->unref();
}

skz_image_t* skz_image_make_color_space(const skz_image_t* img, skz_graphite_recorder_t* graphite_rec, skz_color_space_t* target_cs, bool mipmapped) {
    SkImage::RequiredProperties props{};
    props.fMipmapped = mipmapped;
    return reinterpret_cast<skz_image_t*>(
        reinterpret_cast<const SkImage*>(img)->makeColorSpace(
            reinterpret_cast<SkRecorder*>(graphite_rec),
            sk_ref_sp(reinterpret_cast<SkColorSpace*>(target_cs)),
            props).release());
}

skz_image_t* skz_image_make_color_type_and_color_space(const skz_image_t* img, skz_graphite_recorder_t* graphite_rec, int target_color_type, skz_color_space_t* target_cs, bool mipmapped) {
    SkImage::RequiredProperties props{};
    props.fMipmapped = mipmapped;
    return reinterpret_cast<skz_image_t*>(
        reinterpret_cast<const SkImage*>(img)->makeColorTypeAndColorSpace(
            reinterpret_cast<SkRecorder*>(graphite_rec),
            static_cast<SkColorType>(target_color_type),
            sk_ref_sp(reinterpret_cast<SkColorSpace*>(target_cs)),
            props).release());
}

skz_image_t* skz_image_reinterpret_color_space(const skz_image_t* img, skz_color_space_t* new_cs) {
    return reinterpret_cast<skz_image_t*>(
        reinterpret_cast<const SkImage*>(img)->reinterpretColorSpace(
            sk_ref_sp(reinterpret_cast<SkColorSpace*>(new_cs))).release());
}

// ============================================================================
// Bitmap
// ============================================================================
skz_bitmap_t* skz_bitmap_new(void) {
    return reinterpret_cast<skz_bitmap_t*>(new SkBitmap());
}

void skz_bitmap_destroy(skz_bitmap_t* bm) {
    delete reinterpret_cast<SkBitmap*>(bm);
}

bool skz_bitmap_alloc_pixels(skz_bitmap_t* bm, const skz_image_info_t* info) {
    return reinterpret_cast<SkBitmap*>(bm)->tryAllocPixels(skz::toSk(*info));
}

int32_t skz_bitmap_width(const skz_bitmap_t* bm) {
    return reinterpret_cast<const SkBitmap*>(bm)->width();
}

int32_t skz_bitmap_height(const skz_bitmap_t* bm) {
    return reinterpret_cast<const SkBitmap*>(bm)->height();
}

size_t skz_bitmap_row_bytes(const skz_bitmap_t* bm) {
    return reinterpret_cast<const SkBitmap*>(bm)->rowBytes();
}

void* skz_bitmap_get_pixels(const skz_bitmap_t* bm) {
    return reinterpret_cast<const SkBitmap*>(bm)->getPixels();
}

void skz_bitmap_erase_color(skz_bitmap_t* bm, uint32_t color) {
    reinterpret_cast<SkBitmap*>(bm)->eraseColor(color);
}

bool skz_bitmap_read_pixels(const skz_bitmap_t* bm, const skz_image_info_t* dst_info, void* dst_pixels, size_t dst_row_bytes, int32_t src_x, int32_t src_y) {
    return reinterpret_cast<const SkBitmap*>(bm)->readPixels(
        skz::toSk(*dst_info), dst_pixels, dst_row_bytes, src_x, src_y);
}

skz_bitmap_t* skz_bitmap_extract_subset(const skz_bitmap_t* bm, skz_irect_t subset) {
    auto out = std::make_unique<SkBitmap>();
    if (!reinterpret_cast<const SkBitmap*>(bm)->extractSubset(out.get(), skz::toSk(subset))) {
        return nullptr;
    }
    return reinterpret_cast<skz_bitmap_t*>(out.release());
}

skz_image_t* skz_bitmap_as_image(const skz_bitmap_t* bm) {
    return reinterpret_cast<skz_image_t*>(
        reinterpret_cast<const SkBitmap*>(bm)->asImage().release());
}

skz_shader_t* skz_bitmap_make_shader(const skz_bitmap_t* bm, int tmx, int tmy, const skz_sampling_options_t* sampling, const skz_matrix_t* local_matrix) {
    SkMatrix m;
    const SkMatrix* m_ptr = local_matrix ? (m = skz::toSk(*local_matrix), &m) : nullptr;
    return reinterpret_cast<skz_shader_t*>(
        reinterpret_cast<const SkBitmap*>(bm)->makeShader(
            static_cast<SkTileMode>(tmx),
            static_cast<SkTileMode>(tmy),
            skz::toSk(*sampling),
            m_ptr).release());
}

// ============================================================================
// Encode (PNG / JPEG / WebP)
// ============================================================================
skz_data_t* skz_encode_png_pixmap(const skz_image_info_t* info, const void* pixels, size_t row_bytes, int32_t zlib_level) {
#ifdef SKZ_HAS_CODECS
    SkPixmap pm(skz::toSk(*info), pixels, row_bytes);
    SkPngEncoder::Options opts;
    opts.fZLibLevel = zlib_level;
    return reinterpret_cast<skz_data_t*>(SkPngEncoder::Encode(pm, opts).release());
#else
    (void)info; (void)pixels; (void)row_bytes; (void)zlib_level;
    return nullptr;
#endif
}

skz_data_t* skz_encode_jpeg_pixmap(const skz_image_info_t* info, const void* pixels, size_t row_bytes, int32_t quality) {
#ifdef SKZ_HAS_CODECS
    SkPixmap pm(skz::toSk(*info), pixels, row_bytes);
    SkJpegEncoder::Options opts;
    opts.fQuality = quality;
    return reinterpret_cast<skz_data_t*>(SkJpegEncoder::Encode(pm, opts).release());
#else
    (void)info; (void)pixels; (void)row_bytes; (void)quality;
    return nullptr;
#endif
}

skz_data_t* skz_encode_webp_pixmap(const skz_image_info_t* info, const void* pixels, size_t row_bytes, float quality, bool lossless) {
#ifdef SKZ_HAS_CODECS
    SkPixmap pm(skz::toSk(*info), pixels, row_bytes);
    SkWebpEncoder::Options opts;
    opts.fQuality = quality;
    opts.fCompression = lossless ? SkWebpEncoder::Compression::kLossless : SkWebpEncoder::Compression::kLossy;
    return reinterpret_cast<skz_data_t*>(SkWebpEncoder::Encode(pm, opts).release());
#else
    (void)info; (void)pixels; (void)row_bytes; (void)quality; (void)lossless;
    return nullptr;
#endif
}

skz_data_t* skz_encode_png_image(skz_direct_context_t* ctx, const skz_image_t* img, int32_t zlib_level) {
#ifdef SKZ_HAS_CODECS
    SkPngEncoder::Options opts;
    opts.fZLibLevel = zlib_level;
    return reinterpret_cast<skz_data_t*>(
        SkPngEncoder::Encode(reinterpret_cast<GrDirectContext*>(ctx), reinterpret_cast<const SkImage*>(img), opts).release());
#else
    (void)ctx; (void)img; (void)zlib_level;
    return nullptr;
#endif
}

skz_data_t* skz_encode_jpeg_image(skz_direct_context_t* ctx, const skz_image_t* img, int32_t quality) {
#ifdef SKZ_HAS_CODECS
    SkJpegEncoder::Options opts;
    opts.fQuality = quality;
    return reinterpret_cast<skz_data_t*>(
        SkJpegEncoder::Encode(reinterpret_cast<GrDirectContext*>(ctx), reinterpret_cast<const SkImage*>(img), opts).release());
#else
    (void)ctx; (void)img; (void)quality;
    return nullptr;
#endif
}

skz_data_t* skz_encode_webp_image(skz_direct_context_t* ctx, const skz_image_t* img, float quality, bool lossless) {
#ifdef SKZ_HAS_CODECS
    SkWebpEncoder::Options opts;
    opts.fQuality = quality;
    opts.fCompression = lossless ? SkWebpEncoder::Compression::kLossless : SkWebpEncoder::Compression::kLossy;
    return reinterpret_cast<skz_data_t*>(
        SkWebpEncoder::Encode(reinterpret_cast<GrDirectContext*>(ctx), reinterpret_cast<const SkImage*>(img), opts).release());
#else
    (void)ctx; (void)img; (void)quality; (void)lossless;
    return nullptr;
#endif
}

skz_data_t* skz_encode_animated_webp(const skz_encoder_frame_t* frames, size_t count, float quality, bool lossless) {
#ifdef SKZ_HAS_CODECS
    if (!frames || count == 0) return nullptr;
    std::vector<SkEncoder::Frame> sk_frames;
    sk_frames.reserve(count);
    for (size_t i = 0; i < count; ++i) {
        sk_frames.push_back({
            SkPixmap(skz::toSk(frames[i].info), frames[i].pixels, frames[i].row_bytes),
            frames[i].duration_ms,
        });
    }
    SkDynamicMemoryWStream out;
    SkWebpEncoder::Options opts;
    opts.fQuality = quality;
    opts.fCompression = lossless ? SkWebpEncoder::Compression::kLossless : SkWebpEncoder::Compression::kLossy;
    if (!SkWebpEncoder::EncodeAnimated(&out, {sk_frames.data(), sk_frames.size()}, opts)) {
        return nullptr;
    }
    return reinterpret_cast<skz_data_t*>(out.detachAsData().release());
#else
    (void)frames; (void)count; (void)quality; (void)lossless;
    return nullptr;
#endif
}

// ============================================================================
// Codec
// ============================================================================
skz_codec_t* skz_codec_new_from_data(skz_data_t* data) {
    ensure_codecs_registered();
    return reinterpret_cast<skz_codec_t*>(
        SkCodec::MakeFromData(sk_ref_sp(reinterpret_cast<SkData*>(data))).release());
}

void skz_codec_destroy(skz_codec_t* codec) {
    delete reinterpret_cast<SkCodec*>(codec);
}

skz_image_info_t skz_codec_get_info(const skz_codec_t* codec) {
    const SkImageInfo& info = reinterpret_cast<const SkCodec*>(codec)->getInfo();
    return {
        info.width(),
        info.height(),
        static_cast<int>(info.colorType()),
        static_cast<int>(info.alphaType()),
        reinterpret_cast<skz_color_space_t*>(info.colorSpace()),
    };
}

int skz_codec_get_origin(const skz_codec_t* codec) {
    return static_cast<int>(reinterpret_cast<const SkCodec*>(codec)->getOrigin());
}

skz_isize_t skz_codec_get_scaled_dimensions(const skz_codec_t* codec, float desired_scale) {
    return skz::fromSk(reinterpret_cast<const SkCodec*>(codec)->getScaledDimensions(desired_scale));
}

int skz_codec_get_encoded_format(const skz_codec_t* codec) {
    return static_cast<int>(reinterpret_cast<const SkCodec*>(codec)->getEncodedFormat());
}

int32_t skz_codec_get_frame_count(skz_codec_t* codec) {
    return reinterpret_cast<SkCodec*>(codec)->getFrameCount();
}

int32_t skz_codec_get_repetition_count(skz_codec_t* codec) {
    return reinterpret_cast<SkCodec*>(codec)->getRepetitionCount();
}

bool skz_codec_get_frame_info(const skz_codec_t* codec, int32_t index, skz_codec_frame_info_t* out_info) {
    SkCodec::FrameInfo fi{};
    if (!reinterpret_cast<const SkCodec*>(codec)->getFrameInfo(index, &fi)) return false;
    if (out_info) {
        out_info->required_frame = fi.fRequiredFrame;
        out_info->duration_ms = fi.fDuration;
        out_info->fully_received = fi.fFullyReceived;
        out_info->alpha_type = static_cast<int>(fi.fAlphaType);
        out_info->has_alpha_within_bounds = fi.fHasAlphaWithinBounds;
        out_info->disposal_method = static_cast<int>(fi.fDisposalMethod);
        out_info->blend = static_cast<int>(fi.fBlend);
        out_info->frame_rect = skz::fromSk(fi.fFrameRect);
    }
    return true;
}

int skz_codec_get_pixels(skz_codec_t* codec, const skz_image_info_t* dst_info, void* dst_pixels, size_t dst_row_bytes) {
    return static_cast<int>(
        reinterpret_cast<SkCodec*>(codec)->getPixels(skz::toSk(*dst_info), dst_pixels, dst_row_bytes));
}

int skz_codec_get_pixels_frame(skz_codec_t* codec, const skz_image_info_t* dst_info, void* dst_pixels, size_t dst_row_bytes, int32_t frame_index, int32_t prior_frame) {
    SkCodec::Options opts;
    opts.fFrameIndex = frame_index;
    opts.fPriorFrame = prior_frame;
    return static_cast<int>(
        reinterpret_cast<SkCodec*>(codec)->getPixels(skz::toSk(*dst_info), dst_pixels, dst_row_bytes, &opts));
}

int skz_codec_start_incremental_decode(skz_codec_t* codec, const skz_image_info_t* dst_info, void* dst_pixels, size_t dst_row_bytes, int32_t frame_index, int32_t prior_frame) {
    SkCodec::Options opts;
    opts.fFrameIndex = frame_index;
    opts.fPriorFrame = prior_frame;
    return static_cast<int>(
        reinterpret_cast<SkCodec*>(codec)->startIncrementalDecode(skz::toSk(*dst_info), dst_pixels, dst_row_bytes, &opts));
}

int skz_codec_incremental_decode(skz_codec_t* codec, int32_t* out_rows_decoded) {
    int rows = 0;
    auto res = reinterpret_cast<SkCodec*>(codec)->incrementalDecode(out_rows_decoded ? &rows : nullptr);
    if (out_rows_decoded) *out_rows_decoded = rows;
    return static_cast<int>(res);
}

}  // extern "C"
