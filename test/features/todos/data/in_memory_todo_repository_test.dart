import '../../../support/in_memory_todo_repository.dart';
import '../../../support/todo_repository_contract.dart';

void main() {
  todoRepositoryContract('InMemoryTodoRepository', InMemoryTodoRepository.new);
}
