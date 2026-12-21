part of 'home_cubit.dart';

sealed class HomeState extends Equatable {
  const HomeState();
}

final class HomeInitial extends HomeState {
  const HomeInitial();

  @override
  List<Object?> get props => [];
}

final class HomeSyncing extends HomeState {
  const HomeSyncing();

  @override
  List<Object?> get props => [];
}

final class HomeReady extends HomeState {
  const HomeReady();

  @override
  List<Object?> get props => [];
}
