const std = @import("std");
const c = @import("c.zig");
const math = @import("math.zig");
const color_mod = @import("color.zig");
const canvas_mod = @import("canvas.zig");
const image_mod = @import("image.zig");
const svg_mod = @import("svg.zig");
const text_mod = @import("text.zig");

pub const ResourceProvider = svg_mod.ResourceProvider;

pub const BuilderFlags = struct {
    pub const none: u32 = 0;
    pub const defer_image_loading: u32 = 0x01;
    pub const prefer_embedded_fonts: u32 = 0x02;
};

pub const RenderFlags = struct {
    pub const none: u32 = 0;
    pub const skip_top_level_isolation: u32 = 0x01;
    pub const disable_top_level_clipping: u32 = 0x02;
};

/// Dynamic Lottie slot property controller (`skottie::SlotManager`).
pub const SlotManager = struct {
    ptr: *c.SkzSkottieSlotManager,

    pub fn setColor(self: SlotManager, slot_id: [:0]const u8, col: color_mod.Color) bool {
        return c.skz_skottie_slot_manager_set_color(self.ptr, slot_id.ptr, col.toU32());
    }

    pub fn getColor(self: SlotManager, slot_id: [:0]const u8) ?color_mod.Color {
        var raw: u32 = 0;
        if (!c.skz_skottie_slot_manager_get_color(self.ptr, slot_id.ptr, &raw)) return null;
        return color_mod.Color.fromU32(raw);
    }

    pub fn setScalar(self: SlotManager, slot_id: [:0]const u8, value: f32) bool {
        return c.skz_skottie_slot_manager_set_scalar(self.ptr, slot_id.ptr, value);
    }

    pub fn getScalar(self: SlotManager, slot_id: [:0]const u8) ?f32 {
        var raw: f32 = 0;
        if (!c.skz_skottie_slot_manager_get_scalar(self.ptr, slot_id.ptr, &raw)) return null;
        return raw;
    }

    pub fn setVec2(self: SlotManager, slot_id: [:0]const u8, value: math.Point) bool {
        return c.skz_skottie_slot_manager_set_vec2(self.ptr, slot_id.ptr, value);
    }

    pub fn getVec2(self: SlotManager, slot_id: [:0]const u8) ?math.Point {
        var raw: math.Point = math.Point.zero;
        if (!c.skz_skottie_slot_manager_get_vec2(self.ptr, slot_id.ptr, &raw)) return null;
        return raw;
    }

    pub fn setTextString(self: SlotManager, slot_id: [:0]const u8, utf8: []const u8) bool {
        return c.skz_skottie_slot_manager_set_text_string(self.ptr, slot_id.ptr, utf8.ptr, utf8.len);
    }

    pub fn setImage(self: SlotManager, slot_id: [:0]const u8, img: image_mod.Image) bool {
        return c.skz_skottie_slot_manager_set_image(self.ptr, slot_id.ptr, img.ptr);
    }

    pub fn clone(self: SlotManager) SlotManager {
        c.skz_skottie_slot_manager_ref(self.ptr);
        return .{ .ptr = self.ptr };
    }

    pub fn deinit(self: *SlotManager) void {
        c.skz_skottie_slot_manager_unref(self.ptr);
        self.* = undefined;
    }
};

/// Lottie JSON animation player (`skottie::Animation`).
pub const Animation = struct {
    ptr: *c.SkzSkottieAnimation,

    pub fn fromBytes(json: []const u8, font_mgr: ?text_mod.FontMgr) error{SkottieParseFailed}!Animation {
        if (json.len == 0) return error.SkottieParseFailed;
        const p = c.skz_skottie_make_from_bytes(json.ptr, json.len, if (font_mgr) |fm| fm.ptr else null) orelse
            return error.SkottieParseFailed;
        return .{ .ptr = p };
    }

    pub fn fromBytesWithSlots(json: []const u8, font_mgr: ?text_mod.FontMgr) error{SkottieParseFailed}!struct { animation: Animation, slots: ?SlotManager } {
        if (json.len == 0) return error.SkottieParseFailed;
        var raw_slots: ?*c.SkzSkottieSlotManager = null;
        const p = c.skz_skottie_make_from_bytes_with_slots(json.ptr, json.len, if (font_mgr) |fm| fm.ptr else null, &raw_slots) orelse
            return error.SkottieParseFailed;
        return .{
            .animation = .{ .ptr = p },
            .slots = if (raw_slots) |s| .{ .ptr = s } else null,
        };
    }

    pub const LoadOptions = struct {
        font_mgr: ?text_mod.FontMgr = null,
        resource_provider: ?ResourceProvider = null,
        builder_flags: u32 = BuilderFlags.none,
    };

    /// Full Skottie builder supporting `ResourceProvider`, `BuilderFlags`, `SlotManager`, and optional marker observer callback.
    pub fn fromBytesWithOptions(
        json: []const u8,
        opts: LoadOptions,
        marker_ctx: anytype,
        comptime on_marker: ?fn (@TypeOf(marker_ctx), []const u8, f32, f32) void,
    ) error{SkottieParseFailed}!struct { animation: Animation, slots: ?SlotManager } {
        if (json.len == 0) return error.SkottieParseFailed;
        var raw_slots: ?*c.SkzSkottieSlotManager = null;
        const Ctx = @TypeOf(marker_ctx);
        var state = marker_ctx;
        const cb: ?c.SkzSkottieMarkerFn = if (on_marker) |func| struct {
            fn call(raw_ctx: ?*anyopaque, name: [*:0]const u8, t0: f32, t1: f32) callconv(.c) void {
                const ctx_ptr: *Ctx = @ptrCast(@alignCast(raw_ctx.?));
                func(ctx_ptr.*, std.mem.span(name), t0, t1);
            }
        }.call else null;
        const p = c.skz_skottie_make_from_bytes_ex(
            json.ptr,
            json.len,
            if (opts.font_mgr) |fm| fm.ptr else null,
            if (opts.resource_provider) |r| r.ptr else null,
            opts.builder_flags,
            if (cb != null) @ptrCast(&state) else null,
            cb,
            &raw_slots,
        ) orelse return error.SkottieParseFailed;
        return .{
            .animation = .{ .ptr = p },
            .slots = if (raw_slots) |s| .{ .ptr = s } else null,
        };
    }

    pub fn duration(self: Animation) f64 {
        return c.skz_skottie_duration(self.ptr);
    }

    pub fn fps(self: Animation) f64 {
        return c.skz_skottie_fps(self.ptr);
    }

    pub fn inPoint(self: Animation) f64 {
        return c.skz_skottie_in_point(self.ptr);
    }

    pub fn outPoint(self: Animation) f64 {
        return c.skz_skottie_out_point(self.ptr);
    }

    pub fn size(self: Animation) math.Size {
        return c.skz_skottie_size(self.ptr);
    }

    /// Seeks to normalized progress `t` in `[0.0, 1.0]`.
    pub fn seek(self: Animation, normalized_t: f32) void {
        c.skz_skottie_seek(self.ptr, normalized_t);
    }

    /// Seeks to normalized progress `t` and returns the dirty bounding `Rect` invalidated by this frame change.
    pub fn seekWithInvalidation(self: Animation, normalized_t: f32) math.Rect {
        return c.skz_skottie_seek_with_invalidation(self.ptr, normalized_t);
    }

    pub fn seekFrame(self: Animation, frame: f64) void {
        c.skz_skottie_seek_frame(self.ptr, frame);
    }

    pub fn seekFrameWithInvalidation(self: Animation, frame: f64) math.Rect {
        return c.skz_skottie_seek_frame_with_invalidation(self.ptr, frame);
    }

    pub fn seekFrameTime(self: Animation, seconds: f64) void {
        c.skz_skottie_seek_frame_time(self.ptr, seconds);
    }

    pub fn render(self: Animation, canvas: canvas_mod.Canvas, dst: ?math.Rect, flags: u32) void {
        c.skz_skottie_render(self.ptr, canvas.ptr, if (dst) |*r| r else null, flags);
    }

    pub fn clone(self: Animation) Animation {
        c.skz_skottie_ref(self.ptr);
        return .{ .ptr = self.ptr };
    }

    pub fn deinit(self: *Animation) void {
        c.skz_skottie_unref(self.ptr);
        self.* = undefined;
    }
};
