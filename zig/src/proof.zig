//! Experiment: proves the rules while compiling, by running `init` on sample
//! names and the other operations on every status that the types can represent.
//! Breaking a transition rule in `Quest.zig` becomes a compile error, even in a
//! program without tests. The conventional alternative is run-time tests, which
//! `Quest.zig` also has.

const std = @import("std");
const Quest = @import("Quest.zig");
const Progress = Quest.Progress;

/// The expected behavior, stated in different terms from the implementation:
/// a position in the normal order, plus a flag.
const Model = struct {
    progress: Progress,
    botched: bool,

    fn status(model: Model) Quest.Status {
        const current = std.meta.stringToEnum(Quest.Unfinished, @tagName(model.progress)) orelse
            return .completed;
        return if (model.botched) .{ .botched = current } else .{ .in_progress = current };
    }

    fn state(model: Model) Quest.State {
        if (model.botched) return .botched;
        return std.meta.stringToEnum(Quest.State, @tagName(model.progress)).?;
    }
};

comptime {
    @setEvalBranchQuota(100_000);

    const new = Quest.init("Proof") catch @compileError("R1: a valid name was rejected");
    if (!std.mem.eql(u8, new.name, "Proof")) @compileError("R1: a new quest has the wrong name");
    if (Quest.init("")) |_| @compileError("R1: an empty name was accepted") else |_| {}
    if (new.state() != .unknown) @compileError("R2: a new quest is not unknown");

    for (std.enums.values(Progress)) |progress| {
        for ([_]bool{ false, true }) |botched| {
            // R12: not representable, so there is nothing to check.
            if (botched and progress == .completed) continue;
            const from: Model = .{ .progress = progress, .botched = botched };

            if (questFrom(from).state() != from.state())
                @compileError("R4, R8: wrong state reported for " ++ describe(from));

            for (std.enums.values(Progress)) |target| {
                const is_next = @as(u8, @backingInt(target)) == @as(u8, @backingInt(progress)) + 1;
                var quest = questFrom(from);
                const accepted = if (quest.setState(target)) true else |_| false;
                check("R5, R9, R12: setState(." ++ @tagName(target) ++ ")", from, quest, accepted, if (is_next and !botched)
                    .{ .progress = target, .botched = false }
                else
                    null);
            }
            {
                var quest = questFrom(from);
                const accepted = if (quest.botch()) true else |_| false;
                check("R7, R8, R11, R12: botch()", from, quest, accepted, if (progress != .completed and !botched)
                    .{ .progress = progress, .botched = true }
                else
                    null);
            }
            {
                var quest = questFrom(from);
                const accepted = if (quest.unbotch()) true else |_| false;
                check("R10, R11, R12: unbotch()", from, quest, accepted, if (botched)
                    .{ .progress = progress, .botched = false }
                else
                    null);
            }
        }
    }
}

fn questFrom(model: Model) Quest {
    return .{ .name = "Proof", .status = model.status() };
}

/// `expected` is null if the operation must be rejected.
fn check(
    comptime operation: []const u8,
    comptime from: Model,
    comptime quest: Quest,
    comptime accepted: bool,
    comptime expected: ?Model,
) void {
    const context = operation ++ " on " ++ describe(from);
    if (accepted != (expected != null))
        @compileError(context ++ if (accepted) " was accepted" else " was rejected");
    if (!std.meta.eql(quest.status, (expected orelse from).status()))
        @compileError(context ++ if (accepted) " led to the wrong status" else " changed the quest (R13)");
    if (!std.mem.eql(u8, quest.name, "Proof"))
        @compileError(context ++ " changed the name");
}

fn describe(comptime model: Model) []const u8 {
    return (if (model.botched) "botched " else "") ++ @tagName(model.progress);
}
