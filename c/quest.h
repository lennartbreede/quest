#ifndef QUEST_H
#define QUEST_H

#include <stdbool.h>

typedef enum {
  QUEST_UNKNOWN,
  QUEST_MENTIONED,
  QUEST_ACCEPTED,
  QUEST_ACHIEVED,
  QUEST_COMPLETED,
  QUEST_BOTCHED,
  QUEST_STATE_COUNT
} QuestState;

typedef struct {
  const char *name;
  QuestState state;
  bool botched;
} Quest;

bool quest_init(Quest *quest, const char *name);
QuestState quest_get_state(const Quest *quest);
bool quest_set_state(Quest *quest, QuestState state);
bool quest_botch(Quest *quest);
bool quest_unbotch(Quest *quest);

#endif
