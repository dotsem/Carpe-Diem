abstract interface class IUnitOfWork {
  /// Runs [op] as one atomic unit: either every write in it commits, or none do.
  /// A call made while another run is active joins that run.
  Future<T> run<T>(Future<T> Function() op);
}
