part of 'sign_up_cubit.dart';

sealed class SignUpState extends Equatable {
  const SignUpState();
}

final class SignUpInitial extends SignUpState {
  const SignUpInitial();

  @override
  List<Object?> get props => [];
}

final class SignUpValidating extends SignUpState {
  const SignUpValidating();

  @override
  List<Object?> get props => [];
}

final class SignUpCapturing extends SignUpState {
  const SignUpCapturing({required this.message});

  final String message;

  @override
  List<Object?> get props => [message];
}

final class SignUpSaving extends SignUpState {
  const SignUpSaving();

  @override
  List<Object?> get props => [];
}

final class SignUpSuccess extends SignUpState {
  const SignUpSuccess();

  @override
  List<Object?> get props => [];
}

final class SignUpFailure extends SignUpState {
  const SignUpFailure({required this.message});

  final String message;

  @override
  List<Object?> get props => [message];
}
