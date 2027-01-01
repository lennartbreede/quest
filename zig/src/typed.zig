//! Experiment: a typestate quest, whose status is part of its type. Rejected
//! operations do not compile. The conventional alternative is `Quest`, which
//! checks at run time and so also works when the status depends on input.
//!
//! Zig has no move semantics, so an operation cannot invalidate the old value.
//! A caller can keep a stale quest and take a second, conflicting path from it.
//! Nor are there private fields: a struct literal such as
//! `TypedQuest(.completed){ .name = "" }` bypasses `init`.

const std = @import("std");
const Quest = @import("Quest.zig");

pub const Unknown = TypedQuest(.{ .in_progress = .unknown });

/// Creates a quest in the unknown state. The name is borrowed, as in `Quest`.
pub fn init(name: []const u8) Quest.InitError!Unknown {
    const quest = try Quest.init(name);
    return .{ .name = quest.name };
}

/// A quest whose status is known at compile time. It stores only its name.
pub fn TypedQuest(comptime status: Quest.Status) type {
    return struct {
        name: []const u8,

        const Self = @This();

        pub fn state(_: Self) Quest.State {
            return comptime at(status).state();
        }

        pub fn setState(quest: Self, comptime target: Quest.Progress) AfterSetState(status, target) {
            return .{ .name = quest.name };
        }

        pub fn botch(quest: Self) AfterBotch(status) {
            return .{ .name = quest.name };
        }

        pub fn unbotch(quest: Self) AfterUnbotch(status) {
            return .{ .name = quest.name };
        }
    };
}

// These compute a return type by running the ordinary `Quest` operations during
// compilation, so the rules are written only once.

fn AfterSetState(comptime status: Quest.Status, comptime target: Quest.Progress) type {
    var quest = at(status);
    quest.setState(target) catch |err|
        @compileError("setState(." ++ @tagName(target) ++ ") rejected: " ++ @errorName(err));
    return TypedQuest(quest.status);
}

fn AfterBotch(comptime status: Quest.Status) type {
    var quest = at(status);
    quest.botch() catch |err| @compileError("botch() rejected: " ++ @errorName(err));
    return TypedQuest(quest.status);
}

fn AfterUnbotch(comptime status: Quest.Status) type {
    var quest = at(status);
    quest.unbotch() catch |err| @compileError("unbotch() rejected: " ++ @errorName(err));
    return TypedQuest(quest.status);
}

fn at(status: Quest.Status) Quest {
    return .{ .name = "Compile time", .status = status };
}

const testing = std.testing;

test "R1, R2: a new typed quest has its name and is unknown" {
    const quest = try init("Find the ring");
    try testing.expectEqualStrings("Find the ring", quest.name);
    try testing.expectEqual(.unknown, quest.state());
    try testing.expectError(error.EmptyName, init(""));
}

test "R3, R5: every step changes the type" {
    const unknown = try init("Test");
    const mentioned = unknown.setState(.mentioned);
    const accepted = mentioned.setState(.accepted);
    const achieved = accepted.setState(.achieved);
    const completed = achieved.setState(.completed);
    try testing.expectEqual(.mentioned, mentioned.state());
    try testing.expectEqual(.accepted, accepted.state());
    try testing.expectEqual(.achieved, achieved.state());
    try testing.expectEqual(.completed, completed.state());
    try testing.expectEqualStrings("Test", completed.name);
    try testing.expect(@TypeOf(completed) == TypedQuest(.completed));
}

test "R7, R8, R10: unbotching returns to the original type" {
    inline for (comptime std.enums.values(Quest.Unfinished)) |progress| {
        const quest: TypedQuest(.{ .in_progress = progress }) = .{ .name = "Test" };
        const botched = quest.botch();
        try testing.expectEqual(.botched, botched.state());
        try testing.expect(@TypeOf(botched.unbotch()) == @TypeOf(quest));
    }
}

test "the status takes no space at run time" {
    try testing.expectEqual(@sizeOf([]const u8), @sizeOf(Unknown));
}

test "limitation: a stale quest can still be used" {
    const unknown = try init("Test");
    const mentioned = unknown.setState(.mentioned);
    const botched = unknown.botch(); // Move semantics would reject this.
    try testing.expectEqual(.mentioned, mentioned.state());
    try testing.expectEqual(.botched, botched.state());
}
