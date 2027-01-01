#include "quest.h"

#include <stddef.h>
#include <string.h>

bool quest_init(Quest *quest, const char *name) {
  // A name that is all whitespace ends where its leading whitespace does.
  if (name == NULL || name[strspn(name, " \t\n\v\f\r")] == '\0')
    return false;

  *quest = (Quest){.name = name, .state = QUEST_UNKNOWN, .botched = false};
  return true;
}

QuestState quest_get_state(const Quest *quest) {
  return quest->botched ? QUEST_BOTCHED : quest->state;
}

bool quest_set_state(Quest *quest, QuestState state) {
  if (state < QUEST_UNKNOWN || state > QUEST_COMPLETED)
    return false;

  if (quest->botched || quest->state == QUEST_COMPLETED)
    return false;

  // Unlike Cain's forward-only rule, require exactly one step.
  // Narrative scripts must trigger intermediate transitions explicitly.
  if (state != quest->state + 1)
    return false;

  quest->state = state;
  return true;
}

bool quest_botch(Quest *quest) {
  if (quest->botched || quest->state == QUEST_COMPLETED)
    return false;

  quest->botched = true;
  return true;
}

bool quest_unbotch(Quest *quest) {
  if (quest->state == QUEST_COMPLETED || !quest->botched)
    return false;

  quest->botched = false;
  return true;
}
