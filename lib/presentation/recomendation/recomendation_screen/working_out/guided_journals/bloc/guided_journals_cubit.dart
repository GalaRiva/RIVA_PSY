import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../../../../core/services/exercise_notice.dart';
import '../data/guided_journal_answers_store.dart';
import '../data/guided_journals_repository.dart';
import '../models/guided_journal_topic.dart';
import '../../../../../../core/services/personalization/daily_set.dart';
import '../../../../../../core/services/personalization/practice_log.dart';
import 'guided_journals_state.dart';

class GuidedJournalsCubit extends Cubit<GuidedJournalsState> {
  final _repo = GuidedJournalsRepository();

  GuidedJournalsCubit() : super(const GuidedJournalsState()) {
    _init();
  }

  Future<void> _init() async {
    final topics = await _repo.getTopics();
    emit(GuidedJournalsState.library(topics));
  }

  void selectTopic(GuidedJournalTopic topic) {
    // First exercise ever -> one-time heads-up (see ExerciseNotice).
    ExerciseNotice.maybeShow();
    emit(GuidedJournalsState(
      loading: false,
      stage: GuidedJournalStage.question,
      topics: state.topics,
      selectedTopic: topic,
      questionIndex: 0,
      answers: List.filled(topic.questions.length, ''),
    ));
  }

  // Called from the question screen's "Далее" — advances to the next
  // question, or (on the last one) saves locally, resolves audio, and
  // moves to the insight screen.
  Future<void> answerAndContinue(String answer) async {
    final topic = state.selectedTopic;
    if (topic == null) return;
    final answers = [...state.answers];
    if (state.questionIndex < answers.length) answers[state.questionIndex] = answer;

    if (state.questionIndex + 1 < topic.questions.length) {
      emit(state.copyWith(answers: answers, questionIndex: state.questionIndex + 1));
      return;
    }

    await GuidedJournalAnswersStore.save(topic.id, answers);
    PracticeLog.add(PracticeEvent(
      key: 'journal/${topic.id}',
      kind: 'journal',
      group: DailySetBuilder.groupOfTopic(topic.id),
      completed: true,
      at: DateTime.now(),
    ));
    emit(state.copyWith(answers: answers, stage: GuidedJournalStage.insight, resolvingAudio: true));
    final audioUrl = await _repo.resolveAudioUrl(topic);
    // The user may have already navigated back to the library while this
    // was resolving — don't stomp a newer stage with a stale audio result.
    if (state.stage == GuidedJournalStage.insight && state.selectedTopic?.id == topic.id) {
      emit(state.copyWith(audioUrl: audioUrl, resolvingAudio: false));
    }
  }

  void backToLibrary() {
    emit(GuidedJournalsState.library(state.topics));
  }

  // Question screen's only way out — it has no other exit control (see
  // guided_journal_question_page.dart). Mirrors PortraitCubit.previousQuestion:
  // steps back a question, or exits to the library from the first one.
  void previousQuestion() {
    if (state.questionIndex == 0) {
      backToLibrary();
      return;
    }
    final answers = [...state.answers];
    emit(state.copyWith(answers: answers, questionIndex: state.questionIndex - 1));
  }
}
