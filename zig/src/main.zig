const std = @import("std");
const Io = std.Io;
const quest_module = @import("quest");
const Quest = quest_module.Quest;
const typed = quest_module.typed;

pub fn main(init: std.process.Init) !void {
    var buffer: [1024]u8 = undefined;
    var stdout: Io.File.Writer = .init(.stdout(), init.io, &buffer);
    const out = &stdout.interface;

    try runQuest(out);
    try out.writeByte('\n');
    try runTypedQuest(out);
    try out.flush();
}

fn runQuest(out: *Io.Writer) !void {
    var quest = try Quest.init("Find the ring");
    try out.print("{s}: {t}\n", .{ quest.name, quest.state() });

    try report(out, &quest, "skip to accepted", quest.setState(.accepted));
    try report(out, &quest, "mention", quest.setState(.mentioned));
    try report(out, &quest, "accept", quest.setState(.accepted));
    try report(out, &quest, "botch", quest.botch());
    try report(out, &quest, "botch again", quest.botch());
    try report(out, &quest, "achieve while botched", quest.setState(.achieved));
    try report(out, &quest, "unbotch", quest.unbotch());
    try report(out, &quest, "achieve", quest.setState(.achieved));
    try report(out, &quest, "complete", quest.setState(.completed));
    try report(out, &quest, "botch when completed", quest.botch());
}

// Takes a pointer because the last argument changes the quest. Zig may pass a
// struct by value or by reference, so a `Quest` parameter could show the old state.
fn report(out: *Io.Writer, quest: *const Quest, action: []const u8, result: anyerror!void) !void {
    if (result) {
        try out.print("  {s}: now {t}\n", .{ action, quest.state() });
    } else |err| {
        try out.print("  {s}: rejected ({t}), still {t}\n", .{ action, err, quest.state() });
    }
}

// Experiment: each step has its own type, so there are no rejections to handle.
fn runTypedQuest(out: *Io.Writer) !void {
    const unknown = try typed.init("Slay the dragon");
    const accepted = unknown.setState(.mentioned).setState(.accepted);
    const botched = accepted.botch();
    const completed = botched.unbotch().setState(.achieved).setState(.completed);
    try out.print("{s} (typed): {t}, {t}, {t}, {t}\n", .{
        completed.name, unknown.state(), accepted.state(), botched.state(), completed.state(),
    });
}
