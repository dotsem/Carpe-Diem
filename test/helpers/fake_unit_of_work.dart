import 'package:carpe_diem/core/undo_redo/unit_of_work.dart';

class FakeUnitOfWork implements IUnitOfWork {
  int runs = 0;

  @override
  Future<T> run<T>(Future<T> Function() op) {
    runs++;
    return op();
  }
}
