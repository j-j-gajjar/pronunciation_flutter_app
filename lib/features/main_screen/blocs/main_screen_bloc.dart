import 'dart:math';

import 'package:english_words/english_words.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:freezed_annotation/freezed_annotation.dart';
import 'package:rive/rive.dart';
import 'package:speech_to_text/speech_recognition_result.dart';
import 'package:speech_to_text/speech_to_text.dart';

part 'main_screen_bloc.freezed.dart';
part 'main_screen_event.dart';
part 'main_screen_state.dart';

class MainScreenBloc extends Bloc<MainScreenEvent, MainScreenState> {
  MainScreenBloc() : super(const _Loading()) {
    on<Initial>(_init);
    on<_Start>(_start);
    on<_Stop>(_stop);
    on<_Restart>(_createNewGame);
    on<_SpeechResult>(_onSpeechResult);
    on<_SpeechStatusChanged>(_onSpeechStatusChanged);
  }

  late RiveAnimationController<dynamic> _controller;
  final SpeechToText _speechToText = SpeechToText();
  bool _speechEnabled = false;
  String _lastWords = '';
  List<String> _currentNouns = <String>[];
  List<int> _validatedIndices = <int>[];

  Future<void> _init(
    Initial event,
    Emitter<MainScreenState> emit,
  ) async {
    emit(const _Loading());
    _refreshWordSet();
    _controller = OneShotAnimation(
      'walk',
      autoplay: false,
    );
    _speechEnabled = await _speechToText.initialize(
      onStatus: (_) {
        add(MainScreenEvent.speechStatusChanged(
          isListening: _speechToText.isListening,
        ));
      },
    );
    _emitListened(emit);
  }

  Future<void> _start(
    _Start event,
    Emitter<MainScreenState> emit,
  ) async {
    _refreshWordSet(clearText: true);
    await _startListening();
    _emitListened(emit);
  }

  Future<void> _startListening() async {
    if (!_speechEnabled) return;
    await _speechToText.listen(
      onResult: (result) => add(MainScreenEvent.speechResult(result)),
      listenFor: const Duration(seconds: 40),
    );
    _controller.isActive = true;
  }

  Future<void> _stop(
    _Stop event,
    Emitter<MainScreenState> emit,
  ) async {
    await _speechToText.stop();
    _controller.isActive = false;
    _emitListened(emit);
  }

  Future<void> _onSpeechResult(
    _SpeechResult event,
    Emitter<MainScreenState> emit,
  ) async {
    _lastWords = event.result.recognizedWords;

    for (int i = 0; i < _currentNouns.length; i++) {
      if (!_validatedIndices.contains(i) &&
          _lastWords.toLowerCase().contains(_currentNouns[i].toLowerCase())) {
        _validatedIndices.add(i);
      }
    }

    if (_allWordsFound()) {
      await _speechToText.stop();
      _controller.isActive = false;
      _emitListened(emit);
      // Brief pause so user sees final success state, then new game loads
      await Future<void>.delayed(const Duration(milliseconds: 800));
      _refreshWordSet();
      await _startListening();
    }

    _emitListened(emit);
  }

  void _onSpeechStatusChanged(
    _SpeechStatusChanged event,
    Emitter<MainScreenState> emit,
  ) {
    _emitListened(emit);
  }

  bool _allWordsFound() => _validatedIndices.length == 4;

  void _refreshWordSet({bool clearText = false}) {
    // Only refresh if all words found (or it's a cold start)
    if (clearText && !_allWordsFound()) return;

    // nouns is a List<String> from english_words — safe to call sublist()
    final int start = Random().nextInt(nouns.length - 4);
    _currentNouns = nouns.sublist(start, start + 4);
    _validatedIndices = <int>[];
    _lastWords = '';
  }

  void _emitListened(Emitter<MainScreenState> emit) {
    emit(
      MainScreenState.listened(
        listenedValue: _lastWords,
        word: _currentNouns,
        correctIndex: List<int>.unmodifiable(_validatedIndices),
        riveAnimationController: _controller,
        isListening: _speechToText.isListening,
        speechEnabled: _speechEnabled,
      ),
    );
  }

  Future<void> _createNewGame(
    _Restart event,
    Emitter<MainScreenState> emit,
  ) async {
    await _speechToText.stop();
    _controller.isActive = false;
    _refreshWordSet();
    _emitListened(emit);
  }

  @override
  Future<void> close() {
    _speechToText.cancel();
    _controller.dispose();
    return super.close();
  }
}

