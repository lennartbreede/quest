//! The behavioral contract. Run with: zig test test.zig

const std = @import("std");
const Quest = @import("Quest.zig");
const Progress = Quest.Progress;
const testing = std.testing;

const order = std.enums.values(Progress);
const unfinished = order[0 .. order.len - 1];

fn questAt(progress: Progress) !Quest {
    var quest = try Quest.init("Test");
    for (order[1 .. @backingInt(progress) + 1]) |step| try quest.setState(step);
    return quest;
}

fn botchedAt(progress: Progress) !Quest {
    var quest = try questAt(progress);
    try quest.botch();
    return quest;
}

/// R13, R14: the operation returned `expected` and changed nothing. `after` is a
/// pointer because the operation runs while the arguments are being evaluated.
fn expectRejected(expected: Quest.Rejection, before: Quest, after: *const Quest, result: Quest.Rejection!void) !void {
    try testing.expectError(expected, result);
    try testing.expectEqualDeep(before, after.*);
}

test "R1, R2: a new quest has its name and is unknown" {
    const quest = try Quest.init("Find the ring");
    try testing.expectEqualStrings("Find the ring", quest.name);
    try testing.expectEqual(Quest.State{ .normal = .unknown }, quest.state);
}

test "R1: the name has no default, so it cannot be left out" {
    try testing.expect(std.meta.fieldInfo(Quest, .name).attrs.default_value_ptr == null);
}

test "R1: a name cannot be empty or only whitespace" {
    try testing.expectError(error.BlankName, Quest.init(""));
    try testing.expectError(error.BlankName, Quest.init(" \t\n"));
}

test "R1: a name is kept unchanged" {
    const quest = try Quest.init(" Find the ring ");
    try testing.expectEqualStrings(" Find the ring ", quest.name);
}

test "R6: there is no botched progress to pass to setState" {
    try testing.expect(!@hasField(Progress, "botched"));
}

test "R3, R5: normal progression visits every state in order" {
    var quest = try Quest.init("Test");
    for ([_]Progress{ .mentioned, .accepted, .achieved, .completed }) |step| {
        try quest.setState(step);
        try testing.expectEqual(Quest.State{ .normal = step }, quest.state);
    }
    try testing.expectEqualStrings("Test", quest.name);
}

test "R5: skipped, backward, and same-state transitions are rejected" {
    for (unfinished, 0..) |from, i| {
        for (order, 0..) |target, j| {
            if (j == i + 1) continue;
            const before = try questAt(from);
            var quest = before;
            try expectRejected(error.NotNextStep, before, &quest, quest.setState(target));
        }
    }
}

test "R4, R7, R8, R10: every unfinished quest can be botched and recovered" {
    for (unfinished) |progress| {
        const before = try questAt(progress);
        var quest = before;
        try quest.botch();
        try testing.expectEqual(Quest.State{ .botched = progress }, quest.state);
        try quest.unbotch();
        try testing.expectEqualDeep(before, quest);
    }
}

test "R9, R11: a botched quest cannot advance or be botched again" {
    for (unfinished) |progress| {
        const before = try botchedAt(progress);
        var quest = before;
        for (order) |target| {
            try expectRejected(error.Botched, before, &quest, quest.setState(target));
        }
        try expectRejected(error.Botched, before, &quest, quest.botch());
    }
}

test "R11: unbotching needs a botched quest, whether or not it was botched before" {
    for (unfinished) |progress| {
        const before = try questAt(progress);
        var quest = before;
        try expectRejected(error.NotBotched, before, &quest, quest.unbotch());
        try quest.botch();
        try quest.unbotch();
        try expectRejected(error.NotBotched, before, &quest, quest.unbotch());
    }
}

test "R12: a completed quest rejects every operation" {
    const before = try questAt(.completed);
    var quest = before;
    for (order) |target| {
        try expectRejected(error.Completed, before, &quest, quest.setState(target));
    }
    try expectRejected(error.Completed, before, &quest, quest.botch());
    try expectRejected(error.NotBotched, before, &quest, quest.unbotch());
}

test "quests are independent, including copies" {
    var first = try Quest.init("First");
    var second = first;
    second.name = "Second";
    try first.setState(.mentioned);
    try second.botch();
    try testing.expectEqual(Quest.State{ .normal = .mentioned }, first.state);
    try testing.expectEqual(Quest.State{ .botched = .unknown }, second.state);
    try testing.expectEqualStrings("First", first.name);
}

// Experiment: `comptime` makes the compiler run the same functions while it builds
// the tests. They need no special version for that.
test "a quest can also live at compile time" {
    const quest = try comptime botchedAt(.achieved);
    try testing.expectEqual(Quest.State{ .botched = .achieved }, quest.state);
}
