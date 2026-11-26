const std = @import("std");
const c = @import("c.zig");

/// Immutable, reference-counted byte buffer (`SkData`).
pub const Data = struct {
    ptr: *c.SkzData,

    pub fn empty() Data {
        return .{ .ptr = c.skz_data_new_empty() };
    }

    pub fn fromBytes(slice: []const u8) error{OutOfMemory}!Data {
        const p = c.skz_data_new_with_copy(if (slice.len == 0) null else slice.ptr, slice.len) orelse
            return error.OutOfMemory;
        return .{ .ptr = p };
    }

    pub fn fromFile(path: [:0]const u8) error{FileNotFound}!Data {
        const p = c.skz_data_new_from_file(path.ptr) orelse return error.FileNotFound;
        return .{ .ptr = p };
    }

    pub fn len(self: Data) usize {
        return c.skz_data_size(self.ptr);
    }

    /// Borrows the underlying immutable bytes. Valid while this `Data` is alive.
    pub fn bytes(self: Data) []const u8 {
        const n = c.skz_data_size(self.ptr);
        if (n == 0) return &.{};
        const raw = c.skz_data_bytes(self.ptr) orelse return &.{};
        return raw[0..n];
    }

    pub fn clone(self: Data) Data {
        c.skz_data_ref(self.ptr);
        return .{ .ptr = self.ptr };
    }

    pub fn deinit(self: *Data) void {
        c.skz_data_unref(self.ptr);
        self.* = undefined;
    }
};

/// Read-only in-memory stream (`SkMemoryStream`).
pub const MemoryStream = struct {
    ptr: *c.SkzMemoryStream,

    pub fn fromBytes(bytes: []const u8) error{OutOfMemory}!MemoryStream {
        const p = c.skz_memory_stream_new_with_copy(if (bytes.len == 0) null else bytes.ptr, bytes.len) orelse
            return error.OutOfMemory;
        return .{ .ptr = p };
    }

    pub fn fromData(data: Data) error{OutOfMemory}!MemoryStream {
        const p = c.skz_memory_stream_new_from_data(data.ptr) orelse return error.OutOfMemory;
        return .{ .ptr = p };
    }

    pub fn len(self: MemoryStream) usize {
        return c.skz_memory_stream_get_length(self.ptr);
    }

    pub fn position(self: MemoryStream) usize {
        return c.skz_memory_stream_get_position(self.ptr);
    }

    pub fn read(self: MemoryStream, buf: []u8) usize {
        if (buf.len == 0) return 0;
        return c.skz_memory_stream_read(self.ptr, buf.ptr, buf.len);
    }

    pub fn rewind(self: MemoryStream) bool {
        return c.skz_memory_stream_rewind(self.ptr);
    }

    pub fn deinit(self: *MemoryStream) void {
        c.skz_memory_stream_destroy(self.ptr);
        self.* = undefined;
    }
};

/// Growable in-memory write stream (`SkDynamicMemoryWStream`).
pub const DynamicMemoryWStream = struct {
    ptr: *c.SkzDynamicWStream,

    pub fn init() DynamicMemoryWStream {
        return .{ .ptr = c.skz_dynamic_wstream_new() };
    }

    pub fn write(self: DynamicMemoryWStream, bytes: []const u8) bool {
        if (bytes.len == 0) return true;
        return c.skz_dynamic_wstream_write(self.ptr, bytes.ptr, bytes.len);
    }

    pub fn bytesWritten(self: DynamicMemoryWStream) usize {
        return c.skz_dynamic_wstream_bytes_written(self.ptr);
    }

    /// Transfers written bytes into an owned `Data` and resets the stream.
    pub fn detachAsData(self: DynamicMemoryWStream) Data {
        return .{ .ptr = c.skz_dynamic_wstream_detach_as_data(self.ptr) };
    }

    pub fn copyTo(self: DynamicMemoryWStream, dst: []u8) void {
        std.debug.assert(dst.len >= self.bytesWritten());
        if (self.bytesWritten() == 0) return;
        c.skz_dynamic_wstream_copy_to(self.ptr, dst.ptr);
    }

    pub fn reset(self: DynamicMemoryWStream) void {
        c.skz_dynamic_wstream_reset(self.ptr);
    }

    pub fn deinit(self: *DynamicMemoryWStream) void {
        c.skz_dynamic_wstream_destroy(self.ptr);
        self.* = undefined;
    }
};
