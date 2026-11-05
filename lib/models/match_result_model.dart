import 'employee_model.dart';

class MatchResult {
  final Employee employee;
  final double score;

  const MatchResult({
    required this.employee,
    required this.score,
  });
}
