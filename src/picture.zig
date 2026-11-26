const std = @import("std");
const c = @import("c.zig");
const math = @import("math.zig");
const color_mod = @import("color.zig");
const canvas_mod = @import("canvas.zig");
const effects_mod = @import("effects.zig");
const Data = @import("data.zig").Data;

pub const VertexMode = enum(c_int) {
    triangles = 0,
    triangle_strip = 1,
    triangle_fan = 2,
};

/// Immutable recorded display list (`SkPicture`).
pub const Picture = struct {
    ptr: *c.SkzPicture,

    pub fn cullRect(self: Picture) math.Rect {
        return c.skz_picture_cull_rect(self.ptr);
    }

    pub fn uniqueId(self: Picture) u32 {
        return c.skz_picture_unique_id(self.ptr);
    }

    pub fn serialize(self: Picture) ?Data {
        const p = c.skz_picture_serialize(self.ptr) orelse return null;
        return .{ .ptr = p };
    }

    /// Serializes this `Picture`, optionally encoding embedded `Image`s as PNG via `SkSerialProcs`.
    pub fn serializeWithImages(self: Picture, encode_images_png: bool) ?Data {
        const p = c.skz_picture_serialize_with_images(self.ptr, encode_images_png) orelse return null;
        return .{ .ptr = p };
    }

    pub fn deserialize(bytes: []const u8) ?Picture {
        if (bytes.len == 0) return null;
        const p = c.skz_picture_deserialize(bytes.ptr, bytes.len) orelse return null;
        return .{ .ptr = p };
    }

    /// Deserializes a `Picture` with explicit SkSL and embedded-image decoding controls (`SkDeserialProcs`).
    pub fn deserializeEx(bytes: []const u8, allow_sksl: bool, decode_images: bool) ?Picture {
        if (bytes.len == 0) return null;
        const p = c.skz_picture_deserialize_ex(bytes.ptr, bytes.len, allow_sksl, decode_images) orelse return null;
        return .{ .ptr = p };
    }

    pub fn clone(self: Picture) Picture {
        c.skz_picture_ref(self.ptr);
        return .{ .ptr = self.ptr };
    }

    pub fn deinit(self: *Picture) void {
        c.skz_picture_unref(self.ptr);
        self.* = undefined;
    }
};

/// Records drawing commands into a `Picture` (`SkPictureRecorder`).
pub const PictureRecorder = struct {
    ptr: *c.SkzPictureRecorder,

    pub fn init() PictureRecorder {
        return .{ .ptr = c.skz_picture_recorder_new() };
    }

    pub fn deinit(self: *PictureRecorder) void {
        c.skz_picture_recorder_destroy(self.ptr);
        self.* = undefined;
    }

    /// Returns a borrowed `Canvas` valid until `finishRecording()` or `deinit()`.
    pub fn beginRecording(self: PictureRecorder, cull_rect: math.Rect) canvas_mod.Canvas {
        return .{ .ptr = c.skz_picture_recorder_begin_recording(self.ptr, cull_rect) };
    }

    pub fn finishRecording(self: PictureRecorder) error{RecordingFailed}!Picture {
        const p = c.skz_picture_recorder_finish_recording(self.ptr) orelse return error.RecordingFailed;
        return .{ .ptr = p };
    }
};

/// Immutable triangle mesh (`SkVertices`).
pub const Vertices = struct {
    ptr: *c.SkzVertices,

    pub fn makeCopy(
        mode: VertexMode,
        positions: []const math.Point,
        texs: ?[]const math.Point,
        colors: ?[]const color_mod.Color,
        indices: ?[]const u16,
    ) error{InvalidVertices}!Vertices {
        if (positions.len == 0) return error.InvalidVertices;
        if (texs) |t| std.debug.assert(t.len == positions.len);
        if (colors) |cols| std.debug.assert(cols.len == positions.len);
        const raw_colors: ?[*]const u32 = if (colors) |cols| @ptrCast(cols.ptr) else null;
        const p = c.skz_vertices_make_copy(
            @backingInt(mode),
            @intCast(positions.len),
            positions.ptr,
            if (texs) |t| t.ptr else null,
            raw_colors,
            if (indices) |idx| @intCast(idx.len) else 0,
            if (indices) |idx| idx.ptr else null,
        ) orelse return error.InvalidVertices;
        return .{ .ptr = p };
    }

    pub fn bounds(self: Vertices) math.Rect {
        return c.skz_vertices_bounds(self.ptr);
    }

    pub fn clone(self: Vertices) Vertices {
        c.skz_vertices_ref(self.ptr);
        return .{ .ptr = self.ptr };
    }

    pub fn deinit(self: *Vertices) void {
        c.skz_vertices_unref(self.ptr);
        self.* = undefined;
    }
};

// ============================================================================
// Programmable Custom 2D Mesh (`SkMeshSpecification` + `SkMesh`)
// ============================================================================

pub const MeshMode = enum(c_int) {
    triangles = 0,
    triangle_strip = 1,
};

pub const MeshAttributeType = enum(u32) {
    float = 0,
    float2 = 1,
    float3 = 2,
    float4 = 3,
    ubyte4_unorm = 4,
};

pub const MeshVaryingType = enum(u32) {
    float = 0,
    float2 = 1,
    float3 = 2,
    float4 = 3,
    half = 4,
    half2 = 5,
    half3 = 6,
    half4 = 7,
};

pub const MeshAttribute = struct {
    type: MeshAttributeType,
    offset: usize,
    name: [*:0]const u8,
};

pub const MeshVarying = struct {
    type: MeshVaryingType,
    name: [*:0]const u8,
};

/// Vertex + fragment SkSL specification for custom programmable 2D meshes (`SkMeshSpecification`).
pub const MeshSpec = struct {
    ptr: *c.SkzMeshSpec,

    pub const MakeResult = union(enum) {
        ok: MeshSpec,
        err: ?Data,
    };

    pub fn make(
        attrs: []const MeshAttribute,
        vertex_stride: usize,
        varyings: []const MeshVarying,
        vs: []const u8,
        fs: []const u8,
        cs: ?color_mod.ColorSpace,
        alpha_type: color_mod.AlphaType,
    ) MakeResult {
        if (attrs.len == 0 or attrs.len > 8 or varyings.len > 6) return .{ .err = null };
        var raw_attrs: [8]c.SkzMeshAttribute = undefined;
        for (attrs, 0..) |a, i| {
            raw_attrs[i] = .{ .type = @backingInt(a.type), .offset = a.offset, .name = a.name };
        }
        var raw_varyings: [6]c.SkzMeshVarying = undefined;
        for (varyings, 0..) |v, i| {
            raw_varyings[i] = .{ .type = @backingInt(v.type), .name = v.name };
        }
        var err_data: ?*c.SkzData = null;
        const p = c.skz_mesh_spec_make(
            &raw_attrs,
            attrs.len,
            vertex_stride,
            if (varyings.len > 0) &raw_varyings else null,
            varyings.len,
            vs.ptr,
            vs.len,
            fs.ptr,
            fs.len,
            if (cs) |s| s.ptr else null,
            @backingInt(alpha_type),
            &err_data,
        );
        if (p) |ok_ptr| {
            return .{ .ok = .{ .ptr = ok_ptr } };
        }
        return .{ .err = if (err_data) |e| .{ .ptr = e } else null };
    }

    pub fn stride(self: MeshSpec) usize {
        return c.skz_mesh_spec_stride(self.ptr);
    }

    pub fn uniformSize(self: MeshSpec) usize {
        return c.skz_mesh_spec_uniform_size(self.ptr);
    }

    pub fn clone(self: MeshSpec) MeshSpec {
        c.skz_mesh_spec_ref(self.ptr);
        return .{ .ptr = self.ptr };
    }

    pub fn deinit(self: *MeshSpec) void {
        c.skz_mesh_spec_unref(self.ptr);
        self.* = undefined;
    }
};

pub const MeshVertexBuffer = struct {
    ptr: *c.SkzMeshVertexBuffer,

    pub fn init(bytes: []const u8) error{SkiaFailure}!MeshVertexBuffer {
        const p = c.skz_mesh_make_vertex_buffer(bytes.ptr, bytes.len) orelse return error.SkiaFailure;
        return .{ .ptr = p };
    }

    pub fn size(self: MeshVertexBuffer) usize {
        return c.skz_mesh_vertex_buffer_size(self.ptr);
    }

    pub fn clone(self: MeshVertexBuffer) MeshVertexBuffer {
        c.skz_mesh_vertex_buffer_ref(self.ptr);
        return .{ .ptr = self.ptr };
    }

    pub fn deinit(self: *MeshVertexBuffer) void {
        c.skz_mesh_vertex_buffer_unref(self.ptr);
        self.* = undefined;
    }
};

pub const MeshIndexBuffer = struct {
    ptr: *c.SkzMeshIndexBuffer,

    pub fn init(indices: []const u16) error{SkiaFailure}!MeshIndexBuffer {
        const bytes = std.mem.sliceAsBytes(indices);
        const p = c.skz_mesh_make_index_buffer(bytes.ptr, bytes.len) orelse return error.SkiaFailure;
        return .{ .ptr = p };
    }

    pub fn size(self: MeshIndexBuffer) usize {
        return c.skz_mesh_index_buffer_size(self.ptr);
    }

    pub fn clone(self: MeshIndexBuffer) MeshIndexBuffer {
        c.skz_mesh_index_buffer_ref(self.ptr);
        return .{ .ptr = self.ptr };
    }

    pub fn deinit(self: *MeshIndexBuffer) void {
        c.skz_mesh_index_buffer_unref(self.ptr);
        self.* = undefined;
    }
};

pub const Mesh = struct {
    ptr: *c.SkzMesh,

    pub const MakeResult = union(enum) {
        ok: Mesh,
        err: ?Data,
    };

    pub fn make(
        spec: MeshSpec,
        mode: MeshMode,
        vb: MeshVertexBuffer,
        vertex_count: usize,
        vertex_offset: usize,
        uniforms: ?Data,
        children: []const effects_mod.RuntimeChild,
        mesh_bounds: math.Rect,
    ) MakeResult {
        var raw_ch: [16]c.SkzRuntimeChild = undefined;
        const ch_count = @min(children.len, raw_ch.len);
        for (0..ch_count) |i| raw_ch[i] = children[i].toC();
        var err_data: ?*c.SkzData = null;
        const p = c.skz_mesh_make(
            spec.ptr,
            @backingInt(mode),
            vb.ptr,
            vertex_count,
            vertex_offset,
            if (uniforms) |u| u.ptr else null,
            if (ch_count > 0) &raw_ch else null,
            ch_count,
            mesh_bounds,
            &err_data,
        );
        if (p) |ok_ptr| return .{ .ok = .{ .ptr = ok_ptr } };
        return .{ .err = if (err_data) |e| .{ .ptr = e } else null };
    }

    pub fn makeIndexed(
        spec: MeshSpec,
        mode: MeshMode,
        vb: MeshVertexBuffer,
        vertex_count: usize,
        vertex_offset: usize,
        ib: MeshIndexBuffer,
        index_count: usize,
        index_offset: usize,
        uniforms: ?Data,
        children: []const effects_mod.RuntimeChild,
        mesh_bounds: math.Rect,
    ) MakeResult {
        var raw_ch: [16]c.SkzRuntimeChild = undefined;
        const ch_count = @min(children.len, raw_ch.len);
        for (0..ch_count) |i| raw_ch[i] = children[i].toC();
        var err_data: ?*c.SkzData = null;
        const p = c.skz_mesh_make_indexed(
            spec.ptr,
            @backingInt(mode),
            vb.ptr,
            vertex_count,
            vertex_offset,
            ib.ptr,
            index_count,
            index_offset,
            if (uniforms) |u| u.ptr else null,
            if (ch_count > 0) &raw_ch else null,
            ch_count,
            mesh_bounds,
            &err_data,
        );
        if (p) |ok_ptr| return .{ .ok = .{ .ptr = ok_ptr } };
        return .{ .err = if (err_data) |e| .{ .ptr = e } else null };
    }

    pub fn isValid(self: Mesh) bool {
        return c.skz_mesh_is_valid(self.ptr);
    }

    pub fn bounds(self: Mesh) math.Rect {
        return c.skz_mesh_bounds(self.ptr);
    }

    pub fn deinit(self: *Mesh) void {
        c.skz_mesh_destroy(self.ptr);
        self.* = undefined;
    }
};
