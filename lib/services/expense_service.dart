import 'package:supabase_flutter/supabase_flutter.dart';
import '../models/expense.dart';

class ExpenseService {
  final supabase = Supabase.instance.client;

  Future<List<Expense>> getExpenses() async {
    final userId = supabase.auth.currentUser!.id;
    final response = await supabase
        .from('expenses')
        .select()
        .eq('user_id', userId)
        .order('date', ascending: false);

    return (response as List).map((e) => Expense.fromJson(e)).toList();
  }

  Future<void> addExpense(Expense expense) async {
    await supabase.from('expenses').insert(expense.toJson());
  }

  Future<void> updateExpense(String id, Expense expense) async {
    await supabase.from('expenses').update(expense.toJson()).eq('id', id);
  }

  Future<void> deleteExpense(String id) async {
    await supabase.from('expenses').delete().eq('id', id);
  }

  Future<Map<String, double>> getCategoryTotals() async {
    final userId = supabase.auth.currentUser!.id;
    final response =
        await supabase.from('expenses').select().eq('user_id', userId);

    final expenses =
        (response as List).map((e) => Expense.fromJson(e)).toList();
    final Map<String, double> categoryTotals = {};

    for (var expense in expenses) {
      categoryTotals[expense.category] =
          (categoryTotals[expense.category] ?? 0) + expense.amount;
    }

    return categoryTotals;
  }
}
