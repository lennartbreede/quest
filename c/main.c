#include <stdio.h>

#include "quest.h"

static const char *state_names[QUEST_STATE_COUNT] = {
    [QUEST_UNKNOWN] = "Unknown",     [QUEST_MENTIONED] = "Mentioned",
    [QUEST_ACCEPTED] = "Accepted",   [QUEST_ACHIEVED] = "Achieved",
    [QUEST_COMPLETED] = "Completed", [QUEST_BOTCHED] = "Botched"};

static void print_result(const Quest *quest, const char *action, bool changed) {
  printf("%-22s %-9s %s\n", action, changed ? "OK" : "Rejected",
         state_names[quest_get_state(quest)]);
}

int main(void) {
  Quest quest = {
      .name = "Find the Water Chip", .state = QUEST_UNKNOWN, .botched = false};

  printf("Quest: %s\n", quest.name);
  printf("Initial state: %s\n\n", state_names[quest_get_state(&quest)]);

  print_result(&quest, "Skip to Accepted",
               quest_set_state(&quest, QUEST_ACCEPTED));

  print_result(&quest, "Mention", quest_set_state(&quest, QUEST_MENTIONED));

  print_result(&quest, "Accept", quest_set_state(&quest, QUEST_ACCEPTED));

  print_result(&quest, "Set Botched directly",
               quest_set_state(&quest, QUEST_BOTCHED));

  print_result(&quest, "Achieve", quest_set_state(&quest, QUEST_ACHIEVED));

  print_result(&quest, "Botch", quest_botch(&quest));

  print_result(&quest, "Complete while botched",
               quest_set_state(&quest, QUEST_COMPLETED));

  print_result(&quest, "Unbotch", quest_unbotch(&quest));

  print_result(&quest, "Complete", quest_set_state(&quest, QUEST_COMPLETED));

  print_result(&quest, "Botch after completion", quest_botch(&quest));

  return 0;
}
