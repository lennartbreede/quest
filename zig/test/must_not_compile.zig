//! Code that the compiler must reject, and the message it must give.
//! `build.zig` compiles every case separately as part of `zig build test`.

pub const Case = struct {
    name: []const u8,
    body: []const u8,
    /// Null for a control, which must compile.
    expected_error: ?[]const u8,
};

pub const template =
    \\const quest = @import("quest");
    \\const Quest = quest.Quest;
    \\const typed = quest.typed;
    \\
    \\export fn snippet() void {{
    \\    body() catch {{}};
    \\}}
    \\
    \\fn body() !void {{
    \\    {s}
    \\}}
    \\
;

pub const cases = [_]Case{
    // Controls: the template itself is sound, so the failures below are
    // caused by their bodies.
    .{
        .name = "control_quest",
        .body = "var q = try Quest.init(\"Q\"); try q.setState(.mentioned); try q.botch(); try q.unbotch();",
        .expected_error = null,
    },
    .{
        .name = "control_typed",
        .body = "const q = try typed.init(\"Q\"); _ = q.setState(.mentioned).botch().unbotch().setState(.accepted);",
        .expected_error = null,
    },

    .{
        .name = "r1_name_omitted",
        .body = "const q: Quest = .{ .status = .{ .in_progress = .unknown } }; _ = q;",
        .expected_error = "missing struct field: name",
    },
    .{
        .name = "r2_status_omitted",
        .body = "const q: Quest = .{ .name = \"Q\" }; _ = q;",
        .expected_error = "missing struct field: status",
    },
    .{
        .name = "r6_set_botched",
        .body = "var q = try Quest.init(\"Q\"); try q.setState(.botched);",
        .expected_error = "has no member named 'botched'",
    },
    .{
        .name = "r12_botched_and_completed",
        .body = "const s: Quest.Status = .{ .botched = .completed }; _ = s;",
        .expected_error = "has no member named 'completed'",
    },
    .{
        .name = "r14_rejection_ignored",
        .body = "var q = try Quest.init(\"Q\"); q.botch();",
        .expected_error = "is ignored",
    },
    .{
        .name = "r14_rejection_discarded",
        .body = "var q = try Quest.init(\"Q\"); _ = q.botch();",
        .expected_error = "error union is discarded",
    },

    // Experiment: typestate. Here every rejected operation is a compile error.
    .{
        .name = "typed_r5_skip",
        .body = "_ = (try typed.init(\"Q\")).setState(.accepted);",
        .expected_error = "setState(.accepted) rejected: NotNextState",
    },
    .{
        .name = "typed_r5_backward",
        .body = "_ = (try typed.init(\"Q\")).setState(.mentioned).setState(.unknown);",
        .expected_error = "setState(.unknown) rejected: NotNextState",
    },
    .{
        .name = "typed_r5_same",
        .body = "_ = (try typed.init(\"Q\")).setState(.unknown);",
        .expected_error = "setState(.unknown) rejected: NotNextState",
    },
    .{
        .name = "typed_r6_set_botched",
        .body = "_ = (try typed.init(\"Q\")).setState(.botched);",
        .expected_error = "has no member named 'botched'",
    },
    .{
        .name = "typed_r9_advance_while_botched",
        .body = "_ = (try typed.init(\"Q\")).botch().setState(.mentioned);",
        .expected_error = "setState(.mentioned) rejected: Botched",
    },
    .{
        .name = "typed_r11_botch_twice",
        .body = "_ = (try typed.init(\"Q\")).botch().botch();",
        .expected_error = "botch() rejected: AlreadyBotched",
    },
    .{
        .name = "typed_r11_unbotch_unbotched",
        .body = "_ = (try typed.init(\"Q\")).unbotch();",
        .expected_error = "unbotch() rejected: NotBotched",
    },
    .{
        .name = "typed_r12_set_completed",
        .body = "const q: typed.TypedQuest(.completed) = .{ .name = \"Q\" }; _ = q.setState(.achieved);",
        .expected_error = "setState(.achieved) rejected: Completed",
    },
    .{
        .name = "typed_r12_botch_completed",
        .body = "const q: typed.TypedQuest(.completed) = .{ .name = \"Q\" }; _ = q.botch();",
        .expected_error = "botch() rejected: Completed",
    },
    .{
        .name = "typed_r12_unbotch_completed",
        .body = "const q: typed.TypedQuest(.completed) = .{ .name = \"Q\" }; _ = q.unbotch();",
        .expected_error = "unbotch() rejected: Completed",
    },
};
