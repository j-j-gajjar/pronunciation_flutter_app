import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:pronunciation/features/main_screen/main_screen.dart';
import 'package:pronunciation/ui/main_screen/main_screen.dart';
import 'package:pronunciation/utils/utils.dart';
import 'package:rive/rive.dart';

class MainScreenView extends StatelessWidget {
  const MainScreenView({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: Stack(
        children: [
          const RiveAnimation.asset(
            backgroundRive,
            fit: BoxFit.fill,
          ),
          BlocBuilder<MainScreenBloc, MainScreenState>(
            builder: (context, state) => state.maybeMap(
              loading: (_) => const Center(
                child: CircularProgressIndicator(color: whiteColor),
              ),
              listened: (val) => _ListenedBody(state: val),
              orElse: () => const SizedBox.shrink(),
            ),
          ),
        ],
      ),
    );
  }
}

class _ListenedBody extends StatelessWidget {
  const _ListenedBody({required this.state});

  final _Listened state;

  @override
  Widget build(BuildContext context) {
    final bloc = context.read<MainScreenBloc>();
    final screenHeight = MediaQuery.sizeOf(context).height;

    return Stack(
      children: [
        SizedBox(
          height: screenHeight * .6,
          width: double.infinity,
          child: RiveAnimation.asset(
            robotRive,
            animations: const ['idel'],
            controllers: [state.riveAnimationController],
          ),
        ),
        Column(
          mainAxisAlignment: MainAxisAlignment.end,
          children: [
            TwoWordsWidget(
              firstIsChecked: state.correctIndex.contains(0),
              secondIsChecked: state.correctIndex.contains(1),
              firstWord: state.word[0],
              secondWord: state.word[1],
            ),
            const SizedBox(height: 12),
            TwoWordsWidget(
              firstIsChecked: state.correctIndex.contains(2),
              secondIsChecked: state.correctIndex.contains(3),
              firstWord: state.word[2],
              secondWord: state.word[3],
            ),
            const SizedBox(height: 12),
            TextWidget(
              text: state.isListening
                  ? state.listenedValue.isEmpty
                      ? 'Listening...'
                      : state.listenedValue
                  : state.speechEnabled
                      ? tapToStartText
                      : speechNotAvailableText,
            ),
            const SizedBox(height: 12),
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceEvenly,
              children: [
                ButtonWidget(
                  onPressed: () => bloc.add(const MainScreenEvent.restart()),
                  child: const TextWidget(
                    text: skipText,
                    color: blackColor,
                  ),
                ),
                ButtonWidget(
                  // Disable button if speech recognition is not available
                  onPressed: state.speechEnabled
                      ? () => bloc.add(
                            state.isListening
                                ? const MainScreenEvent.stop()
                                : const MainScreenEvent.start(),
                          )
                      : () {},
                  child: Icon(
                    state.isListening ? Icons.mic : Icons.mic_off,
                    color: state.speechEnabled ? blackColor : Colors.grey,
                  ),
                ),
              ],
            ),
            const SizedBox(height: 20),
          ],
        ),
      ],
    );
  }
}

