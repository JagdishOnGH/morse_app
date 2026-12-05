import 'package:dio/dio.dart';
import 'package:get_it/get_it.dart';
import 'package:khurapati_ideas/core/audio/morse_audio_service.dart';

final sl = GetIt.instance;

void slSetup() {
  if (!sl.isRegistered<Dio>()) {
    sl.registerSingleton(Dio());
  }
  if (!sl.isRegistered<MorseAudioService>()) {
    sl.registerLazySingleton<MorseAudioService>(() => MorseAudioService());
  }
}
