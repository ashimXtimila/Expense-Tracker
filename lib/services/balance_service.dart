import 'expense_service.dart';
import 'income_service.dart';

class BalanceService {
  final ExpenseService _expenseService = ExpenseService();
  final IncomeService _incomeService = IncomeService();

  Future<double> getAvailableBalance() async {
    final totalIncome = await _incomeService.getTotalIncome();
    final expenses = await _expenseService.getExpenses();
    final totalExpenses =
        expenses.fold(0.0, (sum, expense) => sum + expense.amount);

    return totalIncome - totalExpenses;
  }

  Future<Map<String, double>> getFinancialSummary() async {
    final totalIncome = await _incomeService.getTotalIncome();
    final expenses = await _expenseService.getExpenses();
    final totalExpenses =
        expenses.fold(0.0, (sum, expense) => sum + expense.amount);
    final balance = totalIncome - totalExpenses;

    return {
      'income': totalIncome,
      'expenses': totalExpenses,
      'balance': balance,
    };
  }
}
