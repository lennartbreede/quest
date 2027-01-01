//! A quest that progresses one step at a time and can be botched.

pub const Quest = @import("Quest.zig");

/// Experiment: the same rules, checked by the type system.
pub const typed = @import("typed.zig");

test {
    _ = Quest;
    _ = typed;
}
