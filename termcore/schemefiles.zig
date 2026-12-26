// SPDX-License-Identifier: LGPL-2.1-or-later WITH Simple-Library-Usage-exception
//! Optional: colour schemes of your own, read from TOML files. Like `options`, it needs toml-zig.
//!
//! A scheme is one file, `NAME.toml`:
//!
//! ```toml
//! name = "my-scheme"        # optional: the file's name without ".toml" is used when it is missing
//! background = "#101010"
//! foreground = "#d0d0d0"
//! ansi = [                  # exactly 16: normal 0-7, then bright 8-15
//!   "#000000", "#cc0000", "#00cc00", "#cccc00", "#0000cc", "#cc00cc", "#00cccc", "#cccccc",
//!   "#555555", "#ff5555", "#55ff55", "#ffff55", "#5555ff", "#ff55ff", "#55ffff", "#ffffff",
//! ]
//! ```
//!
//! A `Catalog` holds the schemes read, and looks a name up in them before the built-in ones, so a
//! file named like a built-in scheme replaces it. Load the directories lowest precedence first: a
//! later scheme of the same name (any case) wins. `loadStandard` does this for the standard places,
//! `loadDir` for any directory.
//!
//! Nothing here reads `$HOME`. A program that runs as root and must not trust a user's files before
//! login gives `userDir` the user's home itself, or reads each file with the user's rights and hands
//! the bytes to `Catalog.addSource`.
//!
//! A file that is too large, is not valid TOML or does not follow the shape above is refused whole:
//! nothing of it is used.

const std = @import("std");
const toml = @import("toml");
const schemes = @import("schemes.zig");

const log = std.log.scoped(.schemefiles);

pub const Scheme = schemes.Scheme;

/// A larger file is refused. A real one is about 500 bytes.
pub const max_file_bytes = 4096;
pub const max_name_len = 48;
/// The most custom schemes a catalog keeps; more files in the directories are skipped.
pub const max_schemes = 256;

/// Where the system's schemes live, lowest precedence first: a distribution's, then the administrator's.
pub const system_dirs = [_][]const u8{ "/usr/share/dkterm/schemes", "/etc/dkterm/schemes" };

pub const ParseError = error{
    /// More than `max_file_bytes`.
    TooLarge,
    /// Not valid TOML (including a repeated key).
    NotToml,
    /// No `name` and no file name to take one from, or one that is empty, too long, or has anything
    /// but letters, digits, `-` and `_`.
    BadName,
    /// `background`, `foreground` or `ansi` is missing or has the wrong type.
    MissingField,
    /// A colour that is not `#rrggbb` (or `rrggbb`).
    BadColor,
    /// `ansi` does not have exactly 16 colours.
    WrongColorCount,
    OutOfMemory,
};

/// A scheme read from a file; it owns nothing.
pub const Custom = struct {
    name_buf: [max_name_len]u8 = undefined,
    name_len: u8 = 0,
    scheme: Scheme,

    pub fn name(self: *const Custom) []const u8 {
        return self.name_buf[0..self.name_len];
    }
};

/// `#rrggbb` or `rrggbb`, nothing else.
pub fn parseColor(text: []const u8) ?u24 {
    const hex = if (text.len > 0 and text[0] == '#') text[1..] else text;
    if (hex.len != 6) return null;
    for (hex) |c| if (!std.ascii.isHex(c)) return null;
    return std.fmt.parseInt(u24, hex, 16) catch null;
}

fn validName(text: []const u8) bool {
    if (text.len == 0 or text.len > max_name_len) return false;
    for (text) |c| if (!std.ascii.isAlphanumeric(c) and c != '-' and c != '_') return false;
    return true;
}

/// Reads one scheme from `source`. `file_stem` names it when the file has no `name`. `diag`, if given,
/// says where the TOML is wrong.
pub fn parse(gpa: std.mem.Allocator, source: []const u8, file_stem: ?[]const u8, diag: ?*toml.Diagnostic) ParseError!Custom {
    if (source.len > max_file_bytes) return error.TooLarge;
    var doc = toml.Document.parse(gpa, source, .{ .max_bytes = max_file_bytes }, diag) catch |e| switch (e) {
        error.OutOfMemory => return error.OutOfMemory,
        else => return error.NotToml,
    };
    defer doc.deinit();
    const root = doc.root;

    const wanted = root.getString("name") orelse file_stem orelse return error.BadName;
    if (!validName(wanted)) return error.BadName;

    const bg = parseColor(root.getString("background") orelse return error.MissingField) orelse return error.BadColor;
    const fg = parseColor(root.getString("foreground") orelse return error.MissingField) orelse return error.BadColor;
    const list = root.getArray("ansi") orelse return error.MissingField;
    if (list.items.items.len != 16) return error.WrongColorCount;

    var out: Custom = .{ .scheme = .{ .background = bg, .foreground = fg, .ansi = undefined } };
    for (list.items.items, 0..) |item, i| {
        const text = switch (item) {
            .string => |s| s,
            else => return error.BadColor,
        };
        out.scheme.ansi[i] = parseColor(text) orelse return error.BadColor;
    }
    @memcpy(out.name_buf[0..wanted.len], wanted);
    out.name_len = @intCast(wanted.len);
    return out;
}

/// `$XDG_CONFIG_HOME/dkterm/schemes`, or `HOME/.config/dkterm/schemes` when that is unset or not an
/// absolute path. Null when neither gives an absolute path, or `buf` is too small. The caller passes
/// the values: this never reads the environment.
pub fn userDir(buf: []u8, home: ?[]const u8, xdg_config_home: ?[]const u8) ?[]const u8 {
    if (xdg_config_home) |x| if (x.len > 0 and x[0] == '/')
        return std.fmt.bufPrint(buf, "{s}/dkterm/schemes", .{std.mem.trimEnd(u8, x, "/")}) catch null;
    if (home) |h| if (h.len > 0 and h[0] == '/')
        return std.fmt.bufPrint(buf, "{s}/.config/dkterm/schemes", .{std.mem.trimEnd(u8, h, "/")}) catch null;
    return null;
}

/// The schemes read from files, and the lookup that tries them before the built-in ones.
pub const Catalog = struct {
    gpa: std.mem.Allocator,
    items: std.ArrayList(Custom) = .empty,

    pub fn init(gpa: std.mem.Allocator) Catalog {
        return .{ .gpa = gpa };
    }

    pub fn deinit(self: *Catalog) void {
        self.items.deinit(self.gpa);
    }

    /// Adds a scheme, replacing the one of the same name (any case) if there is one.
    pub fn add(self: *Catalog, custom: Custom) error{ OutOfMemory, TooMany }!void {
        for (self.items.items) |*have| {
            if (std.ascii.eqlIgnoreCase(have.name(), custom.name())) {
                have.* = custom;
                return;
            }
        }
        if (self.items.items.len >= max_schemes) return error.TooMany;
        try self.items.append(self.gpa, custom);
    }

    /// Reads one file's bytes and adds the scheme.
    pub fn addSource(self: *Catalog, source: []const u8, file_stem: ?[]const u8, diag: ?*toml.Diagnostic) (ParseError || error{TooMany})!void {
        try self.add(try parse(self.gpa, source, file_stem, diag));
    }

    /// The scheme of that name from a file, if there is one.
    pub fn find(self: *const Catalog, name: []const u8) ?Scheme {
        for (self.items.items) |c| if (std.ascii.eqlIgnoreCase(c.name(), name)) return c.scheme;
        return null;
    }

    /// Files first, then the built-in schemes; a name that is neither gives the default.
    pub fn scheme(self: *const Catalog, name: []const u8) Scheme {
        return self.find(name) orelse schemes.scheme(name);
    }

    /// Reads every `*.toml` file of `dir_path` (an absolute path) in name order. A directory that is
    /// not there is not an error. A file that cannot be read or does not parse is skipped and logged.
    /// Only regular files count: a link or a directory is passed over. Returns how many schemes were added.
    pub fn loadDir(self: *Catalog, io: std.Io, dir_path: []const u8) usize {
        var dir = std.Io.Dir.openDirAbsolute(io, dir_path, .{ .iterate = true, .follow_symlinks = false }) catch |e| {
            if (e != error.FileNotFound and e != error.NotDir) log.warn("{s}: cannot open ({s})", .{ dir_path, @errorName(e) });
            return 0;
        };
        defer dir.close(io);

        var names: std.ArrayList([]u8) = .empty;
        defer {
            for (names.items) |n| self.gpa.free(n);
            names.deinit(self.gpa);
        }
        var it = dir.iterate();
        while (it.next(io) catch |e| {
            log.warn("{s}: cannot list ({s})", .{ dir_path, @errorName(e) });
            return 0;
        }) |entry| {
            if (entry.kind != .file or !std.mem.endsWith(u8, entry.name, ".toml")) continue;
            if (names.items.len >= max_schemes) {
                log.warn("{s}: more than {d} files; the rest are skipped", .{ dir_path, max_schemes });
                break;
            }
            const copy = self.gpa.dupe(u8, entry.name) catch return 0;
            names.append(self.gpa, copy) catch {
                self.gpa.free(copy);
                return 0;
            };
        }
        std.mem.sort([]u8, names.items, {}, nameLess);

        var added: usize = 0;
        for (names.items) |file| {
            const bytes = dir.readFileAlloc(io, file, self.gpa, .limited(max_file_bytes + 1)) catch |e| {
                log.warn("{s}/{s}: not used ({s})", .{ dir_path, file, @errorName(e) });
                continue;
            };
            defer self.gpa.free(bytes);
            var diag: toml.Diagnostic = .{};
            self.addSource(bytes, file[0 .. file.len - ".toml".len], &diag) catch |e| {
                if (e == error.NotToml)
                    log.warn("{s}/{s}: not used (not valid TOML, {d}:{d}: {s})", .{ dir_path, file, diag.line, diag.column, diag.message })
                else
                    log.warn("{s}/{s}: not used ({s})", .{ dir_path, file, @errorName(e) });
                continue;
            };
            added += 1;
        }
        return added;
    }

    /// `system_dirs`, then `user_dir` if given (see `userDir`): the user's schemes win.
    pub fn loadStandard(self: *Catalog, io: std.Io, user_dir: ?[]const u8) usize {
        var n: usize = 0;
        for (system_dirs) |d| n += self.loadDir(io, d);
        if (user_dir) |d| n += self.loadDir(io, d);
        return n;
    }
};

fn nameLess(_: void, a: []u8, b: []u8) bool {
    return std.mem.lessThan(u8, a, b);
}

// ---- tests ---------------------------------------------------------------

const testing = std.testing;

const good =
    \\name = "Mine"
    \\background = "#101010"
    \\foreground = "d0d0d0"
    \\ansi = ["#000000", "#cc0000", "#00cc00", "#cccc00", "#0000cc", "#cc00cc", "#00cccc", "#cccccc",
    \\        "#555555", "#ff5555", "#55ff55", "#ffff55", "#5555ff", "#ff55ff", "#55ffff", "#ffffff"]
    \\
;

test "a scheme file is read" {
    const c = try parse(testing.allocator, good, null, null);
    try testing.expectEqualStrings("Mine", c.name());
    try testing.expectEqual(@as(u24, 0x101010), c.scheme.background);
    try testing.expectEqual(@as(u24, 0xD0D0D0), c.scheme.foreground);
    try testing.expectEqual(@as(u24, 0xCC0000), c.scheme.ansi[1]);
    try testing.expectEqual(@as(u24, 0xFFFFFF), c.scheme.ansi[15]);
}

test "the file's name stands in for a missing name" {
    const no_name = good["name = \"Mine\"\n".len..];
    const c = try parse(testing.allocator, no_name, "from-file", null);
    try testing.expectEqualStrings("from-file", c.name());
    try testing.expectError(error.BadName, parse(testing.allocator, no_name, null, null));
}

test "a bad file is refused whole, with the reason" {
    const a = testing.allocator;
    const head = "background = \"#000000\"\nforeground = \"#ffffff\"\n";
    const ansi16 = "ansi = [\"#000000\", \"#000000\", \"#000000\", \"#000000\", \"#000000\", \"#000000\", \"#000000\", \"#000000\", \"#000000\", \"#000000\", \"#000000\", \"#000000\", \"#000000\", \"#000000\", \"#000000\", \"#000000\"]\n";
    // Names: empty, a path, a space, too long.
    const too_long: [max_name_len + 1]u8 = @splat('a');
    for ([_][]const u8{ "", "../x", "a b", &too_long, "ü" }) |bad|
        try testing.expectError(error.BadName, parse(a, head ++ ansi16, bad, null));
    try testing.expectError(error.NotToml, parse(a, "background = ", "x", null));
    try testing.expectError(error.NotToml, parse(a, head ++ head ++ ansi16, "x", null)); // repeated key
    try testing.expectError(error.NotToml, parse(a, "\xff\xfe", "x", null));
    try testing.expectError(error.MissingField, parse(a, ansi16 ++ "foreground = \"#ffffff\"\n", "x", null));
    try testing.expectError(error.MissingField, parse(a, head, "x", null));
    try testing.expectError(error.MissingField, parse(a, head ++ "ansi = \"#000000\"\n", "x", null));
    try testing.expectError(error.WrongColorCount, parse(a, head ++ "ansi = [\"#000000\"]\n", "x", null));
    try testing.expectError(error.WrongColorCount, parse(a, head ++ "ansi = []\n", "x", null));
    try testing.expectError(error.BadColor, parse(a, "background = \"red\"\nforeground = \"#ffffff\"\n" ++ ansi16, "x", null));
    try testing.expectError(error.BadColor, parse(a, "background = \"#12345\"\nforeground = \"#ffffff\"\n" ++ ansi16, "x", null));
    try testing.expectError(error.BadColor, parse(a, "background = \"#12345g\"\nforeground = \"#ffffff\"\n" ++ ansi16, "x", null));
    try testing.expectError(error.BadColor, parse(a, head ++ "ansi = [1, 2, 3, 4, 5, 6, 7, 8, 9, 10, 11, 12, 13, 14, 15, 16]\n", "x", null));
    try testing.expectError(error.TooLarge, parse(a, head ++ ansi16 ++ "#" ++ &@as([max_file_bytes]u8, @splat('x')), "x", null));
}

test "a catalog tries its files before the built-ins, and a later file wins" {
    var cat = Catalog.init(testing.allocator);
    defer cat.deinit();
    try testing.expectEqual(@as(u24, 0xAA0000), cat.scheme("nope").ansi[1]); // the default
    try cat.addSource(good, null, null);
    try testing.expectEqual(@as(u24, 0x101010), cat.scheme("mine").background);
    try testing.expectEqual(@as(?Scheme, null), cat.find("nord"));
    // A file named like a built-in replaces it.
    try cat.addSource(good["name = \"Mine\"".len..], "Nord", null);
    try testing.expectEqual(@as(u24, 0x101010), cat.scheme("NORD").background);
    // The same name again (any case) replaces, not adds.
    try cat.addSource(good, "x", null);
    try cat.addSource(good["name = \"Mine\"".len..], "MINE", null);
    try testing.expectEqual(@as(usize, 2), cat.items.items.len);
}

test "a catalog holds at most max_schemes" {
    var cat = Catalog.init(testing.allocator);
    defer cat.deinit();
    var c = try parse(testing.allocator, good, null, null);
    for (0..max_schemes) |i| {
        c.name_len = @intCast((std.fmt.bufPrint(&c.name_buf, "s{d}", .{i}) catch unreachable).len);
        try cat.add(c);
    }
    c.name_len = @intCast((std.fmt.bufPrint(&c.name_buf, "one-more", .{}) catch unreachable).len);
    try testing.expectError(error.TooMany, cat.add(c));
    // Replacing one that is there still works when the catalog is full.
    c.name_len = @intCast((std.fmt.bufPrint(&c.name_buf, "s0", .{}) catch unreachable).len);
    try cat.add(c);
}

test "the user's directory comes from what the caller passes" {
    var buf: [128]u8 = undefined;
    try testing.expectEqualStrings("/x/dkterm/schemes", userDir(&buf, "/home/a", "/x/").?);
    try testing.expectEqualStrings("/home/a/.config/dkterm/schemes", userDir(&buf, "/home/a/", null).?);
    try testing.expectEqualStrings("/home/a/.config/dkterm/schemes", userDir(&buf, "/home/a", "").?);
    try testing.expectEqualStrings("/home/a/.config/dkterm/schemes", userDir(&buf, "/home/a", "relative").?);
    try testing.expectEqual(@as(?[]const u8, null), userDir(&buf, null, null));
    try testing.expectEqual(@as(?[]const u8, null), userDir(&buf, "home", null));
    var tiny: [4]u8 = undefined;
    try testing.expectEqual(@as(?[]const u8, null), userDir(&tiny, "/home/a", null));
}

test "a directory is read in name order, and what is wrong in it is skipped" {
    const io = testing.io;
    var tmp = testing.tmpDir(.{ .iterate = true });
    defer tmp.cleanup();
    try tmp.dir.writeFile(io, .{ .sub_path = "b.toml", .data = good["name = \"Mine\"\n".len..] });
    try tmp.dir.writeFile(io, .{ .sub_path = "a.toml", .data = good["name = \"Mine\"\n".len..] ++ "# first\n" });
    try tmp.dir.writeFile(io, .{ .sub_path = "broken.toml", .data = "background = " });
    try tmp.dir.writeFile(io, .{ .sub_path = "notes.txt", .data = good });
    const huge_comment: [max_file_bytes + 10]u8 = @splat('x');
    try tmp.dir.writeFile(io, .{ .sub_path = "huge.toml", .data = &huge_comment });
    try tmp.dir.createDir(io, "dir.toml", .default_dir);
    try tmp.dir.symLink(io, "a.toml", "link.toml", .{});

    var path_buf: [std.fs.max_path_bytes]u8 = undefined;
    const n = try tmp.dir.realPath(io, &path_buf);

    var cat = Catalog.init(testing.allocator);
    defer cat.deinit();
    try testing.expectEqual(@as(usize, 2), cat.loadDir(io, path_buf[0..n]));
    try testing.expectEqualStrings("a", cat.items.items[0].name());
    try testing.expectEqualStrings("b", cat.items.items[1].name());
    try testing.expectEqual(@as(usize, 2), cat.items.items.len);
    // A directory that is not there adds nothing.
    try testing.expectEqual(@as(usize, 0), cat.loadDir(io, "/nonexistent-dkterm-dir"));
}
