#include "sk_internal.h"

#include "include/core/SkBlender.h"
#include "include/core/SkColorFilter.h"
#include "include/core/SkData.h"
#include "include/core/SkImage.h"
#include "include/core/SkMesh.h"
#include "include/core/SkPicture.h"
#include "include/core/SkPictureRecorder.h"
#include "include/core/SkSerialProcs.h"
#include "include/core/SkShader.h"
#include "include/core/SkStream.h"
#include "include/core/SkTypeface.h"
#include "include/core/SkVertices.h"
#ifdef SKZ_HAS_CODECS
#include "include/encode/SkPngEncoder.h"
#endif

#include <vector>

namespace {

std::vector<SkMesh::ChildPtr> convert_mesh_children(const skz_runtime_child_t* children, size_t count) {
    std::vector<SkMesh::ChildPtr> out;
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
                out.emplace_back(sk_sp<SkShader>(nullptr));
                break;
        }
    }
    return out;
}

}  // namespace

extern "C" {

// ============================================================================
// Picture & PictureRecorder
// ============================================================================
skz_picture_recorder_t* skz_picture_recorder_new(void) {
    return reinterpret_cast<skz_picture_recorder_t*>(new SkPictureRecorder());
}

void skz_picture_recorder_destroy(skz_picture_recorder_t* rec) {
    delete reinterpret_cast<SkPictureRecorder*>(rec);
}

skz_canvas_t* skz_picture_recorder_begin_recording(skz_picture_recorder_t* rec, skz_rect_t cull_rect) {
    return reinterpret_cast<skz_canvas_t*>(
        reinterpret_cast<SkPictureRecorder*>(rec)->beginRecording(skz::toSk(cull_rect)));
}

skz_picture_t* skz_picture_recorder_finish_recording(skz_picture_recorder_t* rec) {
    return reinterpret_cast<skz_picture_t*>(
        reinterpret_cast<SkPictureRecorder*>(rec)->finishRecordingAsPicture().release());
}

skz_rect_t skz_picture_cull_rect(const skz_picture_t* pic) {
    return skz::fromSk(reinterpret_cast<const SkPicture*>(pic)->cullRect());
}

uint32_t skz_picture_unique_id(const skz_picture_t* pic) {
    return reinterpret_cast<const SkPicture*>(pic)->uniqueID();
}

skz_data_t* skz_picture_serialize(const skz_picture_t* pic) {
    return reinterpret_cast<skz_data_t*>(
        reinterpret_cast<const SkPicture*>(pic)->serialize().release());
}

skz_data_t* skz_picture_serialize_with_images(const skz_picture_t* pic, bool encode_images_png) {
    SkSerialProcs procs{};
#ifdef SKZ_HAS_CODECS
    if (encode_images_png) {
        procs.fImageProc = [](SkImage* img, void*) -> SkSerialReturnType {
            if (!img) return nullptr;
            SkPngEncoder::Options opts{};
            return SkPngEncoder::Encode(nullptr, img, opts);
        };
    }
#else
    (void)encode_images_png;
#endif
    return reinterpret_cast<skz_data_t*>(
        reinterpret_cast<const SkPicture*>(pic)->serialize(&procs).release());
}

skz_picture_t* skz_picture_deserialize(const void* data, size_t len) {
    return reinterpret_cast<skz_picture_t*>(
        SkPicture::MakeFromData(data, len).release());
}

skz_picture_t* skz_picture_deserialize_ex(const void* data, size_t len, bool allow_sksl, bool decode_images) {
    SkDeserialProcs procs{};
    procs.fAllowSkSL = allow_sksl;
    if (decode_images) {
        procs.fImageProc = [](const void* bytes, size_t size, std::optional<SkAlphaType>, void*) -> sk_sp<SkImage> {
            auto copy = SkData::MakeWithCopy(bytes, size);
            return SkImages::DeferredFromEncodedData(std::move(copy));
        };
    }
    return reinterpret_cast<skz_picture_t*>(
        SkPicture::MakeFromData(data, len, &procs).release());
}

void skz_picture_ref(skz_picture_t* pic) {
    reinterpret_cast<SkPicture*>(pic)->ref();
}

void skz_picture_unref(skz_picture_t* pic) {
    reinterpret_cast<SkPicture*>(pic)->unref();
}

// ============================================================================
// Vertices
// ============================================================================
skz_vertices_t* skz_vertices_make_copy(int mode, int32_t vertex_count, const skz_point_t* positions, const skz_point_t* texs, const uint32_t* colors, int32_t index_count, const uint16_t* indices) {
    return reinterpret_cast<skz_vertices_t*>(
        SkVertices::MakeCopy(
            static_cast<SkVertices::VertexMode>(mode),
            vertex_count,
            reinterpret_cast<const SkPoint*>(positions),
            reinterpret_cast<const SkPoint*>(texs),
            colors,
            index_count,
            indices).release());
}

skz_rect_t skz_vertices_bounds(const skz_vertices_t* v) {
    return skz::fromSk(reinterpret_cast<const SkVertices*>(v)->bounds());
}

void skz_vertices_ref(skz_vertices_t* v) {
    reinterpret_cast<SkVertices*>(v)->ref();
}

void skz_vertices_unref(skz_vertices_t* v) {
    reinterpret_cast<SkVertices*>(v)->unref();
}

// ============================================================================
// Custom Programmable Mesh (SkMeshSpecification + SkMesh)
// ============================================================================
skz_mesh_spec_t* skz_mesh_spec_make(
    const skz_mesh_attribute_t* attrs,
    size_t attr_count,
    size_t vertex_stride,
    const skz_mesh_varying_t* varyings,
    size_t varying_count,
    const uint8_t* vs,
    size_t vs_len,
    const uint8_t* fs,
    size_t fs_len,
    skz_color_space_t* cs,
    int alpha_type,
    skz_data_t** out_error)
{
    if (out_error) *out_error = nullptr;
    std::vector<SkMeshSpecification::Attribute> sk_attrs;
    sk_attrs.reserve(attr_count);
    for (size_t i = 0; i < attr_count; ++i) {
        sk_attrs.push_back({
            static_cast<SkMeshSpecification::Attribute::Type>(attrs[i].type),
            attrs[i].offset,
            SkString(attrs[i].name ? attrs[i].name : ""),
        });
    }
    std::vector<SkMeshSpecification::Varying> sk_varyings;
    sk_varyings.reserve(varying_count);
    for (size_t i = 0; i < varying_count; ++i) {
        sk_varyings.push_back({
            static_cast<SkMeshSpecification::Varying::Type>(varyings[i].type),
            SkString(varyings[i].name ? varyings[i].name : ""),
        });
    }
    SkString sk_vs(reinterpret_cast<const char*>(vs), vs_len);
    SkString sk_fs(reinterpret_cast<const char*>(fs), fs_len);
    auto res = SkMeshSpecification::Make(
        sk_attrs,
        vertex_stride,
        sk_varyings,
        sk_vs,
        sk_fs,
        cs ? sk_ref_sp(reinterpret_cast<SkColorSpace*>(cs)) : SkColorSpace::MakeSRGB(),
        alpha_type != 0 ? static_cast<SkAlphaType>(alpha_type) : kPremul_SkAlphaType);
    if (!res.specification) {
        if (out_error && !res.error.isEmpty()) {
            *out_error = reinterpret_cast<skz_data_t*>(
                SkData::MakeWithCopy(res.error.c_str(), res.error.size()).release());
        }
        return nullptr;
    }
    return reinterpret_cast<skz_mesh_spec_t*>(res.specification.release());
}

size_t skz_mesh_spec_stride(const skz_mesh_spec_t* spec) {
    return reinterpret_cast<const SkMeshSpecification*>(spec)->stride();
}

size_t skz_mesh_spec_uniform_size(const skz_mesh_spec_t* spec) {
    return reinterpret_cast<const SkMeshSpecification*>(spec)->uniformSize();
}

void skz_mesh_spec_ref(skz_mesh_spec_t* spec) {
    reinterpret_cast<SkMeshSpecification*>(spec)->ref();
}

void skz_mesh_spec_unref(skz_mesh_spec_t* spec) {
    reinterpret_cast<SkMeshSpecification*>(spec)->unref();
}

skz_mesh_vertex_buffer_t* skz_mesh_make_vertex_buffer(const void* data, size_t size) {
    return reinterpret_cast<skz_mesh_vertex_buffer_t*>(
        SkMeshes::MakeVertexBuffer(data, size).release());
}

size_t skz_mesh_vertex_buffer_size(const skz_mesh_vertex_buffer_t* vb) {
    return reinterpret_cast<const SkMesh::VertexBuffer*>(vb)->size();
}

void skz_mesh_vertex_buffer_ref(skz_mesh_vertex_buffer_t* vb) {
    reinterpret_cast<SkMesh::VertexBuffer*>(vb)->ref();
}

void skz_mesh_vertex_buffer_unref(skz_mesh_vertex_buffer_t* vb) {
    reinterpret_cast<SkMesh::VertexBuffer*>(vb)->unref();
}

skz_mesh_index_buffer_t* skz_mesh_make_index_buffer(const void* data, size_t size) {
    return reinterpret_cast<skz_mesh_index_buffer_t*>(
        SkMeshes::MakeIndexBuffer(data, size).release());
}

size_t skz_mesh_index_buffer_size(const skz_mesh_index_buffer_t* ib) {
    return reinterpret_cast<const SkMesh::IndexBuffer*>(ib)->size();
}

void skz_mesh_index_buffer_ref(skz_mesh_index_buffer_t* ib) {
    reinterpret_cast<SkMesh::IndexBuffer*>(ib)->ref();
}

void skz_mesh_index_buffer_unref(skz_mesh_index_buffer_t* ib) {
    reinterpret_cast<SkMesh::IndexBuffer*>(ib)->unref();
}

skz_mesh_t* skz_mesh_make(
    skz_mesh_spec_t* spec,
    int mode,
    skz_mesh_vertex_buffer_t* vb,
    size_t vertex_count,
    size_t vertex_offset,
    const skz_data_t* uniforms,
    const skz_runtime_child_t* children,
    size_t child_count,
    skz_rect_t bounds,
    skz_data_t** out_error)
{
    if (out_error) *out_error = nullptr;
    auto ch = convert_mesh_children(children, child_count);
    auto res = SkMesh::Make(
        sk_ref_sp(reinterpret_cast<SkMeshSpecification*>(spec)),
        static_cast<SkMesh::Mode>(mode),
        sk_ref_sp(reinterpret_cast<SkMesh::VertexBuffer*>(vb)),
        vertex_count,
        vertex_offset,
        sk_ref_sp(reinterpret_cast<const SkData*>(uniforms)),
        SkSpan<SkMesh::ChildPtr>(ch),
        skz::toSk(bounds));
    if (!res.mesh.isValid()) {
        if (out_error && !res.error.isEmpty()) {
            *out_error = reinterpret_cast<skz_data_t*>(
                SkData::MakeWithCopy(res.error.c_str(), res.error.size()).release());
        }
        return nullptr;
    }
    return reinterpret_cast<skz_mesh_t*>(new SkMesh(std::move(res.mesh)));
}

skz_mesh_t* skz_mesh_make_indexed(
    skz_mesh_spec_t* spec,
    int mode,
    skz_mesh_vertex_buffer_t* vb,
    size_t vertex_count,
    size_t vertex_offset,
    skz_mesh_index_buffer_t* ib,
    size_t index_count,
    size_t index_offset,
    const skz_data_t* uniforms,
    const skz_runtime_child_t* children,
    size_t child_count,
    skz_rect_t bounds,
    skz_data_t** out_error)
{
    if (out_error) *out_error = nullptr;
    auto ch = convert_mesh_children(children, child_count);
    auto res = SkMesh::MakeIndexed(
        sk_ref_sp(reinterpret_cast<SkMeshSpecification*>(spec)),
        static_cast<SkMesh::Mode>(mode),
        sk_ref_sp(reinterpret_cast<SkMesh::VertexBuffer*>(vb)),
        vertex_count,
        vertex_offset,
        sk_ref_sp(reinterpret_cast<SkMesh::IndexBuffer*>(ib)),
        index_count,
        index_offset,
        sk_ref_sp(reinterpret_cast<const SkData*>(uniforms)),
        SkSpan<SkMesh::ChildPtr>(ch),
        skz::toSk(bounds));
    if (!res.mesh.isValid()) {
        if (out_error && !res.error.isEmpty()) {
            *out_error = reinterpret_cast<skz_data_t*>(
                SkData::MakeWithCopy(res.error.c_str(), res.error.size()).release());
        }
        return nullptr;
    }
    return reinterpret_cast<skz_mesh_t*>(new SkMesh(std::move(res.mesh)));
}

bool skz_mesh_is_valid(const skz_mesh_t* mesh) {
    return mesh && reinterpret_cast<const SkMesh*>(mesh)->isValid();
}

skz_rect_t skz_mesh_bounds(const skz_mesh_t* mesh) {
    return skz::fromSk(reinterpret_cast<const SkMesh*>(mesh)->bounds());
}

void skz_mesh_destroy(skz_mesh_t* mesh) {
    delete reinterpret_cast<SkMesh*>(mesh);
}

}  // extern "C"
