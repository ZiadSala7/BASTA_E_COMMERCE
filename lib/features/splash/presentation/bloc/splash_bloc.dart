import 'dart:async';

import 'package:equatable/equatable.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../domain/entities/splash_entity.dart';
import '../../domain/usecases/get_initial_route_usecase.dart';

// ─── Events ──────────────────────────────────────────────────────────────────

abstract class SplashEvent extends Equatable {
  const SplashEvent();
  @override
  List<Object> get props => [];
}

class SplashStarted extends SplashEvent {
  const SplashStarted();
}

class SplashAnimationCompleted extends SplashEvent {
  const SplashAnimationCompleted();
}

// ─── States ──────────────────────────────────────────────────────────────────

abstract class SplashState extends Equatable {
  const SplashState();
  @override
  List<Object> get props => [];
}

class SplashInitial extends SplashState {
  const SplashInitial();
}

class SplashAnimating extends SplashState {
  const SplashAnimating();
}

class SplashNavigating extends SplashState {
  final String route;
  const SplashNavigating({required this.route});

  @override
  List<Object> get props => [route];
}

class SplashError extends SplashState {
  final String message;
  const SplashError({required this.message});

  @override
  List<Object> get props => [message];
}

// ─── BLoC ────────────────────────────────────────────────────────────────────

class SplashBloc extends Bloc<SplashEvent, SplashState> {
  final GetInitialRouteUseCase getInitialRoute;

  // Navigation waits for the splash animation, but never longer than this.
  static const _maxSplashWait = Duration(seconds: 5);

  final Completer<void> _animationDone = Completer<void>();

  SplashBloc({required this.getInitialRoute}) : super(const SplashInitial()) {
    on<SplashStarted>(_onSplashStarted);
    on<SplashAnimationCompleted>(_onAnimationCompleted);
  }

  Future<void> _onSplashStarted(
    SplashStarted event,
    Emitter<SplashState> emit,
  ) async {
    emit(const SplashAnimating());

    final SplashEntity entity = await getInitialRoute();
    await _animationDone.future.timeout(_maxSplashWait, onTimeout: () {});

    emit(SplashNavigating(route: entity.initialRoute));
  }

  void _onAnimationCompleted(
    SplashAnimationCompleted event,
    Emitter<SplashState> emit,
  ) {
    if (!_animationDone.isCompleted) _animationDone.complete();
  }
}
