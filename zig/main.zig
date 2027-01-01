//! Walks one quest through its life. Run with: zig run main.zig

const std = @import("std");
const Quest = @import("Quest.zig");

pub fn main() void {
    var quest: Quest = .{ .name = "Find the ring" };
    std.debug.print("{s}: {}\n", .{ quest.name, quest.state });

    report(&quest, "skip to accepted", quest.setState(.accepted));
    report(&quest, "mention", quest.setState(.mentioned));
    report(&quest, "botch", quest.botch());
    report(&quest, "accept while botched", quest.setState(.accepted));
    report(&quest, "unbotch", quest.unbotch());
    report(&quest, "accept", quest.setState(.accepted));
    report(&quest, "achieve", quest.setState(.achieved));
    report(&quest, "complete", quest.setState(.completed));
    report(&quest, "botch when completed", quest.botch());
}

// Takes a pointer because the last argument changes the quest. Zig may pass a
// struct by value or by reference, so a `Quest` parameter could show the old state.
fn report(quest: *const Quest, action: []const u8, result: Quest.Rejection!void) void {
    if (result) {
        std.debug.print("{s}: {}\n", .{ action, quest.state });
    } else |err| {
        std.debug.print("{s}: {} (rejected: {t})\n", .{ action, quest.state, err });
    }
}
