//! A small RPG quest state machine, written to explore Zig. This file is itself
//! the `Quest` struct.
//!
//! Rule IDs such as R5 refer to the contract in the repository's `CLAUDE.md`.

const std = @import("std");
const Quest = @This();

/// Borrowed: the quest stores a slice, so the caller must keep the text alive.
name: []const u8,
/// Read this freely, but change it only through the functions below. Zig has no
/// private fields, so nothing enforces that, or the use of `init`.
state: State = .{ .normal = .unknown }, // R2

/// Normal progress, in order (R3). There is no `botched`, so passing it to
/// `setState` does not compile (R6).
pub const Progress = enum {
    unknown,
    mentioned,
    accepted,
    achieved,
    completed,

    fn next(progress: Progress) ?Progress {
        return switch (progress) {
            .unknown => .mentioned,
            .mentioned => .accepted,
            .accepted => .achieved,
            .achieved => .completed,
            .completed => null,
        };
    }
};

/// A botched quest carries the progress to return to (R4, R8).
pub const State = union(enum) {
    normal: Progress,
    botched: Progress,
};

/// Why an operation was rejected (R14). The quest is unchanged (R13).
pub const Rejection = error{ Botched, NotBotched, Completed, NotNextStep };

/// Creates an unknown quest. The name must not be empty or only whitespace (R1).
pub fn init(name: []const u8) error{BlankName}!Quest {
    if (std.mem.trim(u8, name, &std.ascii.whitespace).len == 0) return error.BlankName;
    return .{ .name = name };
}

/// Advances to `target`, which must be exactly one step ahead (R5).
pub fn setState(quest: *Quest, target: Progress) Rejection!void {
    switch (quest.state) {
        .botched => return error.Botched,
        .normal => |current| {
            const next = current.next() orelse return error.Completed;
            if (target != next) return error.NotNextStep;
            quest.state = .{ .normal = next };
        },
    }
}

/// Botches the quest, keeping its progress (R7, R8).
pub fn botch(quest: *Quest) Rejection!void {
    switch (quest.state) {
        .botched => return error.Botched,
        .normal => |progress| {
            if (progress == .completed) return error.Completed;
            // `progress` is a copy. Reading `quest.state.normal` here instead would
            // be a bug: the tag changes to `botched` before the payload is read.
            quest.state = .{ .botched = progress };
        },
    }
}

/// Restores the progress from before the quest was botched (R10).
pub fn unbotch(quest: *Quest) Rejection!void {
    switch (quest.state) {
        .botched => |progress| quest.state = .{ .normal = progress },
        .normal => return error.NotBotched,
    }
}
