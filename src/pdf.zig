const c = @import("c.zig");
const math = @import("math.zig");
const canvas_mod = @import("canvas.zig");
const data_mod = @import("data.zig");

pub const DateTime = c.SkzPdfDateTime;

pub const CompressionLevel = enum(c_int) {
    default = -1,
    none = 0,
    low_but_fast = 1,
    average = 6,
    high_but_slow = 9,
};

pub const NodeId = struct {
    pub const nothing: i32 = 0;
    pub const other_artifact: i32 = -1;
    pub const pagination_artifact: i32 = -2;
    pub const pagination_header_artifact: i32 = -3;
    pub const pagination_footer_artifact: i32 = -4;
    pub const pagination_watermark_artifact: i32 = -5;
    pub const layout_artifact: i32 = -6;
    pub const page_artifact: i32 = -7;
    pub const background_artifact: i32 = -8;
};

pub fn setNodeId(canvas: canvas_mod.Canvas, node_id: i32) void {
    c.skz_pdf_set_node_id(canvas.ptr, node_id);
}

pub const Outline = enum(c_int) {
    none = 0,
    structure_element_headers = 1,
    structure_elements = 2,
};

/// Semantic tag node for PDF/UA accessibility structure trees and document outlines (`SkPDF::StructureElementNode`).
/// Keep the root alive until `Document.finish()` / `deinit()` completes.
pub const StructureElementNode = struct {
    ptr: *c.SkzPdfStructureElement,

    pub fn init(type_string: [:0]const u8, node_id: i32) error{PdfUnavailable}!StructureElementNode {
        const p = c.skz_pdf_structure_element_new(type_string.ptr, node_id) orelse return error.PdfUnavailable;
        return .{ .ptr = p };
    }

    pub fn deinit(self: *StructureElementNode) void {
        c.skz_pdf_structure_element_destroy(self.ptr);
        self.* = undefined;
    }

    pub fn setAlt(self: StructureElementNode, alt: [:0]const u8) void {
        c.skz_pdf_structure_element_set_alt(self.ptr, alt.ptr);
    }

    pub fn setLang(self: StructureElementNode, lang: [:0]const u8) void {
        c.skz_pdf_structure_element_set_lang(self.ptr, lang.ptr);
    }

    /// Transfers ownership of `child` into `self`. Do NOT call `child.deinit()` afterwards.
    pub fn appendChild(self: StructureElementNode, child: *StructureElementNode) void {
        c.skz_pdf_structure_element_append_child(self.ptr, child.ptr);
        child.* = undefined;
    }

    pub fn appendAttrInt(self: StructureElementNode, owner: [:0]const u8, name: [:0]const u8, value: i32) void {
        c.skz_pdf_structure_element_attr_int(self.ptr, owner.ptr, name.ptr, value);
    }

    pub fn appendAttrFloat(self: StructureElementNode, owner: [:0]const u8, name: [:0]const u8, value: f32) void {
        c.skz_pdf_structure_element_attr_float(self.ptr, owner.ptr, name.ptr, value);
    }

    pub fn appendAttrName(self: StructureElementNode, owner: [:0]const u8, name: [:0]const u8, value: [:0]const u8) void {
        c.skz_pdf_structure_element_attr_name(self.ptr, owner.ptr, name.ptr, value.ptr);
    }

    pub fn appendAttrText(self: StructureElementNode, owner: [:0]const u8, name: [:0]const u8, value: [:0]const u8) void {
        c.skz_pdf_structure_element_attr_text(self.ptr, owner.ptr, name.ptr, value.ptr);
    }

    pub fn appendAttrFloatArray(self: StructureElementNode, owner: [:0]const u8, name: [:0]const u8, values: []const f32) void {
        if (values.len == 0) return;
        c.skz_pdf_structure_element_attr_float_array(self.ptr, owner.ptr, name.ptr, values.ptr, values.len);
    }

    pub fn appendAttrNodeIdArray(self: StructureElementNode, owner: [:0]const u8, name: [:0]const u8, ids: []const i32) void {
        if (ids.len == 0) return;
        c.skz_pdf_structure_element_attr_node_id_array(self.ptr, owner.ptr, name.ptr, ids.ptr, ids.len);
    }
};

pub const Metadata = struct {
    title: ?[:0]const u8 = null,
    author: ?[:0]const u8 = null,
    subject: ?[:0]const u8 = null,
    keywords: ?[:0]const u8 = null,
    creator: ?[:0]const u8 = null,
    producer: ?[:0]const u8 = null,
    lang: ?[:0]const u8 = null,
    creation: DateTime = .{},
    modified: DateTime = .{},
    raster_dpi: f32 = 72.0,
    pdfa: bool = false,
    encoding_quality: i32 = 101,
    compression_level: CompressionLevel = .default,
    structure_tree_root: ?StructureElementNode = null,
    outline: Outline = .none,

    pub fn toC(self: Metadata) c.SkzPdfMetadata {
        return .{
            .title = if (self.title) |s| s.ptr else null,
            .author = if (self.author) |s| s.ptr else null,
            .subject = if (self.subject) |s| s.ptr else null,
            .keywords = if (self.keywords) |s| s.ptr else null,
            .creator = if (self.creator) |s| s.ptr else null,
            .producer = if (self.producer) |s| s.ptr else null,
            .lang = if (self.lang) |s| s.ptr else null,
            .creation = self.creation,
            .modified = self.modified,
            .raster_dpi = self.raster_dpi,
            .pdfa = self.pdfa,
            .encoding_quality = self.encoding_quality,
            .compression_level = @backingInt(self.compression_level),
            .structure_tree_root = if (self.structure_tree_root) |root| root.ptr else null,
            .outline = @backingInt(self.outline),
        };
    }
};

/// Multi-page vector PDF generator (`SkPDF::MakeDocument`) owning an internal output stream.
pub const Document = struct {
    ptr: *c.SkzDocument,
    stream: data_mod.DynamicMemoryWStream,
    closed: bool = false,

    pub fn init(metadata: Metadata) error{PdfCreationFailed}!Document {
        var stream = data_mod.DynamicMemoryWStream.init();
        const raw_meta = metadata.toC();
        const doc = c.skz_pdf_make_document(stream.ptr, &raw_meta) orelse {
            stream.deinit();
            return error.PdfCreationFailed;
        };
        return .{ .ptr = doc, .stream = stream, .closed = false };
    }

    /// Starts a new page of `width x height` (in 1/72" points) and returns a borrowed `Canvas`.
    /// Must be paired with `endPage()` before starting another page or calling `finish()`.
    pub fn beginPage(self: *Document, width: f32, height: f32, content: ?math.Rect) error{PageError}!canvas_mod.Canvas {
        if (self.closed) return error.PageError;
        const p = c.skz_document_begin_page(self.ptr, width, height, if (content) |*r| r else null) orelse
            return error.PageError;
        return .{ .ptr = p };
    }

    pub fn endPage(self: *Document) void {
        if (self.closed) return;
        c.skz_document_end_page(self.ptr);
    }

    /// Finalizes the PDF document and returns the encoded PDF bytes as `Data`.
    pub fn finish(self: *Document) data_mod.Data {
        if (!self.closed) {
            c.skz_document_close(self.ptr);
            self.closed = true;
        }
        return self.stream.detachAsData();
    }

    pub fn abort(self: *Document) void {
        if (!self.closed) {
            c.skz_document_abort(self.ptr);
            self.closed = true;
        }
    }

    pub fn deinit(self: *Document) void {
        if (!self.closed) {
            c.skz_document_close(self.ptr);
            self.closed = true;
        }
        c.skz_document_unref(self.ptr);
        self.stream.deinit();
        self.* = undefined;
    }
};
