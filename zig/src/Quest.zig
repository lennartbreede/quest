//! A named quest and its state. This file is itself the `Quest` struct.
//!
//! Create quests with `init` and change them only through `setState`, `botch`,
//! and `unbotch`. Zig has no private fields, so nothing stops a caller from
//! assigning `status` directly and bypassing the rules.

const std = @import("std");

const Quest = @This();

/// Not empty. Borrowed: the caller keeps the text alive and unchanged for as
/// long as the quest, or any copy of it, is in use.
name: []const u8,
/// Read this through `state`.
status: Status,

/// The normal states, in order. `setState` accepts only these, so asking for
/// "botched" does not compile.
pub const Progress = enum { unknown, mentioned, accepted, achieved, completed };

/// Everything that a caller can observe.
pub const State = enum { unknown, mentioned, accepted, achieved, completed, botched };

/// The progress of a quest that can still advance or be botched.
pub const Unfinished = enum {
    unknown,
    mentioned,
    accepted,
    achieved,

    fn next(current: Unfinished) Progress {
        return switch (current) {
            .unknown => .mentioned,
            .mentioned => .accepted,
            .accepted => .achieved,
            .achieved => .completed,
        };
    }
};

/// A botched quest carries the progress to return to. A quest that is both
/// botched and completed cannot be expressed.
pub const Status = union(enum) {
    in_progress: Unfinished,
    botched: Unfinished,
    completed,
};

pub const InitError = error{EmptyName};
pub const SetStateError = error{ Botched, Completed, NotNextState };
pub const BotchError = error{ AlreadyBotched, Completed };
pub const UnbotchError = error{ NotBotched, Completed };

/// Creates a quest in the unknown state.
pub fn init(name: []const u8) InitError!Quest {
    if (name.len == 0) return error.EmptyName;
    return .{ .name = name, .status = .{ .in_progress = .unknown } };
}

pub fn state(quest: Quest) State {
    return switch (quest.status) {
        .in_progress => |current| switch (current) {
            .unknown => .unknown,
            .mentioned => .mentioned,
            .accepted => .accepted,
            .achieved => .achieved,
        },
        .botched => .botched,
        .completed => .completed,
    };
}

/// Advances to `target`, which must be the state right after the current one.
/// On error the quest is unchanged.
pub fn setState(quest: *Quest, target: Progress) SetStateError!void {
    const current = switch (quest.status) {
        .in_progress => |current| current,
        .botched => return error.Botched,
        .completed => return error.Completed,
    };
    if (target != current.next()) return error.NotNextState;
    quest.status = switch (target) {
        .unknown => unreachable, // Never the next state.
        .mentioned => .{ .in_progress = .mentioned },
        .accepted => .{ .in_progress = .accepted },
        .achieved => .{ .in_progress = .achieved },
        .completed => .completed,
    };
}

/// Botches the quest and remembers its progress. On error the quest is
/// unchanged.
pub fn botch(quest: *Quest) BotchError!void {
    // The capture copies the payload before the assignment. Writing
    // `quest.status = .{ .botched = quest.status.in_progress }` instead would
    // change the active tag first, and then read a field that is not active.
    switch (quest.status) {
        .in_progress => |current| quest.status = .{ .botched = current },
        .botched => return error.AlreadyBotched,
        .completed => return error.Completed,
    }
}

/// Restores the progress from before the quest was botched. On error the quest
/// is unchanged.
pub fn unbotch(quest: *Quest) UnbotchError!void {
    switch (quest.status) {
        .in_progress => return error.NotBotched,
        .botched => |previous| quest.status = .{ .in_progress = previous },
        .completed => return error.Completed,
    }
}

// Every compilation that uses `Quest` also checks the rules.
comptime {
    _ = @import("proof.zig");
}

const testing = std.testing;

/// Builds a quest through the public operations only.
fn questAt(progress: Progress) !Quest {
    var quest = try init("Test");
    for (std.enums.values(Progress)[1..]) |step| {
        if (@backingInt(step) > @backingInt(progress)) break;
        try quest.setState(step);
    }
    return quest;
}

fn expectRejected(expected: anyerror, before: Quest, after: Quest, result: anyerror!void) !void {
    try testing.expectError(expected, result);
    try testing.expectEqualDeep(before, after);
}

const unfinished = [_]Progress{ .unknown, .mentioned, .accepted, .achieved };

test "R1, R2: a new quest has its name and is unknown" {
    const quest = try init("Find the ring");
    try testing.expectEqualStrings("Find the ring", quest.name);
    try testing.expectEqual(.unknown, quest.state());
}

test "R1: an empty name is rejected" {
    try testing.expectError(error.EmptyName, init(""));
}

test "R3, R5: normal progression visits every state in order" {
    var quest = try init("Test");
    try quest.setState(.mentioned);
    try testing.expectEqual(.mentioned, quest.state());
    try quest.setState(.accepted);
    try testing.expectEqual(.accepted, quest.state());
    try quest.setState(.achieved);
    try testing.expectEqual(.achieved, quest.state());
    try quest.setState(.completed);
    try testing.expectEqual(.completed, quest.state());
}

test "R5, R13, R14: skipped, backward, and same-state transitions are rejected" {
    for (unfinished) |from| {
        for (std.enums.values(Progress)) |target| {
            if (@as(u8, @backingInt(target)) == @as(u8, @backingInt(from)) + 1) continue;
            const before = try questAt(from);
            var quest = before;
            const result = quest.setState(target);
            try expectRejected(error.NotNextState, before, quest, result);
        }
    }
}

test "R4, R7, R8, R10: botching and unbotching restores the exact state" {
    for (unfinished) |progress| {
        const before = try questAt(progress);
        var quest = before;
        try quest.botch();
        try testing.expectEqual(.botched, quest.state());
        try quest.unbotch();
        try testing.expectEqualDeep(before, quest);
    }
}

test "R10: a recovered quest can progress and be botched again" {
    var quest = try questAt(.accepted);
    try quest.botch();
    try quest.unbotch();
    try quest.setState(.achieved);
    try quest.botch();
    try quest.unbotch();
    try testing.expectEqual(.achieved, quest.state());
}

test "R9, R13: a botched quest cannot advance" {
    for (unfinished) |progress| {
        for (std.enums.values(Progress)) |target| {
            var quest = try questAt(progress);
            try quest.botch();
            const before = quest;
            const result = quest.setState(target);
            try expectRejected(error.Botched, before, quest, result);
        }
    }
}

test "R11, R13: botching twice is rejected and keeps the progress" {
    for (unfinished) |progress| {
        var quest = try questAt(progress);
        const original = quest;
        try quest.botch();
        const before = quest;
        const result = quest.botch();
        try expectRejected(error.AlreadyBotched, before, quest, result);
        try quest.unbotch();
        try testing.expectEqualDeep(original, quest);
    }
}

test "R11, R13: unbotching is rejected when not botched, before and after a botch" {
    for (unfinished) |progress| {
        const before = try questAt(progress);
        var quest = before;
        const never_botched = quest.unbotch();
        try expectRejected(error.NotBotched, before, quest, never_botched);
        try quest.botch();
        try quest.unbotch();
        const previously_botched = quest.unbotch();
        try expectRejected(error.NotBotched, before, quest, previously_botched);
    }
}

test "R12, R13: a completed quest rejects every operation" {
    const before = try questAt(.completed);
    var quest = before;
    for (std.enums.values(Progress)) |target| {
        const result = quest.setState(target);
        try expectRejected(error.Completed, before, quest, result);
    }
    const botched = quest.botch();
    try expectRejected(error.Completed, before, quest, botched);
    const unbotched = quest.unbotch();
    try expectRejected(error.Completed, before, quest, unbotched);
}

test "quests are independent, including copies" {
    var first = try init("First");
    var second = try init("Second");
    try first.setState(.mentioned);
    try second.botch();
    try testing.expectEqual(.mentioned, first.state());
    try testing.expectEqual(.botched, second.state());

    var copy = first;
    try copy.setState(.accepted);
    try testing.expectEqual(.mentioned, first.state());
}
