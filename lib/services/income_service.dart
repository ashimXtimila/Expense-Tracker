import 'package:supabase_flutter/supabase_flutter.dart';
import '../models/income.dart';

class IncomeService {
  final supabase = Supabase.instance.client;

  Future<List<Income>> getIncomes() async {
    final userId = supabase.auth.currentUser!.id;
    final response = await supabase
        .from('incomes')
        .select()
        .eq('user_id', userId)
        .order('date', ascending: false);

    return (response as List).map((e) => Income.fromJson(e)).toList();
  }

  Future<void> addIncome(Income income) async {
    await supabase.from('incomes').insert(income.toJson());
  }

  Future<void> updateIncome(String id, Income income) async {
    await supabase.from('incomes').update(income.toJson()).eq('id', id);
  }

  Future<void> deleteIncome(String id) async {
    await supabase.from('incomes').delete().eq('id', id);
  }

  Future<double> getTotalIncome() async {
    final userId = supabase.auth.currentUser!.id;
    final response =
        await supabase.from('incomes').select().eq('user_id', userId);

    final incomes = (response as List).map((e) => Income.fromJson(e)).toList();

    double total = 0.0;
    for (var income in incomes) {
      total += income.amount;
    }

    return total;
  }
}
