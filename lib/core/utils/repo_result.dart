class RepoResult<T> {
  const RepoResult.success(this.data) : error = null;
  const RepoResult.failure(this.error) : data = null;

  final T? data;
  final String? error;

  bool get isSuccess => error == null;
}
