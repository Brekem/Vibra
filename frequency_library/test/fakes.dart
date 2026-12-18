import 'package:frequency_library/services/audio_engine.dart';

class FakeAudioEngine implements AudioEngine {
  bool headphones = false;
  final calls = <String>[];
  double? left;
  double? right;
  double? amplitude;

  @override
  void Function(bool connected)? onHeadphonesChanged;

  @override
  void Function()? onStopRequested;

  @override
  Future<bool> headphonesConnected() async => headphones;

  @override
  Future<void> start({
    required double left,
    required double right,
    required double amplitude,
  }) async {
    calls.add('start');
    this.left = left;
    this.right = right;
    this.amplitude = amplitude;
  }

  @override
  Future<void> update({
    required double left,
    required double right,
    required double amplitude,
  }) async {
    calls.add('update');
    this.left = left;
    this.right = right;
    this.amplitude = amplitude;
  }

  @override
  Future<void> stop() async => calls.add('stop');

  @override
  Future<void> startBackground(String title, String text) async => calls.add('service:$title');

  @override
  Future<void> updateBackground(String title, String text) async => calls.add('notify:$title');

  @override
  Future<void> stopBackground() async => calls.add('service:stop');

  @override
  Future<void> keepScreenOn(bool on) async => calls.add('screen:$on');
}
