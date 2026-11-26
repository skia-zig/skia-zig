const c = @import("c.zig");
const math = @import("math.zig");
const canvas_mod = @import("canvas.zig");
const data_mod = @import("data.zig");
const text_mod = @import("text.zig");

pub const CanvasFlags = struct {
    pub const none: u32 = 0;
    pub const convert_text_to_paths: u32 = 0x01;
    pub const no_pretty_xml: u32 = 0x02;
    pub const relative_path_encoding: u32 = 0x04;
};

/// External asset loader shared by `SvgDom` and `skottie.Animation` (`skresources::ResourceProvider`).
pub const ResourceProvider = struct {
    ptr: *c.SkzResourceProvider,

    pub fn makeFile(base_dir: [:0]const u8, predecode: bool) ?ResourceProvider {
        const p = c.skz_resource_provider_make_file(base_dir.ptr, predecode) orelse return null;
        return .{ .ptr = p };
    }

    pub fn makeDataUriProxy(inner: ?ResourceProvider, predecode: bool, font_mgr: ?text_mod.FontMgr) ?ResourceProvider {
        const p = c.skz_resource_provider_make_data_uri(
            if (inner) |r| r.ptr else null,
            predecode,
            if (font_mgr) |fm| fm.ptr else null,
        ) orelse return null;
        return .{ .ptr = p };
    }

    pub fn makeCachingProxy(inner: ResourceProvider) ?ResourceProvider {
        const p = c.skz_resource_provider_make_caching(inner.ptr) orelse return null;
        return .{ .ptr = p };
    }

    /// Creates an in-memory resource provider; populate entries via `addMemoryAsset`.
    pub fn makeMemory() ?ResourceProvider {
        const p = c.skz_resource_provider_make_memory() orelse return null;
        return .{ .ptr = p };
    }

    /// Registers a named asset (`Data`) on a provider created with `makeMemory()`.
    pub fn addMemoryAsset(self: ResourceProvider, name: [:0]const u8, asset: data_mod.Data) void {
        c.skz_resource_provider_memory_add(self.ptr, name.ptr, asset.ptr);
    }

    pub fn clone(self: ResourceProvider) ResourceProvider {
        c.skz_resource_provider_ref(self.ptr);
        return .{ .ptr = self.ptr };
    }

    pub fn deinit(self: *ResourceProvider) void {
        c.skz_resource_provider_unref(self.ptr);
        self.* = undefined;
    }
};

/// Parsed SVG document tree (`SkSVGDOM`).
pub const SvgDom = struct {
    ptr: *c.SkzSvgDom,

    pub fn fromBytes(xml: []const u8, font_mgr: ?text_mod.FontMgr) error{SvgParseFailed}!SvgDom {
        return fromBytesWithResources(xml, font_mgr, null);
    }

    pub fn fromBytesWithResources(xml: []const u8, font_mgr: ?text_mod.FontMgr, rp: ?ResourceProvider) error{SvgParseFailed}!SvgDom {
        if (xml.len == 0) return error.SvgParseFailed;
        const p = c.skz_svg_dom_make_from_bytes_with_resources(
            xml.ptr,
            xml.len,
            if (font_mgr) |fm| fm.ptr else null,
            if (rp) |r| r.ptr else null,
        ) orelse return error.SvgParseFailed;
        return .{ .ptr = p };
    }

    pub fn setContainerSize(self: SvgDom, width: f32, height: f32) void {
        c.skz_svg_dom_set_container_size(self.ptr, width, height);
    }

    pub fn containerSize(self: SvgDom) math.Size {
        return c.skz_svg_dom_get_container_size(self.ptr);
    }

    pub fn intrinsicSize(self: SvgDom, viewport: math.Size, dpi: f32) math.Size {
        return c.skz_svg_dom_intrinsic_size(self.ptr, viewport, dpi);
    }

    pub fn hasNodeById(self: SvgDom, id: [:0]const u8) bool {
        return c.skz_svg_dom_has_node_by_id(self.ptr, id.ptr);
    }

    pub fn render(self: SvgDom, canvas: canvas_mod.Canvas) void {
        c.skz_svg_dom_render(self.ptr, canvas.ptr);
    }

    pub fn renderNode(self: SvgDom, canvas: canvas_mod.Canvas, id: [:0]const u8) void {
        c.skz_svg_dom_render_node(self.ptr, canvas.ptr, id.ptr);
    }

    pub fn clone(self: SvgDom) SvgDom {
        c.skz_svg_dom_ref(self.ptr);
        return .{ .ptr = self.ptr };
    }

    pub fn deinit(self: *SvgDom) void {
        c.skz_svg_dom_unref(self.ptr);
        self.* = undefined;
    }
};

/// Canvas that records Skia draw calls directly into SVG XML (`SkSVGCanvas`).
pub const SvgCanvas = struct {
    ptr: ?*c.SkzSvgCanvas,
    stream: data_mod.DynamicMemoryWStream,

    pub fn init(bounds: math.Rect, flags: u32) error{SvgCanvasFailed}!SvgCanvas {
        var stream = data_mod.DynamicMemoryWStream.init();
        const p = c.skz_svg_canvas_make(bounds, stream.ptr, flags) orelse {
            stream.deinit();
            return error.SvgCanvasFailed;
        };
        return .{ .ptr = p, .stream = stream };
    }

    pub fn canvas(self: SvgCanvas) canvas_mod.Canvas {
        return .{ .ptr = c.skz_svg_canvas_as_canvas(self.ptr.?) };
    }

    /// Flushes the XML closing tags and returns the complete SVG document as `Data`.
    pub fn finish(self: *SvgCanvas) data_mod.Data {
        if (self.ptr) |p| {
            c.skz_svg_canvas_destroy(p);
            self.ptr = null;
        }
        return self.stream.detachAsData();
    }

    pub fn deinit(self: *SvgCanvas) void {
        if (self.ptr) |p| {
            c.skz_svg_canvas_destroy(p);
            self.ptr = null;
        }
        self.stream.deinit();
        self.* = undefined;
    }
};
