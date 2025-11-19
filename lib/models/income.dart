class Income {
  final String id;
  final String userId;
  final String source;
  final double amount;
  final DateTime date;
  final String? notes;

  Income({
    required this.id,
    required this.userId,
    required this.source,
    required this.amount,
    required this.date,
    this.notes,
  });

  factory Income.fromJson(Map<String, dynamic> json) {
    return Income(
      id: json['id'],
      userId: json['user_id'],
      source: json['source'],
      amount: (json['amount'] as num).toDouble(),
      date: DateTime.parse(json['date']),
      notes: json['notes'],
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'user_id': userId,
      'source': source,
      'amount': amount,
      'date': date.toIso8601String(),
      'notes': notes,
    };
  }
}
