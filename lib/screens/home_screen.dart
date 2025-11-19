import 'package:flutter/material.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import '../models/expense.dart';
import '../models/income.dart';
import '../services/expense_service.dart';
import '../services/income_service.dart';
import '../services/balance_service.dart';
import '../widgets/expense_card.dart';
import '../widgets/expense_dialog.dart';
import '../widgets/income_card.dart';
import '../widgets/income_dialog.dart';
import 'auth_screen.dart';
import 'statistics_screen.dart';

final supabase = Supabase.instance.client;

class HomeScreen extends StatefulWidget {
  const HomeScreen({Key? key}) : super(key: key);

  @override
  State<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends State<HomeScreen> {
  final _expenseService = ExpenseService();
  final _incomeService = IncomeService();
  final _balanceService = BalanceService();

  List<Expense> _expenses = [];
  List<Income> _incomes = [];
  bool _isLoading = true;
  int _selectedIndex = 0;
  Map<String, double> _financialSummary = {};

  @override
  void initState() {
    super.initState();
    _loadData();
  }

  Future<void> _loadData() async {
    setState(() => _isLoading = true);
    try {
      final expenses = await _expenseService.getExpenses();
      final incomes = await _incomeService.getIncomes();
      final summary = await _balanceService.getFinancialSummary();

      setState(() {
        _expenses = expenses;
        _incomes = incomes;
        _financialSummary = summary;
        _isLoading = false;
      });
    } catch (e) {
      setState(() => _isLoading = false);
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Error loading data: $e')),
        );
      }
    }
  }

  Future<void> _logout() async {
    await supabase.auth.signOut();
    if (mounted) {
      Navigator.of(context).pushReplacement(
        MaterialPageRoute(builder: (_) => const AuthScreen()),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Expense Tracker'),
        actions: [
          IconButton(
            icon: const Icon(Icons.logout),
            onPressed: _logout,
          ),
        ],
      ),
      body: Column(
        children: [
          if (_selectedIndex == 0) _buildBalanceCard(),
          Expanded(
            child: _selectedIndex == 0
                ? _buildTransactionsList()
                : _buildStatistics(),
          ),
        ],
      ),
      bottomNavigationBar: NavigationBar(
        selectedIndex: _selectedIndex,
        onDestinationSelected: (index) {
          setState(() => _selectedIndex = index);
        },
        destinations: const [
          NavigationDestination(
            icon: Icon(Icons.list),
            label: 'Transactions',
          ),
          NavigationDestination(
            icon: Icon(Icons.bar_chart),
            label: 'Statistics',
          ),
        ],
      ),
      floatingActionButton: _selectedIndex == 0
          ? Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                FloatingActionButton(
                  heroTag: 'income',
                  onPressed: () => _showAddIncomeDialog(),
                  backgroundColor: Colors.green,
                  child: const Icon(Icons.add),
                ),
                const SizedBox(height: 10),
                FloatingActionButton(
                  heroTag: 'expense',
                  onPressed: () => _showAddExpenseDialog(),
                  backgroundColor: Colors.red,
                  child: const Icon(Icons.remove),
                ),
              ],
            )
          : null,
    );
  }

  Widget _buildBalanceCard() {
    final balance = _financialSummary['balance'] ?? 0.0;
    final income = _financialSummary['income'] ?? 0.0;
    final expenses = _financialSummary['expenses'] ?? 0.0;

    return Card(
      margin: const EdgeInsets.all(16),
      elevation: 4,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(16),
      ),
      child: Padding(
        padding: const EdgeInsets.all(20),
        child: Column(
          children: [
            const Text(
              'Available Balance',
              style: TextStyle(fontSize: 16, color: Colors.grey),
            ),
            const SizedBox(height: 8),
            Text(
              'Rs ${balance.toStringAsFixed(2)}',
              style: TextStyle(
                fontSize: 36,
                fontWeight: FontWeight.bold,
                color: balance >= 0 ? Colors.green : Colors.red,
              ),
            ),
            const SizedBox(height: 16),
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceAround,
              children: [
                Column(
                  children: [
                    const Text('Income', style: TextStyle(color: Colors.grey)),
                    Text(
                      '+Rs ${income.toStringAsFixed(2)}',
                      style: const TextStyle(
                        color: Colors.green,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                  ],
                ),
                Column(
                  children: [
                    const Text('Expenses',
                        style: TextStyle(color: Colors.grey)),
                    Text(
                      '-Rs ${expenses.toStringAsFixed(2)}',
                      style: const TextStyle(
                        color: Colors.red,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildTransactionsList() {
    if (_isLoading) {
      return const Center(child: CircularProgressIndicator());
    }

    if (_expenses.isEmpty && _incomes.isEmpty) {
      return const Center(
        child:
            Text('No transactions yet. Add income or expense to get started!'),
      );
    }

    final allTransactions = <Map<String, dynamic>>[];

    for (var income in _incomes) {
      allTransactions
          .add({'type': 'income', 'data': income, 'date': income.date});
    }

    for (var expense in _expenses) {
      allTransactions
          .add({'type': 'expense', 'data': expense, 'date': expense.date});
    }

    allTransactions.sort(
        (a, b) => (b['date'] as DateTime).compareTo(a['date'] as DateTime));

    return RefreshIndicator(
      onRefresh: _loadData,
      child: ListView.builder(
        itemCount: allTransactions.length,
        itemBuilder: (context, index) {
          final transaction = allTransactions[index];

          if (transaction['type'] == 'income') {
            final income = transaction['data'] as Income;
            return IncomeCard(
              income: income,
              onDelete: () => _deleteIncome(income.id),
              onEdit: () => _showEditIncomeDialog(income),
            );
          } else {
            final expense = transaction['data'] as Expense;
            return ExpenseCard(
              expense: expense,
              onDelete: () => _deleteExpense(expense.id),
              onEdit: () => _showEditExpenseDialog(expense),
            );
          }
        },
      ),
    );
  }

  Widget _buildStatistics() {
    return const StatisticsScreen();
  }

  Future<void> _showAddIncomeDialog() async {
    final result = await showDialog<Income>(
      context: context,
      builder: (context) => const IncomeDialog(),
    );

    if (result != null) {
      try {
        await _incomeService.addIncome(result);
        _loadData();
        if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(content: Text('Income added successfully')),
          );
        }
      } catch (e) {
        if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(content: Text('Error adding income: $e')),
          );
        }
      }
    }
  }

  Future<void> _showEditIncomeDialog(Income income) async {
    final result = await showDialog<Income>(
      context: context,
      builder: (context) => IncomeDialog(income: income),
    );

    if (result != null) {
      try {
        await _incomeService.updateIncome(income.id, result);
        _loadData();
        if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(content: Text('Income updated successfully')),
          );
        }
      } catch (e) {
        if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(content: Text('Error updating income: $e')),
          );
        }
      }
    }
  }

  Future<void> _deleteIncome(String id) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Delete Income'),
        content: const Text('Are you sure you want to delete this income?'),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: const Text('Cancel'),
          ),
          TextButton(
            onPressed: () => Navigator.pop(context, true),
            child: const Text('Delete'),
          ),
        ],
      ),
    );

    if (confirmed == true) {
      try {
        await _incomeService.deleteIncome(id);
        _loadData();
        if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(content: Text('Income deleted successfully')),
          );
        }
      } catch (e) {
        if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(content: Text('Error deleting income: $e')),
          );
        }
      }
    }
  }

  Future<void> _showAddExpenseDialog() async {
    final balance = await _balanceService.getAvailableBalance();

    if (balance <= 0) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('Insufficient balance! Please add income first.'),
            backgroundColor: Colors.red,
          ),
        );
      }
      return;
    }

    final result = await showDialog<Expense>(
      context: context,
      builder: (context) => const ExpenseDialog(),
    );

    if (result != null) {
      if (result.amount > balance) {
        if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(
              content: Text(
                  'Expense amount (Rs ${result.amount.toStringAsFixed(2)}) exceeds available balance (Rs ${balance.toStringAsFixed(2)})!'),
              backgroundColor: Colors.orange,
            ),
          );
        }
        return;
      }

      try {
        await _expenseService.addExpense(result);
        _loadData();
        if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(content: Text('Expense added successfully')),
          );
        }
      } catch (e) {
        if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(content: Text('Error adding expense: $e')),
          );
        }
      }
    }
  }

  Future<void> _showEditExpenseDialog(Expense expense) async {
    final result = await showDialog<Expense>(
      context: context,
      builder: (context) => ExpenseDialog(expense: expense),
    );

    if (result != null) {
      try {
        await _expenseService.updateExpense(expense.id, result);
        _loadData();
        if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(content: Text('Expense updated successfully')),
          );
        }
      } catch (e) {
        if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(content: Text('Error updating expense: $e')),
          );
        }
      }
    }
  }

  Future<void> _deleteExpense(String id) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Delete Expense'),
        content: const Text('Are you sure you want to delete this expense?'),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: const Text('Cancel'),
          ),
          TextButton(
            onPressed: () => Navigator.pop(context, true),
            child: const Text('Delete'),
          ),
        ],
      ),
    );

    if (confirmed == true) {
      try {
        await _expenseService.deleteExpense(id);
        _loadData();
        if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(content: Text('Expense deleted successfully')),
          );
        }
      } catch (e) {
        if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(content: Text('Error deleting expense: $e')),
          );
        }
      }
    }
  }
}
